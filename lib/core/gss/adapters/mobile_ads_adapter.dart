// © 2026 G-SS CO.,LTD
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../ports.dart';

/// IF-ADMOB via google_mobile_ads. Only PrivacyService starts it, after age and consent.
class MobileAdsAdapter implements AdsSdkPort {
  MobileAdsAdapter({MobileAds? ads}) : _ads = ads ?? MobileAds.instance;

  final MobileAds _ads;
  bool _initialised = false;
  AdRequestSettings? _settings;

  @override
  bool get initialised => _initialised;

  /// Settings in force; ad loaders build each AdRequest with [adRequest].
  AdRequestSettings? get settings => _settings;

  @override
  Future<void> start(AdRequestSettings settings) async {
    await update(settings);
    await _ads.initialize();
    _initialised = true;
  }

  @override
  Future<void> update(AdRequestSettings settings) async {
    _settings = settings;
    await _ads.updateRequestConfiguration(requestConfiguration(settings));
  }

  static RequestConfiguration requestConfiguration(AdRequestSettings s) =>
      RequestConfiguration(
        maxAdContentRating: s.maxAdContentRating,
        ageRestrictedTreatment: s.teenTreatment
            ? AgeRestrictedTreatment.teen
            : AgeRestrictedTreatment.unspecified,
      );

  /// Every ad request goes through here, so non-personalised is never forgotten.
  static AdRequest adRequest(AdRequestSettings s) =>
      AdRequest(nonPersonalizedAds: s.nonPersonalised);
}
