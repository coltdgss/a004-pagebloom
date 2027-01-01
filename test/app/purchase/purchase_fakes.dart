// © 2026 G-SS CO.,LTD
// Fakes for Remove ads (T-025): a scripted store and an in-memory TBL-08.
import 'package:pagebloom/core/gss/billing/ad_free.dart';
import 'package:pagebloom/core/gss/ports.dart';
import 'package:pagebloom/features/purchase/remove_ads.dart';

class FakeBilling implements StorePort {
  bool online = true;
  StorePurchaseResult next = StorePurchaseResult.purchased;

  /// What the store account owns (for Restore).
  final Set<String> account = {};
  final bought = <String>[];
  int restores = 0;

  @override
  Future<bool> available() async => online;
  @override
  Future<Map<String, String>> prices(Set<String> ids) async =>
      online ? {for (final id in ids) id: r'$3.99'} : const {};
  @override
  Future<StorePurchaseResult> buy(String id) async {
    bought.add(id);
    if (next == StorePurchaseResult.purchased) account.add(id);
    return next;
  }

  @override
  Future<Set<String>> owned() async {
    restores++;
    return online ? {...account} : const {};
  }
}

class MemoryEntitlements implements EntitlementStore {
  final Set<String> rows = {};
  @override
  Future<bool> owns(String sku) async => rows.contains(sku);
  @override
  Future<void> grant(String sku) async => rows.add(sku);
}

AdFreeEntitlement removeAdsWith(
  FakeBilling billing, {
  EntitlementStore? rows,
  bool Function()? visible,
}) => AdFreeEntitlement(
  productId: removeAdsSku,
  store: billing,
  entitlements: rows ?? MemoryEntitlements(),
  purchasesVisible: visible ?? () => true,
);
