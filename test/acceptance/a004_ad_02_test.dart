// © 2026 G-SS CO.,LTD
// A004-AD-02: banner at the end of Stats (A004-T-024).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/core/gss/ads/ad_service.dart';
import 'package:pagebloom/core/gss/ads/ad_slot.dart';
import 'package:pagebloom/core/gss/analytics.dart';
import 'package:pagebloom/core/gss/privacy_service.dart';
import 'package:pagebloom/features/ads/ad_placements.dart';
import 'package:pagebloom/features/stats/stats_screen.dart';

import '../app/ads/ad_fakes.dart';
import '../app/gss/fakes.dart';
import '../app/stats/stats_fakes.dart';

Future<(StatsHarness, AdWorld)> stats(
  WidgetTester tester, {
  int pages = 5,
  void Function(AdWorld)? setup,
}) async {
  final h = StatsHarness();
  addTearDown(h.db.close);
  for (var i = 0; i < pages; i++) {
    await h.addPage(daysAgo: i);
  }
  final w = AdWorld(h.settings);
  setup?.call(w);
  await h.pumpStats(tester, adSlot: AdPlacements(w.ads, w.pacing).stats);
  if (pages >= 3) {
    await tester.scrollUntilVisible(
      find.byType(GssAdSlot),
      200,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 20,
    );
    await tester.pumpAndSettle();
  }
  return (h, w);
}

Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  group('A004-AD-02 Banner at the end of Stats', () {
    testWidgets('A004-AC-AD02-01', (tester) async {
      // Given: Fewer than 3 entries
      // When:  Stats opens
      // Then:  No banner (the screen shows only the 'write 3 pages' hint)
      final (_, w) = await stats(tester, pages: 2);
      expect(find.byKey(StatsScreen.hintKey), findsOneWidget);
      expect(find.byType(GssAdSlot), findsNothing);
      expect(w.loader.requests, isEmpty);
      await unmount(tester);
    });

    testWidgets('A004-AC-AD02-02', (tester) async {
      // Given: Offline or no fill
      // When:  Stats opens
      // Then:  Banner slot collapses to 0 dp
      final (_, w) = await stats(tester, setup: (w) => w.loader.fill = false);
      expect(w.loader.requests.single.format, GssAdFormat.banner);
      final slot = find.byType(GssAdSlot);
      expect(tester.getSize(slot).height, 0);
      await unmount(tester);
    });

    testWidgets('A004-AC-AD02-03', (tester) async {
      // Given: Age 13-17 or no consent for personalised ads
      // When:  Banner requested
      // Then:  Request is non-personalised
      Future<PrivacyService> gate(int birthYear, consent) async {
        final p = PrivacyService(
          store: FakeStore(),
          ageSignal: FakeAgeSignal(),
          consent: FakeConsent(consent),
          ads: FakeAds([]),
          analytics: GssAnalytics(FakeAnalytics()),
          clock: () => DateTime(2026, 12, 12),
        );
        await p.start();
        await p.setBirthYear(birthYear);
        return p;
      }

      for (final (year, consent) in [
        (2011, consentOk), // 15
        (1995, consentNoPersonal), // adult without consent to personalise
      ]) {
        final p = (await tester.runAsync(() => gate(year, consent)))!;
        final (_, w) = await stats(
          tester,
          setup: (w) => w.request = p.adSettings,
        );
        final req = w.loader.requests.single;
        expect(req.unitId, 'test/A004_banner_stats');
        expect(req.settings.nonPersonalised, isTrue, reason: '$year');
        await unmount(tester);
      }
    });
  });
}
