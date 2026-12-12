// © 2026 G-SS CO.,LTD
// A004-FN-23: On-device insights and smart suggestions (CR-013, A004-T-029).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/features/insights/insight_engine.dart';
import 'package:pagebloom/features/insights/insight_view.dart';
import 'package:pagebloom/features/insights/insights_service.dart';
import 'package:pagebloom/features/reminder/reminder_service.dart';
import 'package:pagebloom/features/insights/streak.dart';

import '../app/insights/insights_fakes.dart';
import '../app/today/today_fakes.dart';

void main() {
  group('A004-FN-23 On-device insights and smart suggestions', () {
    testWidgets('A004-AC-FN23-01', (tester) async {
      // Given: The last 14 pages were saved around 22:00 and the reminder is set for 20:00
      // When:  Today opens
      // Then:  The insight card offers to move the reminder to 22:00; accepting changes
      //        the reminder; with fewer than 5 pages no such card shows
      final few = InsightsHarness();
      addTearDown(few.db.close);
      for (var d = 1; d <= 4; d++) {
        await few.addPage(daysAgo: d, hour: 22);
      }
      await few.reminder.enable(const TimeOfDay(hour: 20, minute: 0));
      await few.pumpToday(tester);
      expect(
        find.byKey(InsightCard.keyFor(InsightKind.reminderTime)),
        findsNothing,
      );
      await few.finish(tester);

      final h = InsightsHarness();
      addTearDown(h.db.close);
      for (var d = 1; d <= 14; d++) {
        await h.addPage(daysAgo: d, hour: 22);
      }
      await h.reminder.enable(const TimeOfDay(hour: 20, minute: 0));
      await h.pumpToday(tester);
      expect(
        find.byKey(InsightCard.keyFor(InsightKind.reminderTime)),
        findsOneWidget,
      );
      await tester.tap(find.byKey(InsightCard.actionKey));
      await tester.pumpAndSettle();
      expect(await h.reminder.time(), const TimeOfDay(hour: 22, minute: 0));
      await h.finish(tester);
    });

    test('A004-AC-FN23-02', () {
      // Given: 4 weeks of pages where Fridays average at least 0.5 mood above the
      //        overall average with 3 or more Friday pages
      // When:  Insights are computed
      // Then:  "Fridays feel brighter" is a candidate; negative patterns are never shown
      List<PageFact> weeks(int friday, int other) => [
        for (var d = 1; d <= 35; d++)
          fact(
            d,
            mood: DateTime(2026, 12, 12 - d).weekday == DateTime.friday
                ? friday
                : other,
            tags: DateTime(2026, 12, 12 - d).weekday == DateTime.friday
                ? {'friday'}
                : const {},
            mode: DateTime(2026, 12, 12 - d).weekday == DateTime.friday
                ? 'work'
                : 'personal',
          ),
      ];
      final ctx = InsightContext(now: testNow);
      final up = computeInsights(weeks(5, 3), ctx);
      expect(
        up.any(
          (i) =>
              i.kind == InsightKind.moodWeekday &&
              i.params['weekday'] == DateTime.friday,
        ),
        isTrue,
      );
      final down = computeInsights(weeks(1, 4), ctx);
      // Nothing names Friday, #friday or Work as the gloomy one.
      expect(
        down.where(
          (i) =>
              (i.kind == InsightKind.moodWeekday &&
                  i.params['weekday'] == DateTime.friday) ||
              (i.kind == InsightKind.moodTag && i.params['tag'] == 'friday') ||
              (i.kind == InsightKind.moodMode &&
                  i.params['brighter'] == 'work'),
        ),
        isEmpty,
      );
    });

    testWidgets('A004-AC-FN23-03', (tester) async {
      // Given: It is the 1st to 3rd day of a month and the previous month has pages
      // When:  Stats opens
      // Then:  The insights list shows the month recap; week recap shows on Sunday and Monday
      final dec2 = DateTime(2026, 12, 2, 10);
      final nov = [for (var d = 2; d <= 12; d++) fact(d, now: dec2)];
      expect(
        computeInsights(nov, InsightContext(now: dec2)).map((i) => i.kind),
        contains(InsightKind.monthRecap),
      );
      final monday = DateTime(2026, 12, 14, 10);
      final week = [for (var d = 1; d <= 4; d++) fact(d, now: monday)];
      expect(
        computeInsights(week, InsightContext(now: monday)).map((i) => i.kind),
        contains(InsightKind.weekRecap),
      );
      // On screen: the list renders recaps with their text.
      final h = InsightsHarness();
      addTearDown(h.db.close);
      final service = InsightsService(
        facts: () async => nov,
        settings: h.settings,
        reminderMinutes: () async => null,
        backoff: () async => false,
        clock: () => dec2,
      );
      for (var d = 0; d < 3; d++) {
        await h.addPage(daysAgo: d);
      }
      await tester.pumpWidget(
        PagebloomApp(
          home: Scaffold(
            body: InsightsList(service: service, actions: h.actions),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('November: 11 pages.'), findsOneWidget);
    });

    testWidgets('A004-AC-FN23-04', (tester) async {
      // Given: A page exists on the same date one year ago
      // When:  Today opens
      // Then:  The "On this day" card shows and opens that page; a card the user
      //        closed does not return for 14 days
      final h = InsightsHarness();
      addTearDown(h.db.close);
      final id = await h.addPage(daysAgo: 365);
      await h.pumpToday(tester);
      expect(
        find.byKey(InsightCard.keyFor(InsightKind.onThisDay)),
        findsOneWidget,
      );
      await tester.tap(find.byKey(InsightCard.actionKey));
      await tester.pumpAndSettle();
      expect(h.opened, [id]);
      // Acting closed it: the cooldown hides it now.
      await h.finish(tester);
      await h.pumpToday(tester);
      expect(
        find.byKey(InsightCard.keyFor(InsightKind.onThisDay)),
        findsNothing,
      );
      await h.finish(tester);
    });

    testWidgets('A004-AC-FN23-05', (tester) async {
      // Given: Insight inputs and settings
      // When:  The service runs, the Why sheet opens, or Personal insights is turned off
      // Then:  Body text is never read; the Why sheet names the data used; with the
      //        switch off no card shows and nothing is computed
      expect(InsightFactsReader.sql.contains('body'), isFalse);
      final h = InsightsHarness();
      addTearDown(h.db.close);
      var reads = 0;
      final service = InsightsService(
        facts: () async {
          reads++;
          return InsightFactsReader(h.db).load();
        },
        settings: h.settings,
        reminderMinutes: () async => null,
        backoff: () async => false,
        clock: () => testNow,
      );
      await h.addPage(daysAgo: 365, body: 'my secret');
      expect((await service.all()).single.kind, InsightKind.onThisDay);
      expect(reads, 1);
      await service.setEnabled(false);
      expect(await service.all(), isEmpty);
      expect(await service.todayCard(), isNull);
      expect(reads, 1);
    });

    testWidgets('A004-AC-FN23-06', (tester) async {
      // Given: Daily reminder on and no page saved for 3 days in a row
      // When:  The next reminder is armed
      // Then:  Reminders go to every other day and Today offers a new time; saving
      //        any page restores daily reminders (RULE-14)
      final h = InsightsHarness();
      addTearDown(h.db.close);
      await h.reminder.enable(const TimeOfDay(hour: 20, minute: 0));
      await h.settings.write(
        ReminderService.sinceKey,
        localDateKey(testNow.subtract(const Duration(days: 7))),
      );
      await h.addPage(daysAgo: 4, hour: 21);
      await h.reminder.rearm();
      expect(h.notifications.scheduled.map((s) => s.id), [0, 2, 4, 6]);
      await h.pumpToday(tester);
      expect(
        find.byKey(InsightCard.keyFor(InsightKind.backoff)),
        findsOneWidget,
      );
      await tester.tap(find.byKey(InsightCard.actionKey));
      await tester.pumpAndSettle();
      expect(h.picks, 1);
      await h.finish(tester);
      await h.addPage(daysAgo: 0, hour: 9);
      await h.reminder.rearm();
      // Today already has a page, so day 0 is skipped; then every day again.
      expect(h.notifications.scheduled.map((s) => s.id), [1, 2, 3, 4, 5, 6, 7]);
    });
  });
}
