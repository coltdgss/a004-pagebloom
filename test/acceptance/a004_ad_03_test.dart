// © 2026 G-SS CO.,LTD
// A004-AD-03: interstitial after a finished share (A004-T-024).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/core/gss/ads/ad_service.dart';
import 'package:pagebloom/features/ads/ad_placements.dart';
import 'package:pagebloom/features/page/page_view_screen.dart';

import '../app/ads/ad_fakes.dart';
import '../app/page/page_fakes.dart';
import '../app/shell/shell_test.dart' show loadBrandFont;
import '../app/stickers/sticker_shop_test.dart' show phone;

/// Page view whose onShared runs the real AD-03 placement.
class SharePageHarness extends PageHarness {
  SharePageHarness() {
    world = AdWorld(settings, clock: () => now);
    placements = AdPlacements(world.ads, world.pacing);
  }
  late final AdWorld world;
  late final AdPlacements placements;
  DateTime now = DateTime(2026, 12, 12, 9);
  final shownAfter = <bool>[];

  @override
  PageViewScreen screen(String id) {
    final base = super.screen(id);
    return PageViewScreen(
      entryId: base.entryId,
      reader: base.reader,
      writer: base.writer,
      settings: base.settings,
      analytics: base.analytics,
      exporter: base.exporter,
      share: base.share,
      clock: base.clock,
      onEdit: base.onEdit,
      onShared: (mood) async {
        shared.add(mood);
        shownAfter.add(await placements.afterShare(mood));
      },
      branches: base.branches,
      media: base.media,
    );
  }
}

Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(loadBrandFont);

  group('A004-AD-03 Interstitial after a finished share', () {
    testWidgets('A004-AC-AD03-01', (tester) async {
      // Given: The page being shared has mood 1-2, or age under 13, or Remove
      //        ads, or holdout
      // When:  User picks a share target
      // Then:  No interstitial
      phone(tester);
      for (final (mood, setup) in <(int, void Function(AdWorld))>[
        (1, (_) {}),
        (2, (_) {}),
        (4, (w) => w.request = null), // under 13
        (4, (w) => w.adFree = true), // Remove ads or holdout
      ]) {
        final h = SharePageHarness();
        addTearDown(h.db.close);
        setup(h.world);
        final id = await h.addRich(voiceMs: 0, mood: mood);
        await h.pumpPage(tester, id);
        await h.shareNow(tester);
        await tester.pumpAndSettle();
        expect(h.shared, [mood]);
        expect(h.shownAfter, [false]);
        expect(h.world.loader.interstitials, 0, reason: 'mood $mood');
        await unmount(tester);
      }
    });

    testWidgets('A004-AC-AD03-02', (tester) async {
      // Given: Share sheet dismissed without a target, export failed, or
      //        offline
      // When:  Back on page view
      // Then:  No interstitial
      phone(tester);
      final h = SharePageHarness();
      addTearDown(h.db.close);
      final id = await h.addRich(voiceMs: 0);
      await h.pumpPage(tester, id);
      h.share.pick = false; // dismissed without a target
      await h.shareNow(tester);
      expect(h.shared, isEmpty);
      expect(h.world.loader.requests, isEmpty);
      // Offline: the request finds no ad, nothing shows, nothing is counted.
      h.share.pick = true;
      h.world.loader.fill = false;
      await h.shareNow(tester);
      await tester.pumpAndSettle();
      expect(h.shownAfter, [false]);
      expect(h.world.loader.interstitials, 0);
      expect(await h.settings.read(InterstitialPacing.todayKey), isNull);
      expect(find.byType(PageViewScreen), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('A004-AC-AD03-03', (tester) async {
      // Given: An interstitial showed 3 minutes ago, or 3 already today
      // When:  User shares again
      // Then:  No interstitial
      phone(tester);
      final h = SharePageHarness();
      addTearDown(h.db.close);
      final id = await h.addRich(voiceMs: 0);
      await h.pumpPage(tester, id);
      await h.shareNow(tester);
      await tester.pumpAndSettle();
      expect(h.shownAfter, [true]);
      h.now = h.now.add(const Duration(minutes: 3));
      await h.shareNow(tester);
      await tester.pumpAndSettle();
      expect(h.shownAfter, [true, false]);
      // Two more, each after the 5-minute gap, then the daily cap.
      for (var i = 0; i < 3; i++) {
        h.now = h.now.add(const Duration(minutes: 6));
        await h.shareNow(tester);
        await tester.pumpAndSettle();
      }
      expect(h.shownAfter, [true, false, true, true, false]);
      expect(h.world.loader.interstitials, 3);
      await unmount(tester);
    });
  });
}
