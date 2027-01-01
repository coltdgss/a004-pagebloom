// © 2026 G-SS CO.,LTD
import 'package:drift/drift.dart';

import 'tables.dart';

part 'app_database.g.dart';

/// Pagebloom local database (Drift on SQLCipher, ADR-0002).
/// Open it with `openEncryptedDatabase` (encrypted_executor.dart); never without a key.
@DriftDatabase(
  tables: [
    Entries,
    MediaItems,
    Tags,
    EntryTags,
    TemplateStates,
    Profiles,
    Settings,
    Entitlements,
    Branches,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Bump with a step in [migration] and a schema dump (drift_schemas/, NFR-MIG-01).
  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    // A failed step throws; BAT-01 keeps the old file untouched and shows MSG-E-09.
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // v2 (CR-016): page blocks. Old pages keep blocks_json null and are read
        // as one text block plus their media (PageBlocks.fromLegacy), so no row
        // is rewritten and nothing can be lost.
        await m.addColumn(entries, entries.blocksJson);
      }
      if (from < 3) {
        // v3 (CR-020): line tree. A new table and a nullable column; every
        // existing page keeps its row and shows under its date, No branch.
        await m.createTable(branches);
        await m.addColumn(entries, entries.branchId);
      }
      if (from < 4) {
        // v4 (CR-029): two nullable columns; old pages keep no title and no
        // stamp and read exactly as before.
        await m.addColumn(entries, entries.title);
        await m.addColumn(entries, entries.stampedAtMs);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
