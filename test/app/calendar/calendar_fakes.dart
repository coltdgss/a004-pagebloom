// © 2026 G-SS CO.,LTD
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/features/calendar/calendar_screen.dart';

import '../today/today_fakes.dart';

/// SCR-11 on the Today harness (today = 2026-12-12 10:00).
class CalendarHarness extends TodayHarness {
  final writeFor = <DateTime>[];
  int listTaps = 0;

  Future<void> pumpCalendar(
    WidgetTester tester, {
    String mode = 'personal',
  }) async {
    await tester.pumpWidget(
      PagebloomApp(
        home: CalendarScreen(
          entries: reader,
          settings: settings,
          analytics: analytics,
          mode: mode,
          clock: () => testNow,
          onOpenEntry: opened.add,
          onWriteForDay: writeFor.add,
          onList: () => listTaps++,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}

/// The grid colour of a day cell (null = no fill).
Color? cellColour(WidgetTester tester, String date) {
  final box = tester.widget<Container>(
    find
        .descendant(
          of: find.byKey(CalendarScreen.dayKey(date)),
          matching: find.byType(Container),
        )
        .first,
  );
  return (box.decoration as BoxDecoration?)?.color;
}
