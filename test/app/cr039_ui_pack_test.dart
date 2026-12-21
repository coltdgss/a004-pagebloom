// © 2026 G-SS CO.,LTD
// A004-CR-039: the Owner's UI pack P-KQ6X in Pagebloom. Mood jar and month
// receipt on Stats, the Bullet week spread on History, weather stickers.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/features/stats/stats_screen.dart';
import 'package:pagebloom/features/styles/diary_style.dart';
import 'package:pagebloom/features/styles/paper_stickers.dart';
import 'package:pagebloom/features/styles/scrapbook_bits.dart';

import 'cr035_styles_test.dart' show loadHandFont;
import 'cr035_wave2_test.dart' show loadTypeFont;
import 'history/history_fakes.dart';
import 'shell/shell_test.dart' show loadBrandFont;
import 'today/today_fakes.dart';

void main() {
  setUpAll(() async {
    await loadBrandFont();
    await loadHandFont();
    await loadTypeFont();
  });

  void phone(WidgetTester tester, {double h = 844}) {
    tester.view.physicalSize = Size(390, h);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  // Dec 3–12, 2026: ten pages, one a day.
  Future<void> seed(TodayHarness h) async {
    const moods = [2, 4, 5, 3, 4, 1, 5, 4, 3, 5];
    for (var i = 0; i < moods.length; i++) {
      await h.addPage(
        daysAgo: i,
        mood: moods[i],
        body: 'Day $i notes and a few more words',
      );
    }
  }

  testWidgets('Stats in a paper style: the mood jar holds a marble per page '
      'and shakes on tap; the month receipt sums up the month', (tester) async {
    phone(tester, h: 2200);
    final h = TodayHarness();
    addTearDown(h.db.close);
    await tester.runAsync(() => seed(h));
    await tester.pumpWidget(
      PagebloomApp(
        home: StatsScreen(
          entries: h.reader,
          settings: h.settings,
          analytics: h.analytics,
          mode: 'personal',
          clock: () => testNow,
          style: DiaryStyleSetting(DiaryStyle.bullet),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('10 marbles this month'), findsOneWidget);
    // Great (5) and Good (4) both 3 times; the higher mood wins a tie.
    expect(find.text('Most often: Great'), findsOneWidget);
    expect(find.text('PAGEBLOOM · December 2026'), findsOneWidget);
    // 8 words a page, 10 pages, 10 days in a row.
    expect(find.text('80'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Month receipt for December 2026: 10 pages, 80 words'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(MoodJar.jarKey).first);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../docs/screens/CR-039/stats_jar_receipt.png'),
    );
    await h.finish(tester);
  });

  testWidgets('History in Bullet opens on the week spread; a line opens its '
      'page; arrows go a week back and forward', (tester) async {
    phone(tester, h: 1200);
    final h = HistoryHarness();
    addTearDown(h.db.close);
    await tester.runAsync(() => seed(h));
    await h.pumpHistory(tester, style: DiaryStyleSetting(DiaryStyle.bullet));
    expect(find.byKey(WeekSpread.spreadKey), findsOneWidget);
    // Dec 12, 2026 is a Saturday: the week starts Monday Dec 7.
    expect(find.text('Week of Dec 7'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(WeekSpread.spreadKey),
        matching: find.text('Sat, Dec 12'),
      ),
      findsOneWidget,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../docs/screens/CR-039/history_week.png'),
    );
    final row = find.descendant(
      of: find.byKey(WeekSpread.spreadKey),
      matching: find.text('Day 0 notes and a few more words'),
    );
    await tester.tap(row);
    expect(h.opened, hasLength(1));
    await tester.tap(find.byKey(WeekSpread.backKey));
    await tester.pumpAndSettle();
    expect(find.text('Week of Nov 30'), findsOneWidget);
    await tester.tap(find.byKey(WeekSpread.nextKey));
    await tester.pumpAndSettle();
    expect(find.text('Week of Dec 7'), findsOneWidget);
    await h.finish(tester);
  });

  testWidgets('History in Notebook has no week spread', (tester) async {
    phone(tester);
    final h = HistoryHarness();
    addTearDown(h.db.close);
    await tester.runAsync(() => seed(h));
    await h.pumpHistory(tester, style: DiaryStyleSetting(DiaryStyle.notebook));
    expect(find.byKey(WeekSpread.spreadKey), findsNothing);
    await h.finish(tester);
  });

  testWidgets('weather stickers and the date stamp', (tester) async {
    tester.view.physicalSize = const Size(400, 220);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      PagebloomApp(
        home: Scaffold(
          backgroundColor: const Color(0xFFFFFDF7),
          body: Column(
            children: [
              Row(
                children: [
                  for (final p in PaperSticker.values)
                    if (p.isWeather) PaperStickerView(p, size: 76),
                ],
              ),
              const SizedBox(height: 16),
              DateStamp(date: DateTime(2026, 12, 21)),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(PaperSticker.fromStickerId('paper.rainy'), PaperSticker.rainy);
    expect(find.bySemanticsLabel('Date stamp: Dec 21, 2026'), findsOneWidget);
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('../../docs/screens/CR-039/weather_stamp.png'),
    );
  });
}
