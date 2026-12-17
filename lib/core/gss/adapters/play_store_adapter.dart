// © 2026 G-SS CO.,LTD
// IF-BILLING: Google Play Billing (and StoreKit later) through in_app_purchase
// for one-time products. Prices come from the store, never from the app.
import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';

import '../ports.dart';

class PlayStoreAdapter implements StorePort {
  PlayStoreAdapter({InAppPurchase? iap}) : _iapOverride = iap;

  final InAppPurchase? _iapOverride;
  InAppPurchase get _iap => _iapOverride ?? InAppPurchase.instance;
  final Map<String, ProductDetails> _products = {};
  StreamSubscription<List<PurchaseDetails>>? _sub;
  final _updates = StreamController<PurchaseDetails>.broadcast();

  void _listen() {
    _sub ??= _iap.purchaseStream.listen((list) {
      for (final p in list) {
        // Every finished purchase must be acknowledged, or Play refunds it
        // after three days.
        if (p.pendingCompletePurchase) unawaited(_iap.completePurchase(p));
        _updates.add(p);
      }
    });
  }

  @override
  Future<bool> available() async {
    try {
      return await _iap.isAvailable();
    } on Object {
      return false;
    }
  }

  @override
  Future<Map<String, String>> prices(Set<String> productIds) async {
    if (!await available()) return const {};
    try {
      final r = await _iap.queryProductDetails(productIds);
      for (final d in r.productDetails) {
        _products[d.id] = d;
      }
      return {for (final d in r.productDetails) d.id: d.price};
    } on Object {
      return const {};
    }
  }

  @override
  Future<StorePurchaseResult> buy(String productId) async {
    if (!await available()) return StorePurchaseResult.failed;
    _listen();
    if (!_products.containsKey(productId)) await prices({productId});
    final product = _products[productId];
    if (product == null) return StorePurchaseResult.failed;
    final done = Completer<StorePurchaseResult>();
    final sub = _updates.stream.where((p) => p.productID == productId).listen((
      p,
    ) {
      final r = switch (p.status) {
        PurchaseStatus.purchased ||
        PurchaseStatus.restored => StorePurchaseResult.purchased,
        PurchaseStatus.pending => StorePurchaseResult.pending,
        PurchaseStatus.canceled => StorePurchaseResult.cancelled,
        PurchaseStatus.error => StorePurchaseResult.failed,
      };
      if (!done.isCompleted) done.complete(r);
    });
    try {
      final started = await _iap.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
      );
      if (!started) return StorePurchaseResult.failed;
      return await done.future;
    } on Object {
      return StorePurchaseResult.failed;
    } finally {
      await sub.cancel();
    }
  }

  /// Restored events arrive on the purchase stream; collect them until the
  /// stream has been quiet for [quiet].
  @override
  Future<Set<String>> owned({
    Duration quiet = const Duration(seconds: 3),
  }) async {
    if (!await available()) return const {};
    _listen();
    final owned = <String>{};
    var last = DateTime.now();
    final sub = _updates.stream.listen((p) {
      if (p.status == PurchaseStatus.restored ||
          p.status == PurchaseStatus.purchased) {
        owned.add(p.productID);
      }
      last = DateTime.now();
    });
    try {
      await _iap.restorePurchases();
      while (DateTime.now().difference(last) < quiet) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
    } on Object {
      // Offline or the store refused: report what arrived.
    } finally {
      await sub.cancel();
    }
    return owned;
  }
}
