// © 2026 G-SS CO.,LTD
// A004-CR-032 S3: which Spaces are open, and how a locked one opens.
import '../../core/gss/ports.dart';
import '../../data/repos/settings_repository.dart';
import '../templates/themes.dart';

/// One-time Play product that opens every locked Space (and later ones).
/// Its price is set by the Owner at the Money gate; until the store returns a
/// price the buy button stays hidden.
const spacesPackSku = 'spaces_pack_lifetime';

/// The Space given for a 30-day writing streak (A004-DEC-24 streak gifts).
const streakGiftSpace = PagebloomTheme.candy;
const streakGiftDays = 30;

/// A locked Space opens for good after one earned reward (TBL-07
/// `spaces.unlocked`, reusing AD-04 `A004_rewarded_framepack` and the SCR-16
/// unlock sheet), with the Spaces pack, or with a 30-day streak (Candy Pop).
/// Users under 13 see only the free Spaces: no ad, no purchase (ADR-0003).
class SpaceUnlocks {
  SpaceUnlocks({
    required this.settings,
    required this.packOwned,
    required this.under13,
    required this.rewardedOffered,
    this.rewarded,
  });

  final SettingsRepository settings;
  final bool Function() packOwned;
  final bool Function() under13;
  final bool Function() rewardedOffered;
  final RewardedAdPort? rewarded;

  static const key = 'spaces.unlocked';
  static const placement = 'A004_rewarded_framepack'; // AD-04
  final Set<String> _unlocked = {};

  Future<void> load() async {
    _unlocked
      ..clear()
      ..addAll(
        (await settings.read(key) ?? '').split(',').where((p) => p.isNotEmpty),
      );
  }

  bool isOpen(PagebloomTheme t) =>
      t.free || (!under13() && (packOwned() || _unlocked.contains(t.id)));

  /// Locked Spaces are not shown at all under 13 (nothing to unlock there).
  bool isListed(PagebloomTheme t) => t.free || !under13();

  bool get canOfferAd => rewarded != null && rewardedOffered() && !under13();

  /// Shows the rewarded ad; true only when the reward was earned.
  Future<bool> watchToUnlock(PagebloomTheme t) async {
    final ad = rewarded;
    if (ad == null || !canOfferAd) return false;
    try {
      if (!await ad.isReady(placement)) return false;
      if (!await ad.show(placement)) return false;
    } on Object {
      return false;
    }
    await _open(t);
    return true;
  }

  /// Opens the streak gift once the current streak reaches 30 days. True
  /// when it opened just now (the picker then says so).
  Future<bool> grantStreakGift(int streakDays) async {
    if (streakDays < streakGiftDays || under13()) return false;
    if (_unlocked.contains(streakGiftSpace.id)) return false;
    await _open(streakGiftSpace);
    return true;
  }

  Future<void> _open(PagebloomTheme t) async {
    _unlocked.add(t.id);
    await settings.write(key, _unlocked.join(','));
  }
}
