// © 2026 G-SS CO.,LTD
import 'age.dart';
import 'analytics.dart';
import 'consent.dart';
import 'ports.dart';
import 'privacy_policy.dart';

/// Privacy orchestration (SVC-12): age band, then consent, then (only if allowed) the
/// ads SDK and analytics. Screens for the age question and Privacy options call into it.
class PrivacyService {
  PrivacyService({
    required this.store,
    required this.ageSignal,
    required this.consent,
    required this.ads,
    required this.analytics,
    DateTime Function()? clock,
    this.adultMaxRating = AdContentRating.t,
  }) : _clock = clock ?? DateTime.now;

  static const ageBandKey = 'gss.age_band';
  static const doNotSellKey = 'gss.do_not_sell';

  final PrivacyStore store;
  final AgeSignalPort ageSignal;
  final ConsentPort consent;
  final AdsSdkPort ads;
  final GssAnalytics analytics;
  final AdContentRating adultMaxRating;
  final DateTime Function() _clock;

  AgeBand? _band;
  ConsentSnapshot _consent = ConsentSnapshot.unknown;
  bool _doNotSell = false;

  AgeBand? get band => _band;
  PrivacyDecision get decision => PrivacyDecision.from(
    PrivacyInputs(
      band: _band,
      consent: _consent,
      doNotSell: _doNotSell,
      adultMaxRating: adultMaxRating,
    ),
  );

  /// App start. Returns true when the age question (SCR-02) must be shown.
  Future<bool> start() async {
    _band = AgeBand.fromCode(await store.read(ageBandKey));
    _doNotSell = await store.read(doNotSellKey) == 'true';
    if (_band == null) {
      final min = await ageSignal.minAge();
      if (min != null) await _saveBand(AgeBand.fromStoreRange(minAge: min));
    }
    if (_band == null) {
      await _apply();
      return true;
    }
    await _afterAgeKnown();
    return false;
  }

  /// Answer to the neutral birth-year question (AC FN19-04).
  Future<AgeBand> setBirthYear(int birthYear) async {
    final band = AgeBand.fromBirthYear(birthYear, now: _clock());
    await _saveBand(band);
    await _afterAgeKnown();
    return band;
  }

  /// Privacy options (AC FN19-03). Throws [PrivacyOptionsUnavailable] when the form
  /// cannot be shown (offline); the stored decision stays as it was.
  Future<void> openPrivacyOptions() async {
    _consent = await consent.showPrivacyOptions();
    await _apply();
  }

  /// "Do not sell or share my info" / GPC (AC FN19-05).
  Future<void> setDoNotSell(bool value) async {
    _doNotSell = value;
    await store.write(doNotSellKey, value ? 'true' : 'false');
    await _apply();
  }

  Future<void> _saveBand(AgeBand band) async {
    _band = band;
    await store.write(ageBandKey, band.code);
  }

  Future<void> _afterAgeKnown() async {
    if (_band == AgeBand.u13) {
      // No consent form and no ads SDK for under 13 (ADR-0003).
      _consent = ConsentSnapshot.unknown;
    } else {
      _consent = await consent.gatherConsent(underAgeOfConsent: _band!.isMinor);
    }
    await _apply();
    final band = _band!.analyticsBand;
    if (band != null) await analytics.logEvent('gss_age_band', {'band': band});
    if (_band != AgeBand.u13) {
      await analytics.logEvent('gss_consent_result', {
        'ump_status': _consent.canRequestAds ? 'can_request' : 'blocked',
        'personalized': decision.personalisedAds,
        'region_group': _consent.privacyOptionsRequired ? 'regulated' : 'other',
      });
    }
  }

  /// Settings for an ad request now, or null when none may be made (age
  /// unknown, under 13, no consent, or the SDK has not started).
  AdRequestSettings? get adSettings {
    final d = decision;
    if (!d.adsSdkAllowed || !ads.initialised) return null;
    return AdRequestSettings(
      nonPersonalised: !d.personalisedAds,
      maxAdContentRating: d.maxAdContentRating.code,
      teenTreatment: d.teenTreatment,
    );
  }

  Future<void> _apply() async {
    final d = decision;
    await analytics.apply(d);
    if (!d.adsSdkAllowed) return;
    final settings = AdRequestSettings(
      nonPersonalised: !d.personalisedAds,
      maxAdContentRating: d.maxAdContentRating.code,
      teenTreatment: d.teenTreatment,
    );
    if (ads.initialised) {
      await ads.update(settings);
    } else {
      await ads.start(settings);
    }
  }
}
