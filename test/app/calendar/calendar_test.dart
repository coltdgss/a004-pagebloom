// © 2026 G-SS CO.,LTD
// A004-T-016: SCR-11 Calendar month (FN-17) states and screenshots.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/calendar/calendar_screen.dart';
import 'package:pagebloom/features/entries/entry_card.dart';
import 'package:pagebloom/theme/brand.dart';

import '../shell/shell_test.dart' show loadBrandFont;
import 'calendar_fakes.dart';

void main() {
  setUpAll(loadBrandFont);

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('month: highest mood colours the day, legend in words', (
    tester,
  ) async {
    phone(tester);
    final h = CalendarHarness();
    addTearDown(h.db.close);
    await h.addPage(daysAgo: 1, mood: 2, hour: 8);
    await h.addPage(daysAgo: 1, mood: 5, hour: 20);
    await h.addPage(daysAgo: 3, mood: 3);
    await h.addPage(daysAgo: 9, mood: 1, mode: 'work');
    await h.pumpCalendar(tester);

    expect(find.text('December 2026'), findsOneWidget);
    expect(cellColour(tester, '2026-12-11'), Brand.mood(5)); // RULE-03
    expect(cellColour(tester, '2026-12-09'), Brand.mood(3));
    expect(cellColour(tester, '2026-12-10'), isNull);
    for (final w in ['Rough', 'Low', 'Okay', 'Good', 'Great']) {
      expect(
        find.descendant(
          of: find.byKey(CalendarScreen.legendKey),
          matching: find.text(w),
        ),
        findsOneWidget,
        reason: w,
      );
    }
    expect(
      tester.getSemantics(find.byKey(CalendarScreen.dayKey('2026-12-11'))),
      matchesSemantics(
        label: 'December 11, Great, 2 pages',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    await expectLater(
      find.byType(CalendarScreen),
      matchesGoldenFile('../../../docs/screens/T-016/scr11_month.png'),
    );
    await h.finish(tester);
  });

  testWidgets('day with pages opens the sheet; future days are disabled', (
    tester,
  ) async {
    phone(tester);
    final h = CalendarHarness();
    addTearDown(h.db.close);
    final a = await h.addPage(daysAgo: 1, mood: 4, body: 'Lunch by the sea');
    await h.pumpCalendar(tester);

    await tester.tap(find.byKey(CalendarScreen.dayKey('2026-12-11')));
    await tester.pumpAndSettle();
    expect(find.text('Friday, December 11'), findsOneWidget);
    expect(find.text('Write for this day'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../../docs/screens/T-016/scr11_day_sheet.png'),
    );
    await tester.tap(find.byKey(EntryCard.cardKey(a)));
    await tester.pumpAndSettle();
    expect(h.opened, [a]);

    await tester.tap(find.byKey(CalendarScreen.dayKey('2026-12-11')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(CalendarScreen.writeKey));
    await tester.pumpAndSettle();
    expect(h.writeFor, [DateTime(2026, 12, 11)]);

    await tester.tap(find.byKey(CalendarScreen.dayKey('2026-12-20')));
    await tester.pumpAndSettle();
    expect(h.writeFor, hasLength(1)); // future: nothing happens
    await h.finish(tester);
  });

  testWidgets('arrows move months, never past the current one; empty month', (
    tester,
  ) async {
    phone(tester);
    final h = CalendarHarness();
    addTearDown(h.db.close);
    await h.pumpCalendar(tester);

    final next = tester.widget<IconButton>(find.byKey(CalendarScreen.nextKey));
    expect(next.onPressed, isNull);
    await tester.tap(find.byKey(CalendarScreen.prevKey));
    await tester.pumpAndSettle();
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('Great'), findsOneWidget); // legend still shown
    await expectLater(
      find.byType(CalendarScreen),
      matchesGoldenFile('../../../docs/screens/T-016/scr11_empty.png'),
    );
    await tester.tap(find.byKey(CalendarScreen.nextKey));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);

    // Swipe right → previous month.
    await tester.fling(find.text('December 2026'), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('November 2026'), findsOneWidget);

    await tester.tap(find.text('List'));
    await tester.pumpAndSettle();
    expect(h.listTaps, 1);
    await h.finish(tester);
  });

  testWidgets('mood symbols show levels 1-5 when turned on', (tester) async {
    phone(tester);
    final h = CalendarHarness();
    addTearDown(h.db.close);
    await h.settings.write('mood_symbols', 'true');
    await h.addPage(daysAgo: 2, mood: 2);
    await h.addPage(daysAgo: 4, mood: 5);
    await h.pumpCalendar(tester, mode: 'work');
    expect(
      find.descendant(
        of: find.byKey(CalendarScreen.dayKey('2026-12-10')),
        matching: find.text('2'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(CalendarScreen.dayKey('2026-12-08')),
        matching: find.text('5'),
      ),
      findsOneWidget,
    );
    await expectLater(
      find.byType(CalendarScreen),
      matchesGoldenFile('../../../docs/screens/T-016/scr11_symbols.png'),
    );
    await h.finish(tester);
  });
}
