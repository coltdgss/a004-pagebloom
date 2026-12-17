// © 2026 G-SS CO.,LTD
// A004-T-003: encrypted DB and entry repositories (NFR-SEC-02, TBL-01..08, BAT-02).
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:pagebloom/data/db/app_database.dart';
import 'package:pagebloom/data/db/encrypted_executor.dart';
import 'package:pagebloom/data/repos/entry_repository.dart';
import 'package:pagebloom/data/repos/settings_repository.dart';
import 'package:sqlite3/sqlite3.dart';

final key = List<int>.generate(32, (i) => i * 7 % 256);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('pb_db'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('SQLCipher is the loaded library', () {
    final db = sqlite3.openInMemory();
    final v = db.select('PRAGMA cipher_version').first.values.first as String;
    expect(v, isNotEmpty);
    db.close();
  });

  test('entry body is not stored in plain text and a wrong key cannot open the file', () async {
    final file = File('${dir.path}/pb.db');
    final db = openEncryptedDatabase(file, key);
    final writer = EntryWriter(db);
    await writer.create(
      const EntryDraft(
        mode: 'personal',
        mood: 4,
        localDate: '2026-12-12',
        body: 'SECRET-DIARY-TEXT',
      ),
    );
    await db.close();

    final bytes = file.readAsBytesSync();
    expect(String.fromCharCodes(bytes).contains('SECRET-DIARY-TEXT'), isFalse);
    expect(
      String.fromCharCodes(bytes.take(16)).startsWith('SQLite format'),
      isFalse,
    );

    final raw = sqlite3.open(file.path);
    expect(() => applyKey(raw, 'ff' * 32), throwsA(isA<SqliteException>()));
    raw.close();

    final again = openEncryptedDatabase(file, key);
    final rows = await EntryReader(again).byLocalDate('2026-12-12');
    expect(rows.single.body, 'SECRET-DIARY-TEXT');
    await again.close();
  });

  group('repositories', () {
    late AppDatabase db;
    var now = DateTime(2026, 12, 12, 9);
    setUp(() {
      db = openEncryptedDatabase(File('${dir.path}/r.db'), key);
      now = DateTime(2026, 12, 12, 9);
    });
    tearDown(() => db.close());

    test('create, tags, update, trash, restore', () async {
      final w = EntryWriter(db, clock: () => now);
      final r = EntryReader(db);
      final id = await w.create(
        const EntryDraft(
          mode: 'work',
          mood: 3,
          localDate: '2026-12-12',
          tags: ['Focus', 'focus', 'team'],
        ),
      );
      expect(await r.tags(id), ['focus', 'team']);
      await w.update(
        id,
        const EntryDraft(
          mode: 'work',
          mood: 5,
          localDate: '2026-12-12',
          tags: ['team'],
        ),
      );
      expect((await r.byId(id))!.mood, 5);
      expect(await r.tags(id), ['team']);
      await w.moveToTrash(id);
      expect(await r.byLocalDate('2026-12-12'), isEmpty);
      expect((await r.trash()).single.id, id);
      await w.restore(id);
      expect((await r.byLocalDate('2026-12-12')).single.id, id);
    });

    test('mood outside 1-5 is rejected by the table', () async {
      final w = EntryWriter(db);
      expect(
        () => w.create(
          const EntryDraft(mode: 'work', mood: 6, localDate: '2026-12-12'),
        ),
        throwsA(anything),
      );
    });

    test('BAT-02 purge removes entries trashed over 30 days and returns their files', () async {
      final w = EntryWriter(db, clock: () => now);
      final oldId = await w.create(
        const EntryDraft(mode: 'personal', mood: 2, localDate: '2026-11-01'),
      );
      final newId = await w.create(
        const EntryDraft(mode: 'personal', mood: 2, localDate: '2026-12-01'),
      );
      await db
          .into(db.mediaItems)
          .insert(
            MediaItemsCompanion.insert(
              id: 'm1',
              entryId: oldId,
              kind: 'photo',
              fileName: 'm1.bin',
              bytes: 10,
            ),
          );
      await w.moveToTrash(oldId);
      now = now.add(const Duration(days: 20));
      await w.moveToTrash(newId);
      now = now.add(const Duration(days: 11));
      expect(await w.purgeTrash(), ['m1.bin']);
      expect(await EntryReader(db).byId(oldId), isNull);
      expect(await EntryReader(db).byId(newId), isNotNull);
      expect(await EntryReader(db).media(oldId), isEmpty);
      expect(await w.purgeTrash(), isEmpty);
    });

    test('settings key/value', () async {
      final s = SettingsRepository(db);
      expect(await s.read('age_group'), isNull);
      await s.write('age_group', '18p');
      await s.write('age_group', '16_17');
      expect(await s.read('age_group'), '16_17');
    });
  });
}
