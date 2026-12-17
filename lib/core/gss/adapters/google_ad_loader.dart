// © 2026 G-SS CO.,LTD
// IF-ADMOB loader on google_mobile_ads. Every request is built with
// MobileAdsAdapter.adRequest so non-personalised is never forgotten.
import 'dart:async';

import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import '../ads/ad_service.dart';
import '../ports.dart';
import 'mobile_ads_adapter.dart';

class GoogleAdLoader implements AdLoaderPort {
  final Map<String, RewardedAd> _rewarded = {};

  @override
  Future<LoadedAd?> load(
    GssAdFormat format,
    String unitId,
    AdRequestSettings settings, {
    required double width,
  }) {
    final request = MobileAdsAdapter.adRequest(settings);
    switch (format) {
      case GssAdFormat.banner:
        final done = Completer<LoadedAd?>();
        final ad = BannerAd(
          adUnitId: unitId,
          // Fixed 50 dp inline adaptive banner inside the scroll (AD-02).
          size: AdSize.getInlineAdaptiveBannerAdSize(width.truncate(), 50),
          request: request,
          listener: BannerAdListener(
            onAdLoaded: (a) => done.complete(_Loaded(a as AdWithView, 50)),
            onAdFailedToLoad: (a, _) {
              a.dispose();
              done.complete(null);
            },
          ),
        );
        unawaited(ad.load());
        return done.future;
      case GssAdFormat.native:
        final done = Completer<LoadedAd?>();
        final ad = NativeAd(
          adUnitId: unitId,
          request: request,
          // The small template carries the AdChoices icon (AC-AD01-03).
          nativeTemplateStyle: NativeTemplateStyle(
            templateType: TemplateType.small,
          ),
          listener: NativeAdListener(
            onAdLoaded: (a) => done.complete(_Loaded(a as AdWithView, 96)),
            onAdFailedToLoad: (a, _) {
              a.dispose();
              done.complete(null);
            },
          ),
        );
        unawaited(ad.load());
        return done.future;
      case GssAdFormat.rewarded:
      case GssAdFormat.interstitial:
        return Future.value(); // full-screen formats are not slots
    }
  }

  @override
  Future<bool> prepareRewarded(String unitId, AdRequestSettings settings) {
    if (_rewarded.containsKey(unitId)) return Future.value(true);
    final done = Completer<bool>();
    RewardedAd.load(
      adUnitId: unitId,
      request: MobileAdsAdapter.adRequest(settings),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewarded[unitId] = ad;
          done.complete(true);
        },
        onAdFailedToLoad: (_) => done.complete(false),
      ),
    );
    return done.future.timeout(
      const Duration(seconds: 8),
      onTimeout: () => false,
    );
  }

  @override
  Future<bool> showRewarded(String unitId) {
    final ad = _rewarded.remove(unitId);
    if (ad == null) return Future.value(false);
    final done = Completer<bool>();
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        if (!done.isCompleted) done.complete(earned);
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        if (!done.isCompleted) done.complete(false);
      },
    );
    ad.show(onUserEarnedReward: (_, _) => earned = true);
    return done.future;
  }

  @override
  Future<bool> showInterstitial(String unitId, AdRequestSettings settings) {
    final done = Completer<bool>();
    Timer? timer;
    InterstitialAd.load(
      adUnitId: unitId,
      request: MobileAdsAdapter.adRequest(settings),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          if (done.isCompleted) {
            ad.dispose(); // too late: the moment after the share has passed
            return;
          }
          timer?.cancel();
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (a) {
              a.dispose();
              if (!done.isCompleted) done.complete(true);
            },
            onAdFailedToShowFullScreenContent: (a, _) {
              a.dispose();
              if (!done.isCompleted) done.complete(false);
            },
          );
          ad.show();
        },
        onAdFailedToLoad: (_) {
          if (!done.isCompleted) done.complete(false);
        },
      ),
    );
    // A slow load is dropped: the ad never appears long after the share.
    timer = Timer(const Duration(seconds: 5), () {
      if (!done.isCompleted) done.complete(false);
    });
    return done.future;
  }
}

class _Loaded implements LoadedAd {
  _Loaded(this._ad, this.height);
  final AdWithView _ad;
  @override
  final double height;
  @override
  Widget build(BuildContext context) => AdWidget(ad: _ad);
  @override
  void dispose() => _ad.dispose();
}
