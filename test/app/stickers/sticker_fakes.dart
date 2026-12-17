// © 2026 G-SS CO.,LTD
import 'package:pagebloom/core/gss/ports.dart';
import 'package:pagebloom/core/gss/stickers/sticker_catalog.dart';
import 'package:pagebloom/core/gss/stickers/sticker_shop.dart';
import 'package:pagebloom/core/gss/stickers/sticker_wallet.dart';

import '../gss/fakes.dart';

class FakeStorePort implements StorePort {
  bool up = true;
  StorePurchaseResult next = StorePurchaseResult.purchased;
  final List<String> bought = [];
  Set<String> ownedIds = {};
  @override
  Future<bool> available() async => up;
  @override
  Future<Map<String, String>> prices(Set<String> ids) async => {
    for (final id in ids) id: id.endsWith('all_packs') ? r'$7.99' : r'$1.99',
  };
  @override
  Future<StorePurchaseResult> buy(String productId) async {
    bought.add(productId);
    return next;
  }

  @override
  Future<Set<String>> owned() async => ownedIds;
}

class FakeRewarded implements RewardedAdPort {
  bool ready = true;
  bool earn = true;
  int shown = 0;
  @override
  Future<bool> isReady(String placement) async => ready;
  @override
  Future<bool> show(String placement) async {
    shown++;
    return earn;
  }
}

class ShopHarness {
  ShopHarness({this.gates = const ShopGates(purchases: true, rewarded: true)});
  ShopGates gates;
  DateTime now = DateTime(2026, 12, 12, 10);
  final kv = FakeStore();
  final store = FakeStorePort();
  final ads = FakeRewarded();
  late final wallet = StickerWallet(kv, StickerCatalog.standard());
  late final shop = StickerShop(
    wallet: wallet,
    store: store,
    rewardedAds: ads,
    gates: () => gates,
    productPrefix: 'pagebloom',
    clock: () => now,
  );
}
