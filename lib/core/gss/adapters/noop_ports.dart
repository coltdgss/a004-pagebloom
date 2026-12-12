// © 2026 G-SS CO.,LTD
import '../ports.dart';

/// Used until the Owner creates the Firebase project (gss-app.yaml firebase.*:
/// NEEDS-CONFIRMATION). Sends nothing.
class NoopAnalyticsPort implements AnalyticsPort {
  @override
  Future<void> setCollectionEnabled(bool enabled) async {}

  @override
  Future<void> logEvent(String name, Map<String, Object> params) async {}
}

/// Play age signals: no Flutter binding chosen yet (IF-AGE availability per market is
/// NEEDS-CONFIRMATION). No signal means the app asks the birth year (AC FN19-04).
class NoAgeSignalPort implements AgeSignalPort {
  @override
  Future<int?> minAge() async => null;
}
