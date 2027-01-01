// © 2026 G-SS CO.,LTD
// A004-FN-12: Remove ads, one-time purchase (A004-T-025, SCR-15).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/core/gss/ads/ad_service.dart';
import 'package:pagebloom/core/gss/ads/ad_slot.dart';
import 'package:pagebloom/core/gss/billing/ad_free.dart';
import 'package:pagebloom/core/gss/ports.dart';
import 'package:pagebloom/core/gss/privacy_service.dart';
import 'package:pagebloom/core/gss/screens/purchase_screen.dart';
import 'package:pagebloom/core/gss/screens/unlock_sheet.dart';
import 'package:pagebloom/data/repos/entitlement_repository.dart';
import 'package:pagebloom/features/purchase/remove_ads.dart';
import 'package:pagebloom/features/settings/settings_screen.dart';
import 'package:pagebloom/features/templates/frames.dart';

import '../app/ads/ad_fakes.dart';
import '../app/editor/editor_fakes.dart';
import '../app/purchase/purchase_fakes.dart';
import '../app/settings/settings_fakes.dart';
import '../app/shell/shell_test.dart' show loadBrandFont;
import '../app/stickers/sticker_shop_test.dart' show phone;
import 'a004_fn_13_test.dart' show tapFrame;

const openKey = ValueKey('open.removeAds');

/// An ad on screen plus a button that opens SCR-15, like Settings does.
Future<void> pumpAdAndOffer(
  WidgetTester tester,
  AdService ads,
  AdFreeEntitlement entitlement,
) async {
  await tester.pumpWidget(
    PagebloomApp(
      home: Scaffold(
        body: Builder(
          builder: (c) => Column(
            children: [
              GssAdSlot(
                service: ads,
                unit: 'A004_banner_stats',
                format: GssAdFormat.banner,
                label: 'Ad',
              ),
              TextButton(
                key: openKey,
                onPressed: () => openRemoveAds(c, entitlement),
                child: const Text('Remove ads'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadBrandFont);

  group('A004-FN-12 Remove ads, one-time purchase', () {
    testWidgets('A004-AC-FN12-01', (tester) async {
      // Given: Not purchased
      // When:  Remove ads purchase succeeds
      // Then:  All ads disappear at once, without restarting the app
      phone(tester);
      final billing = FakeBilling();
      final ent = removeAdsWith(billing);
      final loader = FakeAdLoader();
      final ads = AdService(
        settings: () => adultAds,
        loader: loader,
        units: testUnits,
        adFree: () => ent.owned,
        changes: ent,
      );
      await pumpAdAndOffer(tester, ads, ent);
      expect(find.byKey(FakeAd.key), findsOneWidget);
      await tester.tap(find.byKey(openKey));
      await tester.pumpAndSettle();
      expect(find.text(r'Remove ads for $3.99'), findsOneWidget);
      expect(find.text('No ads, ever'), findsOneWidget);
      expect(find.text('Supports Pagebloom'), findsOneWidget);
      await tester.tap(find.byKey(GssPurchaseScreen.buyKey));
      await tester.pumpAndSettle();
      expect(billing.bought, [removeAdsSku]);
      expect(find.byType(GssPurchaseScreen), findsNothing);
      // Same screen, same app run: the ad is gone and nothing new loads.
      expect(find.byKey(FakeAd.key), findsNothing);
      expect(find.byKey(GssAdSlot.labelKey), findsNothing);
      expect(ads.allowed('A004_native_history'), isNull);
      expect(
        ads.rewarded('A004_rewarded_framepack').isReady('x'),
        completion(isFalse),
      );
    });

    testWidgets('A004-AC-FN12-02', (tester) async {
      // Given: Payment fails or is cancelled
      // When:  Return to the app
      // Then:  Nothing changes and a short error is shown
      phone(tester);
      final billing = FakeBilling();
      final ent = removeAdsWith(billing);
      final ads = AdService(
        settings: () => adultAds,
        loader: FakeAdLoader(),
        units: testUnits,
        adFree: () => ent.owned,
        changes: ent,
      );
      await pumpAdAndOffer(tester, ads, ent);
      await tester.tap(find.byKey(openKey));
      await tester.pumpAndSettle();
      for (final r in [
        StorePurchaseResult.cancelled,
        StorePurchaseResult.failed,
      ]) {
        billing.next = r;
        await tester.tap(find.byKey(GssPurchaseScreen.buyKey));
        await tester.pumpAndSettle();
        expect(
          find.text("Purchase didn't go through. You weren't charged."),
          findsOneWidget,
        );
        expect(ent.owned, isFalse);
        expect(find.byType(GssPurchaseScreen), findsOneWidget);
      }
      billing.next = StorePurchaseResult.pending;
      await tester.tap(find.byKey(GssPurchaseScreen.buyKey));
      await tester.pumpAndSettle();
      expect(find.textContaining('Your purchase is pending'), findsOneWidget);
      expect(ent.owned, isFalse);
      await tester.tap(find.byKey(GssPurchaseScreen.closeKey));
      await tester.pumpAndSettle();
      expect(find.byKey(FakeAd.key), findsOneWidget);
      // Offline: no price, no buy button, a short notice.
      billing.online = false;
      await tester.tap(find.byKey(openKey));
      await tester.pumpAndSettle();
      expect(find.textContaining("You're offline"), findsOneWidget);
      final buy = tester.widget<FilledButton>(
        find.byKey(GssPurchaseScreen.buyKey),
      );
      expect(buy.onPressed, isNull);
    });

    testWidgets('A004-AC-FN12-03', (tester) async {
      // Given: Purchased, app reinstalled
      // When:  Tap Restore purchase
      // Then:  The Remove ads entitlement is restored from Play
      final h = SettingsHarness();
      addTearDown(h.db.close);
      final billing = FakeBilling()..account.add(removeAdsSku);
      // Fresh install: TBL-08 is empty, the store account owns the product.
      final rows = EntitlementRepository(h.db);
      final entDb = removeAdsWith(billing, rows: rows);
      await tester.runAsync(entDb.load);
      expect(entDb.owned, isFalse);
      await h.pumpSettings(tester, removeAds: entDb);
      await tester.scrollUntilVisible(
        find.byKey(SettingsScreen.restoreKey),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.byKey(SettingsScreen.restoreKey));
      await tester.pumpAndSettle();
      expect(find.text('Remove ads'), findsOneWidget);
      await tester.tap(find.byKey(SettingsScreen.restoreKey));
      // The TBL-08 write needs real time.
      for (var i = 0; i < 40 && !entDb.owned; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(billing.restores, 1);
      expect(entDb.owned, isTrue);
      expect(await tester.runAsync(() => rows.owns(removeAdsSku)), isTrue);
      expect(find.text('Purchases restored.'), findsOneWidget);
      expect(find.text('Ads removed'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('A004-AC-FN12-04', (tester) async {
      // Given: Age group is under 13
      // When:  User opens Settings or a locked frame pack
      // Then:  No Remove ads row, no purchase button and SCR-15 cannot be
      //        opened (RULE-11)
      final h = SettingsHarness();
      addTearDown(h.db.close);
      h.store.data[PrivacyService.ageBandKey] = 'u13';
      final billing = FakeBilling();
      final ent = removeAdsWith(
        billing,
        visible: () => h.privacy.decision.purchasesVisible,
      );
      await h.pumpSettings(tester, removeAds: ent);
      expect(h.privacy.decision.purchasesVisible, isFalse);
      expect(find.byKey(SettingsScreen.removeAdsKey), findsNothing);
      expect(find.byKey(SettingsScreen.restoreKey), findsNothing);
      // SCR-15 refuses to open.
      final ctx = tester.element(find.byType(SettingsScreen));
      expect(await openRemoveAds(ctx, ent), isFalse);
      await tester.pumpAndSettle();
      expect(find.byType(GssPurchaseScreen), findsNothing);
      expect(billing.bought, isEmpty);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));

      // Locked frame pack: under 13 every pack is open, no offer sheet.
      phone(tester);
      final eh = EditorHarness();
      addTearDown(eh.db.close);
      final w = AdWorld(eh.settings)
        ..request = null
        ..u13 = true;
      await w.packs.load();
      await eh.pumpEditor(tester, eh.editor(framePacks: w.packs));
      await tester.tap(find.text('Frames'));
      await tester.pumpAndSettle();
      await tapFrame(tester, FrameFamily.neonGrid);
      expect(find.byType(GssUnlockSheet), findsNothing);
      expect(find.text('Remove ads instead'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  });
}
