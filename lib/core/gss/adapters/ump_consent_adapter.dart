// © 2026 G-SS CO.,LTD
import 'dart:async';

import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../consent.dart';
import '../ports.dart';

/// IF-UMP via the Google User Messaging Platform (google_mobile_ads).
/// UMP does not report a separate "personalised" choice; personalised ads are allowed
/// only when consent is not required or was obtained, and the ad network applies the
/// user's TCF choices on top.
class UmpConsentAdapter implements ConsentPort {
  UmpConsentAdapter({ConsentInformation? info})
    : _info = info ?? ConsentInformation.instance;

  final ConsentInformation _info;

  @override
  Future<ConsentSnapshot> gatherConsent({
    required bool underAgeOfConsent,
  }) async {
    final done = Completer<void>();
    _info.requestConsentInfoUpdate(
      ConsentRequestParameters(tagForUnderAgeOfConsent: underAgeOfConsent),
      () async {
        await ConsentForm.loadAndShowConsentFormIfRequired((_) {});
        if (!done.isCompleted) done.complete();
      },
      // Offline or service error: fall back to the stored state (IF-UMP).
      (_) {
        if (!done.isCompleted) done.complete();
      },
    );
    await done.future;
    return current();
  }

  @override
  Future<ConsentSnapshot> showPrivacyOptions() async {
    FormError? error;
    await ConsentForm.showPrivacyOptionsForm((e) => error = e);
    if (error != null) throw const PrivacyOptionsUnavailable();
    // US states: 'Do not sell or share' is a choice inside this form. UMP writes it
    // to the IAB GPP string, which the Mobile Ads SDK reads on every request, so ads
    // turn non-personalised without an app-side flag (AC FN19-05).
    return current();
  }

  @override
  Future<ConsentSnapshot> current() async {
    final status = await _info.getConsentStatus();
    final canRequest = await _info.canRequestAds();
    final options = await _info.getPrivacyOptionsRequirementStatus();
    return ConsentSnapshot(
      known: status != ConsentStatus.unknown,
      canRequestAds: canRequest,
      personalisedAllowed:
          canRequest &&
          (status == ConsentStatus.notRequired ||
              status == ConsentStatus.obtained),
      privacyOptionsRequired:
          options == PrivacyOptionsRequirementStatus.required,
    );
  }
}
