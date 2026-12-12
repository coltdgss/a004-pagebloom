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
      await verifier.migrateAndValidate(db, 2);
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

  test('schemaVersion has a dump', () async {
    final db = AppDatabase(NativeDatabase.memory());
    expect(GeneratedHelper.versions, contains(db.schemaVersion));
    await db.close();
  });
}
