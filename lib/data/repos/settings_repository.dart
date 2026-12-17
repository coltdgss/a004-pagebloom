// © 2026 G-SS CO.,LTD
import '../db/app_database.dart';

/// REPO-SETTINGS-R / REPO-SETTINGS-W over TBL-07 (key/value).
class SettingsRepository {
  SettingsRepository(this._db);
  final AppDatabase _db;

  Future<String?> read(String key) async => (await (_db.select(
    _db.settings,
  )..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Future<void> write(String key, String value) => _db
      .into(_db.settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));

  Future<void> delete(String key) =>
      (_db.delete(_db.settings)..where((s) => s.key.equals(key))).go();
}
