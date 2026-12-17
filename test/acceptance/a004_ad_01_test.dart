// © 2026 G-SS CO.,LTD
// A004-AD-01: native card in History (A004-T-024).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/core/gss/ads/ad_service.dart';
import 'package:pagebloom/core/gss/ads/ad_slot.dart';
import 'package:pagebloom/features/ads/ad_placements.dart';

import '../app/ads/ad_fakes.dart';
import '../app/history/history_fakes.dart';

Future<HistoryHarness> history(
  WidgetTester tester,
  void Function(AdWorld) setup, {
  int pages = 9,
}) async {
  final h = HistoryHarness();
  addTearDown(h.db.close);
  for (var i = 0; i < pages; i++) {
    await h.page(i, 'Page $i');
  }
  final w = AdWorld(h.settings);
  setup(w);
  final placements = AdPlacements(w.ads, w.pacing);
  await h.pumpHistory(tester, adSlot: placements.history);
  // The card sits after row 8: scroll the list until it is built.
  await tester.scrollUntilVisible(
    find.byType(GssAdSlot),
    200,
    scrollable: find.byType(Scrollable).first,
    maxScrolls: 20,
  );
  await tester.pumpAndSettle();
  _worlds[h] = w;
  return h;
}

final _worlds = Expando<AdWorld>();

Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  group('A004-AD-01 Native card in History', () {
    testWidgets('A004-AC-AD01-01', (tester) async {
      // Given: Remove ads bought, holdout cohort, or age under 13
      // When:  History opens
      // Then:  No native ad requested or shown
      for (final setup in <void Function(AdWorld)>[
        (w) => w.adFree = true, // Remove ads or holdout (T-025, T-026)
        (w) => w.request = null, // under 13: the privacy gate allows none
      ]) {
        final h = await history(tester, setup);
        expect(_worlds[h]!.loader.requests, isEmpty);
        expect(find.byKey(FakeAd.key), findsNothing);
        expect(find.byKey(GssAdSlot.labelKey), findsNothing);
        await unmount(tester);
      }
    });

    testWidgets('A004-AC-AD01-02', (tester) async {
      // Given: Offline or no fill
      // When:  History opens
      // Then:  No empty card; list renders as if no ad
      final h = await history(tester, (w) => w.loader.fill = false);
      expect(_worlds[h]!.loader.requests, hasLength(1));
      final slot = find.byType(GssAdSlot);
      expect(slot, findsOneWidget);
      expect(tester.getSize(slot).height, 0);
      expect(find.byKey(GssAdSlot.labelKey), findsNothing);
      await unmount(tester);
    });

    testWidgets('A004-AC-AD01-03', (tester) async {
      // Given: Native ad shown
      // When:  User looks at the card
      // Then:  Card carries an 'Ad' label and AdChoices icon and looks
      //        different from entry cards (RULE-06)
      final h = await history(tester, (_) {});
      final req = _worlds[h]!.loader.requests.single;
      expect(req.format, GssAdFormat.native);
      expect(req.unitId, 'test/A004_native_history');
      expect(find.byKey(FakeAd.key), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(GssAdSlot),
          matching: find.byKey(GssAdSlot.labelKey),
        ),
        findsOneWidget,
      );
      expect(find.text('Ad'), findsOneWidget);
      // Outlined and unfilled, unlike an entry card. The AdChoices icon is
      // drawn by the SDK's native template inside the ad itself.
      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(GssAdSlot),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final deco = box.decoration as BoxDecoration;
      expect(deco.border, isNotNull);
      expect(deco.color, isNull);
      await unmount(tester);
    });
  });
}
