// © 2026 G-SS CO.,LTD
import 'age.dart';
import 'consent.dart';

/// Ad content ceilings (AdMob max_ad_content_rating values).
enum AdContentRating {
  g('G'),
  pg('PG'),
  t('T'),
  ma('MA');

  const AdContentRating(this.code);
  final String code;
}

/// Inputs the policy needs. Everything else (screens, tables) stays in the app.
class PrivacyInputs {
  const PrivacyInputs({
    required this.band,
    required this.consent,
    this.doNotSell = false,
    this.adultMaxRating = AdContentRating.t,
  });

  /// Null until the store signal or the birth-year answer is known.
  final AgeBand? band;
  final ConsentSnapshot consent;

  /// US opt-out ("Do not sell or share") or a GPC signal (AC FN19-05).
  final bool doNotSell;

  /// Ceiling for adults. Per-app setting; Pagebloom default T is PROVISIONAL.
  final AdContentRating adultMaxRating;
}

/// What the app may do right now (SVC-12, RULE-08, RULE-11, ADR-0003).
class PrivacyDecision {
  const PrivacyDecision._({
    required this.adsSdkAllowed,
    required this.analyticsAllowed,
    required this.personalisedAds,
    required this.maxAdContentRating,
    required this.teenTreatment,
    required this.purchasesVisible,
    required this.rewardedOffered,
  });

  factory PrivacyDecision.from(PrivacyInputs i) {
    final band = i.band;
    final bandKnown = band != null;
    final u13 = band == AgeBand.u13;
    // Unknown age counts as a minor until known (IF-AGE).
    final minor = band == null || band.isMinor;

    final adsSdkAllowed =
        bandKnown && !u13 && i.consent.known && i.consent.canRequestAds;
    final personalised =
        adsSdkAllowed &&
        !minor &&
        i.consent.personalisedAllowed &&
        !i.doNotSell;

    return PrivacyDecision._(
      adsSdkAllowed: adsSdkAllowed,
      analyticsAllowed: bandKnown && !u13,
      personalisedAds: personalised,
      maxAdContentRating: minor ? AdContentRating.pg : i.adultMaxRating,
      teenTreatment: minor,
      purchasesVisible: bandKnown && !u13,
      rewardedOffered: adsSdkAllowed,
    );
  }

  /// The ads SDK may be initialised and ads requested (never for u13, never before
  /// age and consent are known, never while canRequestAds() is false).
  final bool adsSdkAllowed;

  /// gss_* analytics may be sent (off for u13 and while age is unknown).
  final bool analyticsAllowed;

  /// Personalised ads; otherwise every request is non-personalised (npa=1).
  final bool personalisedAds;

  /// Content ceiling: PG for anyone under 18 or of unknown age (AC FN19-02).
  final AdContentRating maxAdContentRating;

  /// Ask the ad network for teen (age-restricted) treatment.
  final bool teenTreatment;

  /// Purchase entry points are shown (hidden for u13, RULE-11).
  final bool purchasesVisible;

  /// A rewarded ad may be offered (u13 gets packs free instead, AC-AD04-01).
  final bool rewardedOffered;
}
