// © 2026 G-SS CO.,LTD
// Fakes for the T-024 ad placements: no SDK, every request recorded.
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/core/gss/ads/ad_service.dart';
import 'package:pagebloom/core/gss/ports.dart';
import 'package:pagebloom/features/ads/frame_packs.dart';
import 'package:pagebloom/app/bootstrap.dart' show SettingsPacingStore;
import 'package:pagebloom/data/repos/settings_repository.dart';

class FakeAd implements LoadedAd {
  static const key = ValueKey('fake.ad');
  bool disposed = false;
  @override
  double get height => 60;
  @override
  Widget build(BuildContext context) =>
      const SizedBox(key: key, height: 60, child: Text('Sponsored'));
  @override
  void dispose() => disposed = true;
}

class AdRequest {
  AdRequest(this.format, this.unitId, this.settings);
  final GssAdFormat format;
  final String unitId;
  final AdRequestSettings settings;
}

class FakeAdLoader implements AdLoaderPort {
  /// false = offline or no fill.
  bool fill = true;

  /// false = the user closed the rewarded ad before the reward.
  bool earn = true;
  final requests = <AdRequest>[];
  int rewardedShown = 0;
  int interstitials = 0;

  @override
  Future<LoadedAd?> load(
    GssAdFormat format,
    String unitId,
    AdRequestSettings settings, {
    required double width,
  }) async {
    requests.add(AdRequest(format, unitId, settings));
    return fill ? FakeAd() : null;
  }

  @override
  Future<bool> prepareRewarded(String unitId, AdRequestSettings s) async {
    requests.add(AdRequest(GssAdFormat.rewarded, unitId, s));
    return fill;
  }

  @override
  Future<bool> showRewarded(String unitId) async {
    rewardedShown++;
    return earn;
  }

  @override
  Future<bool> showInterstitial(String unitId, AdRequestSettings s) async {
    requests.add(AdRequest(GssAdFormat.interstitial, unitId, s));
    if (!fill) return false;
    interstitials++;
    return true;
  }
}

const adultAds = AdRequestSettings(
  nonPersonalised: false,
  maxAdContentRating: 'T',
  teenTreatment: false,
);

/// Units for every A004 placement (dev test ids).
final testUnits = AdUnits({
  for (final n in [
    'A004_native_history',
    'A004_banner_stats',
    'A004_interstitial_export',
    'A004_rewarded_framepack',
    'A004_rewarded_sticker',
  ])
    n: 'test/$n',
});

/// One ad world: gate state the test can flip.
class AdWorld {
  AdWorld(this.settingsRepo, {DateTime Function()? clock})
    : pacing = InterstitialPacing(
        SettingsPacingStore(settingsRepo),
        clock: clock,
      );

  final SettingsRepository settingsRepo;
  final loader = FakeAdLoader();
  final InterstitialPacing pacing;

  /// null = no request allowed (u13, no consent, SDK not started).
  AdRequestSettings? request = adultAds;
  bool adFree = false;
  bool u13 = false;

  late final ads = AdService(
    settings: () => request,
    loader: loader,
    units: testUnits,
    adFree: () => adFree,
  );

  late final packs = FramePacks(
    settings: settingsRepo,
    adFree: () => adFree,
    under13: () => u13,
    rewardedOffered: () => request != null,
    rewarded: ads.rewarded('A004_rewarded_framepack'),
  );
}
