// © 2026 G-SS CO.,LTD
// IF-ADMOB placements for every GSS app (T-024). One gate decides whether a
// request may be made: ads SDK allowed (age known, 13+, consent), not ad-free
// (Remove ads, holdout cohort) and a unit id configured for this build.
import 'package:material_ui/material_ui.dart';

import '../ports.dart';

enum GssAdFormat { banner, native, rewarded, interstitial }

/// A loaded ad that can be put on screen once.
abstract class LoadedAd {
  double get height;
  Widget build(BuildContext context);
  void dispose();
}

/// The ads SDK behind the service; tests use a fake.
abstract interface class AdLoaderPort {
  Future<LoadedAd?> load(
    GssAdFormat format,
    String unitId,
    AdRequestSettings settings, {
    required double width,
  });

  /// Loads a rewarded ad and keeps it ready; true when one is ready.
  Future<bool> prepareRewarded(String unitId, AdRequestSettings settings);

  /// Shows the prepared rewarded ad; true only when the reward was earned.
  Future<bool> showRewarded(String unitId);

  /// Loads and shows an interstitial; true when one was shown.
  Future<bool> showInterstitial(String unitId, AdRequestSettings settings);
}

/// Store for interstitial pacing (TBL-07 in the app).
abstract interface class AdPacingStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

/// RULE-05 pacing for an interstitial placement: at most one per [gap] and
/// [perDay] a day, counted on this device only.
class InterstitialPacing {
  InterstitialPacing(
    this.store, {
    this.gap = const Duration(minutes: 5),
    this.perDay = 3,
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now;

  final AdPacingStore store;
  final Duration gap;
  final int perDay;
  final DateTime Function() clock;

  static const lastKey = 'ad_last_interstitial_at';
  static const todayKey = 'ad_interstitials_today';

  static String _day(DateTime t) =>
      '${t.year}-${t.month.toString().padLeft(2, '0')}-'
      '${t.day.toString().padLeft(2, '0')}';

  Future<bool> mayShow() async {
    final now = clock();
    final last = DateTime.tryParse(await store.read(lastKey) ?? '');
    if (last != null && now.difference(last) < gap) return false;
    return await _countToday(now) < perDay;
  }

  Future<int> _countToday(DateTime now) async {
    final raw = (await store.read(todayKey) ?? '').split('|');
    return raw.length == 2 && raw[0] == _day(now)
        ? int.tryParse(raw[1]) ?? 0
        : 0;
  }

  Future<void> shown() async {
    final now = clock();
    await store.write(lastKey, now.toIso8601String());
    await store.write(todayKey, '${_day(now)}|${await _countToday(now) + 1}');
  }
}

/// Unit names (gss-app.yaml ad_units) to AdMob unit ids for this build.
class AdUnits {
  const AdUnits(this.ids);
  final Map<String, String> ids;

  /// Google's public test units: they only ever serve test ads.
  static const testIds = {
    GssAdFormat.banner: 'ca-app-pub-3940256099942544/9214589741',
    GssAdFormat.native: 'ca-app-pub-3940256099942544/2247696110',
    GssAdFormat.rewarded: 'ca-app-pub-3940256099942544/5224354917',
    GssAdFormat.interstitial: 'ca-app-pub-3940256099942544/1033173712',
  };

  String? idFor(String name) {
    final id = ids[name];
    return id == null || id.isEmpty ? null : id;
  }
}

class AdService {
  AdService({
    required this.settings,
    required this.loader,
    required this.units,
    bool Function()? adFree,
    this.changes,
  }) : adFree = adFree ?? (() => false);

  /// Fires when [adFree] may have changed (purchase, restore); slots on
  /// screen then drop their ad at once, without a restart (AC FN12-01).
  final Listenable? changes;

  /// Current request settings, or null when no ad request is allowed
  /// (PrivacyService.adSettings).
  final AdRequestSettings? Function() settings;
  final AdLoaderPort loader;
  final AdUnits units;

  /// Remove ads bought (T-025) or holdout cohort (T-026).
  final bool Function() adFree;

  /// Settings for a request on [unit], or null when none may be made.
  AdRequestSettings? allowed(String unit) {
    if (adFree()) return null;
    if (units.idFor(unit) == null) return null;
    return settings();
  }

  Future<LoadedAd?> load(
    GssAdFormat format,
    String unit, {
    required double width,
  }) async {
    final s = allowed(unit);
    if (s == null) return null;
    try {
      return await loader.load(format, units.idFor(unit)!, s, width: width);
    } on Object {
      return null; // no fill or offline: collapse, never block
    }
  }

  RewardedAdPort rewarded(String unit) => _Rewarded(this, unit);

  /// An interstitial on [unit] if the gate and [pacing] allow; true when shown.
  Future<bool> interstitial(String unit, InterstitialPacing pacing) async {
    final s = allowed(unit);
    if (s == null || !await pacing.mayShow()) return false;
    try {
      final shown = await loader.showInterstitial(units.idFor(unit)!, s);
      if (shown) await pacing.shown();
      return shown;
    } on Object {
      return false; // no fill or offline: nothing happens
    }
  }
}

class _Rewarded implements RewardedAdPort {
  _Rewarded(this._ads, this._unit);
  final AdService _ads;
  final String _unit;

  @override
  Future<bool> isReady(String placement) async {
    final s = _ads.allowed(_unit);
    if (s == null) return false;
    try {
      return await _ads.loader.prepareRewarded(_ads.units.idFor(_unit)!, s);
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> show(String placement) async {
    if (_ads.allowed(_unit) == null) return false;
    try {
      return await _ads.loader.showRewarded(_ads.units.idFor(_unit)!);
    } on Object {
      return false;
    }
  }
}
