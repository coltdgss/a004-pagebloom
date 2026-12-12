import '../ports.dart';

/// In-memory PrivacyStore. Interim only: the app swaps in a store backed by TBL-07
/// (SettingsRepository, A004-T-003) once both tasks are merged. With this store the age
/// question comes back on every cold start.
class MemoryPrivacyStore implements PrivacyStore {
  final Map<String, String> _data = {};
  @override
  Future<String?> read(String key) async => _data[key];
  @override
  Future<void> write(String key, String value) async => _data[key] = value;
}
