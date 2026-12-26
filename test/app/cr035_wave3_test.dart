// © 2026 G-SS CO.,LTD
// A004-CR-035 wave 3: History (bookshelf, keepsake drawer) and Stats (paper
// hills, mood blocks, 12-month ring) in the paper diary styles.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/data/repos/entry_repository.dart';
import 'package:pagebloom/features/insights/streak.dart';
import 'package:pagebloom/features/stats/stats_screen.dart';
import 'package:pagebloom/features/styles/diary_style.dart';
import 'package:pagebloom/features/styles/review_views.dart';

import 'cr035_styles_test.dart' show loadHandFont;
import 'history/history_fakes.dart';
import 'shell/shell_test.dart' show loadBrandFont;
import 'today/today_fakes.dart';

void main() {
  setUpAll(() async {
    await loadBrandFont();
    await loadHandFont();
  });

  void phone(WidgetTester tester, {double h = 844}) {
    tester.view.physicalSize = Size(390, h);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> seed(TodayHarness h) async {
    const moods = [2, 4, 5, 3, 4, 1, 5, 4, 3, 5];
    for (var i = 0; i < moods.length; i++) {
      await h.addPage(daysAgo: i, mood: moods[i], body: 'Day $i notes');
    }
    // Last year's book and a voice note for the drawer.
    final old = DateTime(2025, 6, 3, 9);
    await EntryWriter(h.db, clock: () => old).create(
      EntryDraft(
        mode: 'personal',
        mood: 4,
        localDate: localDateKey(old),
        body: 'Summer trip',
      ),
    );
    final day = DateTime(2026, 12, 10, 9);
    await EntryWriter(h.db, clock: () => day).create(
      EntryDraft(
        mode: 'personal',
        mood: 5,
        localDate: localDateKey(day),
        body: 'Concert',
        addMedia: const [
          NewMedia(kind: 'voice', fileName: 'v1.m4a', bytes: 10, durationMs: 4000),
          NewMedia(kind: 'photo', fileName: 'p1.jpg', bytes: 10),
        ],
      ),
    );
  }

  testWidgets('History in Notebook: a book per year and the keepsake drawer',
      (tester) async {
    phone(tester);
    final h = HistoryHarness();
    addTearDown(h.db.close);
    await tester.runAsync(() => seed(h));
    await h.pumpHistory(tester, style: DiaryStyleSetting(DiaryStyle.notebook));
    expect(find.byKey(Bookshelf.bookKey(2025)), findsOneWidget);
    expect(find.byKey(Bookshelf.bookKey(2026)), findsOneWidget);
    expect(find.textContaining('2026: 11 pages'), findsOneWidget);
    await tester.tap(find.byKey(Bookshelf.bookKey(2025)));
    await tester.pumpAndSettle();
    expect(find.textContaining('2025: 1 page on 1 day'), findsOneWidget);
    await tester.tap(find.byKey(KeepsakeDrawer.drawerKey));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Voice note, Dec 10'), findsOneWidget);
    expect(find.bySemanticsLabel('Photo, Dec 10'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../docs/screens/CR-035/history_notebook.png'),
    );
    await tester.tap(find.bySemanticsLabel('Voice note, Dec 10'));
    expect(h.opened, hasLength(1));
    await h.finish(tester);
  });

  testWidgets('History in Classic shows no shelf', (tester) async {
    phone(tester);
    final h = HistoryHarness();
    addTearDown(h.db.close);
    await tester.runAsync(() => seed(h));
    await h.pumpHistory(tester, style: DiaryStyleSetting());
    expect(find.byKey(Bookshelf.shelfKey), findsNothing);
    await h.finish(tester);
  });

  testWidgets('Stats in Notebook: hills, blocks and the month ring',
      (tester) async {
    phone(tester, h: 1500);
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
          style: DiaryStyleSetting(DiaryStyle.notebook),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(PaperHills.hillsKey), findsOneWidget);
    expect(find.byKey(MoodBlocks.blocksKey), findsOneWidget);
    expect(find.byKey(MonthRing.ringKey), findsOneWidget);
    // Today (Sat, Dec 12) is picked: mood 2.
    expect(find.text('Saturday: Low'), findsOneWidget);
    await tester.tap(find.byKey(PaperHills.dayKey(5)));
    await tester.pumpAndSettle();
    expect(find.text('Friday: Good'), findsOneWidget);
    expect(find.text('Tap a day to lift it.'), findsOneWidget);
    expect(find.text('December'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../docs/screens/CR-035/stats_notebook.png'),
    );
    await h.finish(tester);
  });
}
