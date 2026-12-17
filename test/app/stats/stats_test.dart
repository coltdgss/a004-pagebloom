// © 2026 G-SS CO.,LTD
// A004-T-017: SCR-12 Stats (FN-09) states, best streak rules, screenshots.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/stats/stats.dart';
import 'package:pagebloom/features/stats/stats_screen.dart';

import '../shell/shell_test.dart' show loadBrandFont;
import 'stats_fakes.dart';

void main() {
  setUpAll(loadBrandFont);

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  group('bestStreak (SK-010)', () {
    test('consecutive days', () {
      expect(bestStreak([]), 0);
      expect(bestStreak(['2026-12-01']), 1);
      expect(bestStreak(['2026-12-01', '2026-12-02', '2026-12-03']), 3);
    });
    test('one miss per 7 days is forgiven, two in a row end the run', () {
      expect(bestStreak(['2026-12-01', '2026-12-03', '2026-12-04']), 3);
      expect(bestStreak(['2026-12-01', '2026-12-04', '2026-12-05']), 2);
      // Second miss 2 days after the first: the run restarts after the first.
      expect(
        bestStreak(['2026-12-01', '2026-12-03', '2026-12-05', '2026-12-06']),
        3,
      );
      // Misses 7 days apart are both forgiven.
      expect(
        bestStreak([
          for (var d = 1; d <= 17; d++)
            if (d != 3 && d != 10) '2026-12-${d.toString().padLeft(2, '0')}',
        ]),
        15,
      );
    });
  });

  test('weeks shown: at least 4, else the range in weeks', () {
    expect(weeksFor(7), 4);
    expect(weeksFor(30), 5);
  });

  testWidgets('under 3 pages: hint only, no charts', (tester) async {
    phone(tester);
    final h = StatsHarness();
    addTearDown(h.db.close);
    await h.addPage(daysAgo: 1);
    await h.addPage();
    await h.pumpStats(tester);
    expect(find.byKey(StatsScreen.hintKey), findsOneWidget);
    expect(find.text('Write 3 pages to see your trends.'), findsOneWidget);
    expect(find.byKey(StatsScreen.moodsKey), findsNothing);
    await expectLater(
      find.byType(StatsScreen),
      matchesGoldenFile('../../../docs/screens/T-017/scr12_not_enough.png'),
    );
    await h.finish(tester);
  });

  testWidgets('7 and 30 days: counts per mood, weeks, best streak', (
    tester,
  ) async {
    phone(tester);
    final h = StatsHarness();
    addTearDown(h.db.close);
    for (final (ago, mood) in [
      (0, 4),
      (1, 4),
      (2, 5),
      (3, 3),
      (5, 2),
      (12, 1),
      (20, 5),
      (40, 3),
    ]) {
      await h.addPage(daysAgo: ago, mood: mood);
    }
    await h.addPage(daysAgo: 1, mood: 2, mode: 'work', hour: 18);
    await h.pumpStats(tester);

    String value(int level) =>
        tester.getSemantics(find.byKey(StatsScreen.moodBarKey(level))).value;
    expect([for (var l = 1; l <= 5; l++) value(l)], ['0', '2', '1', '2', '1']);
    expect(
      find.text('Best streak: 5 days'),
      findsOneWidget,
    ); // 4-day miss forgiven
    await expectLater(
      find.byType(StatsScreen),
      matchesGoldenFile('../../../docs/screens/T-017/scr12_7days.png'),
    );

    await tester.tap(find.text('30 days'));
    await tester.pumpAndSettle();
    expect([for (var l = 1; l <= 5; l++) value(l)], ['1', '2', '1', '2', '2']);
    await expectLater(
      find.byType(StatsScreen),
      matchesGoldenFile('../../../docs/screens/T-017/scr12_30days.png'),
    );
    await h.finish(tester);
  });
}
