// © 2026 G-SS CO.,LTD
// A004-T-023: SVC-11 backup file, text export, delete all (FN-20).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pagebloom/data/repos/branch_repository.dart';
import 'package:pagebloom/features/backup/backup_file.dart';
import 'package:pagebloom/features/backup/backup_service.dart';

import 'backup_fakes.dart';

void main() {
  late BackupHarness a;
  setUp(() => a = BackupHarness());
  tearDown(() async {
    await a.db.close();
    a.cleanUp();
  });

  test('export then import on a fresh device restores everything '
      'except consent, age and PIN', () async {
    final id = await a.seed();
    final f = a.file('a.pbk');
    final steps = <double>[];
    await a.backup.export(f, 'correct horse', progress: steps.add);
    expect(steps.last, 1);
    final raw = await f.readAsBytes();
    expect(utf8.decode(raw.sublist(0, 4)), 'PBK1');
    expect(latin1.decode(raw).contains('Picnic'), isFalse); // encrypted

    final b = BackupHarness();
    addTearDown(() => b.db.close());
    await b.settings.write('gss.age_band', 'u13');
    await b.backup.import(f, 'correct horse');

    final e = (await b.reader.byId(id))!;
    expect(e.body, 'Picnic at the lake');
    expect(e.mood, 4);
    expect(await b.reader.tags(id), ['family']);
    final media = await b.reader.media(id);
    expect(media, hasLength(2));
    final bytes = {
      for (final m in media) m.kind: await b.media.read(m.fileName),
    };
    expect(bytes['photo'], [1, 2, 3, 4]);
    expect(bytes['voice'], [9, 9, 9]);
    final p = (await b.db.select(b.db.profiles).getSingle());
    expect(p.displayName, 'Mai');
    expect(await b.media.read(p.avatarRef!), [7, 7]);
    expect(await b.settings.read('mood_symbols'), 'true');
    expect(
      await b.settings.read('gss.age_band'),
      'u13',
    ); // device keeps its own
    expect(await b.settings.read('lock.pin_hash'), isNull); // PIN not restored
  });

  test('branches come back with their pages (CR-020), parents first', () async {
    final id = await a.seed();
    final br = BranchRepository(a.db);
    final work = await br.create('Work', colour: 'sky');
    final proj = await br.create('Project A', colour: 'sage', parentId: work);
    await br.moveEntry(id, proj);
    final f = a.file('tree.pbk');
    await a.backup.export(f, 'correct horse');

    final b = BackupHarness();
    addTearDown(() => b.db.close());
    await BranchRepository(b.db).create('Old branch');
    await b.backup.import(f, 'correct horse');
    final got = await BranchRepository(b.db).all();
    expect([for (final x in got) x.name], ['Work', 'Project A']);
    expect(got.last.parentId, work);
    expect(got.last.colour, 'sage');
    expect((await b.reader.byId(id))!.branchId, proj);
  });

  test('wrong password: refused, existing data untouched', () async {
    await a.seed();
    final f = a.file('a.pbk');
    await a.backup.export(f, 'correct horse');

    final b = BackupHarness();
    addTearDown(() => b.db.close());
    await b.addPage(body: 'keep me');
    final before = Map.of(b.media.files);
    await expectLater(
      b.backup.import(f, 'wrong pass'),
      throwsA(
        isA<BackupException>().having(
          (e) => e.error,
          'error',
          BackupError.wrongPasswordOrDamaged,
        ),
      ),
    );
    final live = await b.db.select(b.db.entries).get();
    expect(live.single.body, 'keep me');
    expect(b.media.files.keys, before.keys);
  });

  test(
    'damaged or cut-off file is refused; newer format asks to update',
    () async {
      await a.seed();
      final f = a.file('a.pbk');
      await a.backup.export(f, 'pw123456');
      final raw = await f.readAsBytes();

      final cut = a.file('cut.pbk')
        ..writeAsBytesSync(raw.sublist(0, raw.length - 40));
      await expectLater(
        a.backup.import(cut, 'pw123456'),
        throwsA(isA<BackupException>()),
      );

      final flipped = Uint8List.fromList(raw);
      flipped[PbkFormat.headerLength + 40] ^= 0xFF;
      final bad = a.file('bad.pbk')..writeAsBytesSync(flipped);
      await expectLater(
        a.backup.import(bad, 'pw123456'),
        throwsA(isA<BackupException>()),
      );

      final newer = Uint8List.fromList(raw)..[5] = 9; // format version 9
      final n = a.file('new.pbk')..writeAsBytesSync(newer);
      await expectLater(
        a.backup.import(n, 'pw123456'),
        throwsA(
          isA<BackupException>().having(
            (e) => e.error,
            'error',
            BackupError.newerVersion,
          ),
        ),
      );
      expect((await a.db.select(a.db.entries).get()), hasLength(1));
    },
  );

  test('export as text: dates, moods, tags, text; no media', () async {
    await a.seed();
    await a.addPage(body: 'Second page', mood: 2);
    final f = a.file('pages.txt');
    await a.backup.exportText(f);
    final text = await f.readAsString();
    expect(text, contains('Friday, December 11, 2026'));
    expect(text, contains('Good · Personal'));
    expect(text, contains('#family'));
    expect(text, contains('Picnic at the lake'));
    expect(text.indexOf('Picnic'), lessThan(text.indexOf('Second page')));
  });

  test('delete all erases pages, media, settings, profile', () async {
    await a.seed();
    await a.backup.deleteAll();
    for (final t in a.db.allTables) {
      expect(await a.db.select(t).get(), isEmpty, reason: t.actualTableName);
    }
    expect(a.media.files, isEmpty);
  });

  test('device-only keys', () {
    expect(BackupService.deviceOnly('gss.age_band'), isTrue);
    expect(BackupService.deviceOnly('lock.enabled'), isTrue);
    expect(BackupService.deviceOnly('mood_symbols'), isFalse);
  });

  test('KDF bounds reject crafted headers', () {
    expect(const KdfParams().acceptable, isTrue);
    expect(const KdfParams(memoryKiB: 1 << 30).acceptable, isFalse);
  });

  test('file is not held in memory: records are per media file', () async {
    await a.seed();
    final f = a.file('a.pbk');
    await a.backup.export(f, 'pw123456');
    final r = await PbkReader.open(f, 'pw123456');
    final kinds = <int>[];
    for (var x = await r.next(); x != null; x = await r.next()) {
      kinds.add(x.kind);
    }
    await r.close();
    expect(kinds, [1, 2, 2, 2]);
    expect(File(f.path).lengthSync(), greaterThan(PbkFormat.headerLength));
  });
}
