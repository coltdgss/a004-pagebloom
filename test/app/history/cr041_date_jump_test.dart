// © 2026 G-SS CO.,LTD
// A004-CR-041: pick a year, month or day to find old pages (History, Calendar).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/calendar/calendar_screen.dart';
import 'package:pagebloom/features/history/date_jump.dart';
import 'package:pagebloom/features/history/history_screen.dart';

import '../calendar/calendar_fakes.dart';
import '../shell/shell_test.dart' show loadBrandFont;
import 'history_fakes.dart';

void main() {
  setUpAll(loadBrandFont);

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  // testNow = 2026-12-12: pages today, on 2026-11-02 and on 2025-11-07.
  Future<HistoryHarness> seeded() async {
    final h = HistoryHarness();
    await h.page(0, 'Today page');
    await h.page(40, 'November page');
    await h.page(400, 'Old page from last year');
    return h;
  }

  testWidgets('History: year → month → day shows only that day; chip clears', (
    tester,
  ) async {
    phone(tester);
    final h = await seeded();
    addTearDown(h.db.close);
    await h.pumpHistory(tester);
    expect(find.textContaining('Today page'), findsOneWidget);

    await tester.tap(find.byKey(HistoryScreen.jumpKey));
    await tester.pumpAndSettle();
    expect(find.text('Go to a date'), findsOneWidget);
    expect(find.byKey(DateJumpSheet.yearKey(2025)), findsOneWidget);
    await tester.tap(find.byKey(DateJumpSheet.yearKey(2025)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(DateJumpSheet.monthKey(11)));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(DateJumpSheet),
      matchesGoldenFile('../../../docs/screens/CR-041/jump_sheet.png'),
    );
    await tester.tap(find.byKey(DateJumpSheet.dayKey(7)));
    await tester.pumpAndSettle();

    expect(find.byKey(HistoryScreen.rangeKey), findsOneWidget);
    expect(find.textContaining('Old page from last year'), findsOneWidget);
    expect(find.textContaining('Today page'), findsNothing);
    expect(find.textContaining('November page'), findsNothing);

    await tester.tap(find.byTooltip('Clear date'));
    await tester.pumpAndSettle();
    expect(find.byKey(HistoryScreen.rangeKey), findsNothing);
    expect(find.textContaining('Today page'), findsOneWidget);
    await h.finish(tester);
  });

  testWidgets('History: Show all of a year; months count days with pages', (
    tester,
  ) async {
    phone(tester);
    final h = await seeded();
    addTearDown(h.db.close);
    await h.pumpHistory(tester);
    await tester.tap(find.byKey(HistoryScreen.jumpKey));
    await tester.pumpAndSettle();
    // 2026 is picked first: November and December have one day each.
    expect(
      find.descendant(
        of: find.byKey(DateJumpSheet.monthKey(11)),
        matching: find.text('1 day'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(DateJumpSheet.showKey));
    await tester.pumpAndSettle();
    expect(find.text('2026'), findsOneWidget);
    expect(find.textContaining('November page'), findsOneWidget);
    expect(find.textContaining('Old page from last year'), findsNothing);
    await h.finish(tester);
  });

  testWidgets('Calendar: tap the month title to jump to another year', (
    tester,
  ) async {
    phone(tester);
    final h = CalendarHarness();
    addTearDown(h.db.close);
    await h.addPage(daysAgo: 400, body: 'Old');
    await h.pumpCalendar(tester);
    expect(find.text('December 2026'), findsOneWidget);
    await tester.tap(find.byKey(CalendarScreen.titleKey));
    await tester.pumpAndSettle();
    expect(find.byKey(DateJumpSheet.dayKey(1)), findsNothing);
    await tester.tap(find.byKey(DateJumpSheet.yearKey(2025)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(DateJumpSheet.monthKey(11)));
    await tester.pumpAndSettle();
    expect(find.text('November 2025'), findsOneWidget);

    await tester.tap(find.byKey(CalendarScreen.titleKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(DateJumpSheet.todayKey));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);
    await h.finish(tester);
  });
}
