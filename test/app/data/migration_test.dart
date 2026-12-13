// © 2026 G-SS CO.,LTD
// A004-T-003 TC-NFR-MIG-01 harness: the live schema matches the exported schema dumps in
// drift_schemas/. Each new schemaVersion adds a dump and tests from N-1 and N-2 here.
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagebloom/data/db/app_database.dart';
import 'package:pagebloom/data/page_blocks.dart';
import 'package:pagebloom/data/repos/entry_repository.dart';

import 'generated_migrations/schema.dart';
import 'generated_migrations/schema_v1.dart' as v1;
import 'generated_migrations/schema_v2.dart' as v2;
import 'generated_migrations/schema_v3.dart' as v3;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;
  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('schema v1: a new database matches the v1 dump', () async {
    final connection = await verifier.startAt(1);
    final db = AppDatabase(connection);
    await verifier.migrateAndValidate(db, 1);
    await db.close();
  });

  test(
    'v1 -> v2 (CR-016): schema matches and old pages keep every byte',
    () async {
      final schema = await verifier.schemaAt(1);
      final old = v1.DatabaseAtV1(schema.newConnection());
      final t = DateTime(2026, 12, 1, 9).millisecondsSinceEpoch ~/ 1000;
      await old.customStatement(
        "INSERT INTO entry (id, created_at, local_date, mode, mood, body, updated_at) "
        "VALUES ('e1', $t, '2026-12-01', 'personal', 4, 'Rainy walk', $t)",
      );
      await old.customStatement(
        "INSERT INTO media_item (id, entry_id, kind, file_name, bytes, slot) "
        "VALUES ('m1', 'e1', 'photo', 'a.bin', 10, 0), "
        "('m2', 'e1', 'voice', 'b.bin', 20, 1)",
      );
      await old.close();

      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(
        db,
        4,
      ); // through v2 to the current schema
      final reader = EntryReader(db);
      final row = (await reader.byId('e1'))!;
      expect(row.body, 'Rainy walk');
      expect(row.blocksJson, isNull);
      final media = await reader.media('e1');
      final blocks = PageBlocks.load(
        blocksJson: row.blocksJson,
        body: row.body,
        media: [for (final m in media) (id: m.id, kind: m.kind)],
      );
      expect(blocks.map((b) => b.kind), [
        BlockKind.text,
        BlockKind.photo,
        BlockKind.voice,
      ]);
      expect(blocks.first.text, 'Rainy walk');
      expect(blocks[1].mediaId, 'm1');
      await db.close();
    },
  );

  test('schema v2: a new database matches the v2 dump', () async {
    final connection = await verifier.startAt(2);
    final db = AppDatabase(connection);
    await verifier.migrateAndValidate(db, 2);
    await db.close();
  });

  for (final from in [1, 2]) {
    test(
      'v$from -> v3 (CR-020): schema matches, pages kept with No branch',
      () async {
        final schema = await verifier.schemaAt(from);
        final t = DateTime(2026, 12, 1, 9).millisecondsSinceEpoch ~/ 1000;
        final insert =
            "INSERT INTO entry (id, created_at, local_date, mode, mood, body, updated_at) "
            "VALUES ('e1', $t, '2026-12-01', 'personal', 4, 'Rainy walk', $t), "
            "('e2', $t, '2026-11-30', 'work', 3, 'Standup', $t)";
        if (from == 1) {
          final old = v1.DatabaseAtV1(schema.newConnection());
          await old.customStatement(insert);
          await old.close();
        } else {
          final old = v2.DatabaseAtV2(schema.newConnection());
          await old.customStatement(insert);
          await old.close();
        }
        final db = AppDatabase(schema.newConnection());
        await verifier.migrateAndValidate(db, 4);
        final rows = await db.select(db.entries).get();
        expect(rows.map((r) => r.id).toSet(), {'e1', 'e2'});
        expect(rows.every((r) => r.branchId == null), isTrue);
        // v4 (CR-029): no title and no stamp on old pages.
        expect(
          rows.every((r) => r.title == null && r.stampedAtMs == null),
          isTrue,
        );
        expect(rows.firstWhere((r) => r.id == 'e1').body, 'Rainy walk');
        expect(await db.select(db.branches).get(), isEmpty);
        await db.close();
      },
    );
  }

  test('schema v3: a new database matches the v3 dump', () async {
    final connection = await verifier.startAt(3);
    final db = AppDatabase(connection);
    await verifier.migrateAndValidate(db, 3);
    await db.close();
  });

  test('v3 -> v4 (CR-029): pages and branches kept, title and stamp empty', () async {
    final schema = await verifier.schemaAt(3);
    final old = v3.DatabaseAtV3(schema.newConnection());
    final t = DateTime(2026, 12, 1, 9).millisecondsSinceEpoch ~/ 1000;
    await old.customStatement(
      "INSERT INTO branch (id, name, created_at) VALUES ('b1', 'Trip', $t)",
    );
    await old.customStatement(
      "INSERT INTO entry (id, created_at, local_date, mode, mood, body, branch_id, updated_at) "
      "VALUES ('e1', $t, '2026-12-01', 'personal', 4, 'Rainy walk', 'b1', $t)",
    );
    await old.close();
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 4);
    final row = (await db.select(db.entries).get()).single;
    expect(row.body, 'Rainy walk');
    expect(row.branchId, 'b1');
    expect(row.title, isNull);
    expect(row.stampedAtMs, isNull);
    await db.close();
  });

  test('schema v4: a new database matches the v4 dump', () async {
    final connection = await verifier.startAt(4);
    final db = AppDatabase(connection);
    await verifier.migrateAndValidate(db, 4);
    await db.close();
  });

  test('schemaVersion has a dump', () async {
    final db = AppDatabase(NativeDatabase.memory());
    expect(GeneratedHelper.versions, contains(db.schemaVersion));
    await db.close();
  });
}
