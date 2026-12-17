// © 2026 G-SS CO.,LTD
import 'consent.dart';

/// Ports the shared core needs from the platform. Adapters live in `adapters/`;
/// tests use fakes. No port ever receives user content (RULE-07).

abstract interface class ConsentPort {
  /// Refreshes consent info and shows the consent form when required.
  /// Must complete before any ads SDK call (AC FN19-01).
  Future<ConsentSnapshot> gatherConsent({required bool underAgeOfConsent});

  /// Reopens the consent choices (Privacy options, AC FN19-03).
  Future<ConsentSnapshot> showPrivacyOptions();

  /// Last known state without network.
  Future<ConsentSnapshot> current();
}

abstract interface class AgeSignalPort {
  /// Lower bound of the store age range, or null when the store gives no signal.
  Future<int?> minAge();
}

/// Ad request settings derived from a PrivacyDecision.
class AdRequestSettings {
  const AdRequestSettings({
    required this.nonPersonalised,
    required this.maxAdContentRating,
    required this.teenTreatment,
  });

  final bool nonPersonalised;
  final String maxAdContentRating;
  final bool teenTreatment;
}

abstract interface class AdsSdkPort {
  bool get initialised;

  /// Applies settings, then initialises the SDK once.
  Future<void> start(AdRequestSettings settings);

  /// Applies new settings to future requests (age or consent changed).
  Future<void> update(AdRequestSettings settings);
}

abstract interface class AnalyticsPort {
  Future<void> setCollectionEnabled(bool enabled);
  Future<void> logEvent(String name, Map<String, Object> params);

  /// A GA4 user property: attached to every later event of this install.
  Future<void> setUserProperty(String name, String? value);
}

/// Remote Config values a GSS app reads (IF-RC). Null = not fetched.
abstract interface class RemoteConfigPort {
  Future<double?> number(String key);
}

/// Small key-value store for privacy state (backed by TBL-07 settings in the app).
abstract interface class PrivacyStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

/// Rewarded ads (T-024 wires the AdMob adapter). [show] resolves true only
/// when the user earned the reward.
abstract interface class RewardedAdPort {
  Future<bool> isReady(String placement);
  Future<bool> show(String placement);
}

enum StorePurchaseResult { purchased, cancelled, pending, failed }

/// Play Billing for one-time products (T-025 wires the adapter). Prices are
/// localised strings from the store; the app never sets its own price text.
abstract interface class StorePort {
  Future<bool> available();
  Future<Map<String, String>> prices(Set<String> productIds);
  Future<StorePurchaseResult> buy(String productId);

  /// Product ids the store says this user owns (restore on a new phone).
  Future<Set<String>> owned();
}

/// Where an app keeps what the user owns (TBL-08 in the app). One row per
/// product id; never holds a raw purchase token.
abstract interface class EntitlementStore {
  Future<bool> owns(String sku);
  Future<void> grant(String sku);
}
