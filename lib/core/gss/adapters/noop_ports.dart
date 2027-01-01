// © 2026 G-SS CO.,LTD
import '../ports.dart';

/// Used until the Owner creates the Firebase project (gss-app.yaml firebase.*:
/// NEEDS-CONFIRMATION). Sends nothing.
class NoopAnalyticsPort implements AnalyticsPort {
  @override
  Future<void> setCollectionEnabled(bool enabled) async {}

  @override
  Future<void> logEvent(String name, Map<String, Object> params) async {}

  @override
  Future<void> setUserProperty(String name, String? value) async {}
}

/// No Remote Config yet (Firebase project pending): every value unknown, so
/// callers use their built-in defaults.
class NoRemoteConfigPort implements RemoteConfigPort {
  @override
  Future<double?> number(String key) async => null;
}

/// Play age signals: no Flutter binding chosen yet (IF-AGE availability per market is
/// NEEDS-CONFIRMATION). No signal means the app asks the birth year (AC FN19-04).
class NoAgeSignalPort implements AgeSignalPort {
  @override
  Future<int?> minAge() async => null;
}

/// Until T-024: no rewarded ads, so the watch option stays hidden.
class NoRewardedAdPort implements RewardedAdPort {
  @override
  Future<bool> isReady(String placement) async => false;
  @override
  Future<bool> show(String placement) async => false;
}

/// Until T-025: the store is not connected, so buy options stay hidden.
class NoStorePort implements StorePort {
  @override
  Future<bool> available() async => false;
  @override
  Future<Map<String, String>> prices(Set<String> productIds) async => const {};
  @override
  Future<StorePurchaseResult> buy(String productId) async =>
      StorePurchaseResult.failed;
  @override
  Future<Set<String>> owned() async => const {};
}
