// © 2026 G-SS CO.,LTD
// CR-017/CR-018: sticker unlocks. Real-money prices only (no coins); one gift
// choice after a pack purchase, then exactly one upgrade offer.
import '../ports.dart';
import 'sticker_catalog.dart';
import 'sticker_wallet.dart';

/// What the shop may offer this user right now (from PrivacyDecision).
class ShopGates {
  const ShopGates({required this.purchases, required this.rewarded});

  /// Under 13 or age unknown: false (ADR-0003).
  final bool purchases;

  /// Ads SDK allowed (age known, 13+, consent): see PrivacyDecision.
  final bool rewarded;

  static const none = ShopGates(purchases: false, rewarded: false);
}

class UnlockChoices {
  const UnlockChoices({this.watch = false, this.packPrice, this.rewardsLeft});
  final bool watch;
  final String? packPrice;
  final int? rewardsLeft;
  bool get any => watch || packPrice != null;
}

/// The single follow-up offer after a gift (CR-018).
class UpgradeOffer {
  const UpgradeOffer({required this.productId, required this.price});
  final String productId;
  final String price;
}

class StickerShop {
  StickerShop({
    required this.wallet,
    required this.store,
    required this.rewardedAds,
    required this.gates,
    required this.productPrefix,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final StickerWallet wallet;
  final StorePort store;
  final RewardedAdPort rewardedAds;
  final ShopGates Function() gates;

  /// e.g. `pagebloom` -> product `pagebloom.stk_goofy_buds`.
  final String productPrefix;
  final DateTime Function() _clock;

  static const rewardedPlacement = 'sticker_unlock';

  StickerCatalog get catalog => wallet.catalog;

  String productFor(String packId) => '$productPrefix.stk_$packId';
  String get bundleProduct => '$productPrefix.stk_${catalog.bundleId}';

  /// Locked stickers are shown (with a lock badge) only to users who may
  /// unlock them; others see what they own.
  bool get showLocked {
    final g = gates();
    return g.purchases || g.rewarded;
  }

  Future<UnlockChoices> choicesFor(String stickerId) async {
    final g = gates();
    final pack = catalog.packOf(stickerId);
    if (pack == null || wallet.owns(stickerId)) return const UnlockChoices();
    final left = wallet.rewardsLeft(_clock());
    final watch =
        g.rewarded && left > 0 && await rewardedAds.isReady(rewardedPlacement);
    String? price;
    if (g.purchases && await store.available()) {
      price = (await store.prices({productFor(pack.id)}))[productFor(pack.id)];
    }
    return UnlockChoices(watch: watch, packPrice: price, rewardsLeft: left);
  }

  Future<bool> watchToUnlock(String stickerId) async {
    if (!gates().rewarded || wallet.rewardsLeft(_clock()) <= 0) return false;
    final earned = await rewardedAds.show(rewardedPlacement);
    if (earned) await wallet.grantReward(stickerId, _clock());
    return earned;
  }

  Future<StorePurchaseResult> buyPack(String packId) async {
    if (!gates().purchases) return StorePurchaseResult.failed;
    final r = await store.buy(productFor(packId));
    if (r == StorePurchaseResult.purchased) await wallet.grantPack(packId);
    return r;
  }

  /// One offer only: the All packs bundle while something is still locked.
  Future<UpgradeOffer?> upgradeOffer() async {
    if (!gates().purchases || wallet.ownsAll) return null;
    if (!await store.available()) return null;
    final price = (await store.prices({bundleProduct}))[bundleProduct];
    return price == null
        ? null
        : UpgradeOffer(productId: bundleProduct, price: price);
  }

  Future<StorePurchaseResult> buyBundle() async {
    if (!gates().purchases) return StorePurchaseResult.failed;
    final r = await store.buy(bundleProduct);
    if (r == StorePurchaseResult.purchased) await wallet.grantAll();
    return r;
  }

  /// Restore on a new phone: packs the store says are owned (no gifts).
  Future<void> restore() async {
    if (!await store.available()) return;
    final owned = await store.owned();
    if (owned.contains(bundleProduct)) {
      await wallet.grantAll();
      return;
    }
    for (final p in catalog.packs) {
      if (owned.contains(productFor(p.id))) {
        await wallet.grantPack(p.id, withGift: false);
      }
    }
  }
}
