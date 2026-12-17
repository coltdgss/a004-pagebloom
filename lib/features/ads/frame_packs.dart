// © 2026 G-SS CO.,LTD
// A004-T-024 FN-13: extra frame packs and their rewarded unlock (AD-04).
import '../../core/gss/ports.dart';
import '../../data/repos/settings_repository.dart';
import '../templates/frames.dart';

/// Which extra frame packs are open. A pack opens for good after one earned
/// reward (TBL-07 `frames.unlocked`), with Remove ads, or at once for users
/// under 13, who never see an ad (RULE-11, A004-DEC-09).
class FramePacks {
  FramePacks({
    required this.settings,
    required this.adFree,
    required this.under13,
    required this.rewardedOffered,
    this.rewarded,
  });

  final SettingsRepository settings;

  /// Remove ads bought (T-025).
  final bool Function() adFree;
  final bool Function() under13;

  /// The age and consent state allow a rewarded ad (13+, resolved consent).
  final bool Function() rewardedOffered;
  final RewardedAdPort? rewarded;

  static const key = 'frames.unlocked';
  static const placement = 'A004_rewarded_framepack';
  final Set<String> _unlocked = {};

  Future<void> load() async {
    _unlocked
      ..clear()
      ..addAll(
        (await settings.read(key) ?? '').split(',').where((p) => p.isNotEmpty),
      );
  }

  bool isOpen(FrameFamily f) =>
      f.pack == null || adFree() || under13() || _unlocked.contains(f.pack);

  /// Whether a "Watch an ad" offer may be made at all.
  bool get canOfferAd => rewarded != null && rewardedOffered() && !under13();

  /// EVT-SCR16-01: shows the rewarded ad; true only when the reward was
  /// earned, and then the pack stays open for good.
  Future<bool> watchToUnlock(String pack) async {
    final ad = rewarded;
    if (ad == null || !canOfferAd) return false;
    try {
      if (!await ad.isReady(placement)) return false;
      if (!await ad.show(placement)) return false; // closed before the reward
    } on Object {
      return false;
    }
    _unlocked.add(pack);
    await settings.write(key, _unlocked.join(','));
    return true;
  }
}
