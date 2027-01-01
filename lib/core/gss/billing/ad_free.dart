// © 2026 G-SS CO.,LTD
// SVC-09 for every GSS app: the one-time "Remove ads" product. Owning it
// switches every ad off at once (listeners rebuild; no restart).
import 'package:flutter/foundation.dart';

import '../ports.dart';

class AdFreeEntitlement extends ChangeNotifier {
  AdFreeEntitlement({
    required this.productId,
    required this.store,
    required this.entitlements,
    required this.purchasesVisible,
  });

  final String productId;
  final StorePort store;
  final EntitlementStore entitlements;

  /// Purchase entry points may be shown (never under 13, RULE-11).
  final bool Function() purchasesVisible;

  bool _owned = false;
  bool get owned => _owned;

  /// Remove ads may be offered now: 13+ and not owned yet.
  bool get offered => purchasesVisible() && !_owned;

  Future<void> load() async {
    final was = _owned;
    _owned = await entitlements.owns(productId);
    if (was != _owned) notifyListeners();
  }

  /// The store's own price text, or null when the store is unreachable.
  Future<String?> price() async {
    if (!offered || !await store.available()) return null;
    return (await store.prices({productId}))[productId];
  }

  Future<StorePurchaseResult> buy() async {
    if (!offered) return StorePurchaseResult.failed;
    final r = await store.buy(productId);
    if (r == StorePurchaseResult.purchased) await _grant();
    return r;
  }

  /// Restore from the store account (reinstall, new phone). True when the
  /// product is owned afterwards.
  Future<bool> restore() async {
    if (!purchasesVisible()) return false;
    if (_owned) return true;
    if ((await store.owned()).contains(productId)) await _grant();
    return _owned;
  }

  Future<void> _grant() async {
    await entitlements.grant(productId);
    _owned = true;
    notifyListeners();
  }
}
