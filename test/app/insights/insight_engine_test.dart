// © 2026 G-SS CO.,LTD
import 'package:flutter_test/flutter_test.dart';
import 'package:pagebloom/features/insights/insight_engine.dart';

import '../today/today_fakes.dart';
import 'insights_fakes.dart';

List<InsightKind> kinds(List<Insight> xs) => xs.map((i) => i.kind).toList();

void main() {
  // testNow is Saturday 2026-12-12 10:00.
  final ctx = InsightContext(now: testNow);

  test('reminder fit needs 5 pages and a 60 min gap', () {
    final pages = [for (var d = 1; d <= 14; d++) fact(d, hour: 22)];
    final out = computeInsights(
      pages,
      InsightContext(now: testNow, reminderMinutes: 20 * 60),
    );
    final i = out.firstWhere((i) => i.kind == InsightKind.reminderTime);
    expect(i.params['minutes'], 22 * 60);
    expect(i.action, InsightAction.moveReminder);
    expect(
      kinds(
        computeInsights(
          pages.take(4).toList(),
          InsightContext(now: testNow, reminderMinutes: 20 * 60),
        ),
      ),
      isNot(contains(InsightKind.reminderTime)),
    );
    // Already close to the habit: nothing to suggest.
    expect(
      kinds(
        computeInsights(
          pages,
          InsightContext(now: testNow, reminderMinutes: 21 * 60 + 30),
        ),
      ),
      isNot(contains(InsightKind.reminderTime)),
    );
  });

  test('weekday mood: positive only', () {
    List<PageFact> weeks(int friday, int other) => [
      for (var d = 1; d <= 35; d++)
        if (DateTime(2026, 12, 12 - d).weekday != DateTime.saturday)
          fact(
            d,
            mood: DateTime(2026, 12, 12 - d).weekday == DateTime.friday
                ? friday
                : other,
          ),
    ];
    final up = computeInsights(weeks(5, 3), ctx);
    final i = up.firstWhere((i) => i.kind == InsightKind.moodWeekday);
    expect(i.params['weekday'], DateTime.friday);
    // A low Friday is never named; only a brighter day can be.
    expect(
      computeInsights(weeks(1, 4), ctx).where(
        (i) =>
            i.kind == InsightKind.moodWeekday &&
            i.params['weekday'] == DateTime.friday,
      ),
      isEmpty,
    );
  });

  test('tag, mode and photo patterns are positive and need 4 pages', () {
    final pages = [
      for (var d = 1; d <= 30; d++)
        fact(
          d,
          mood: d <= 5 ? 5 : 3,
          tags: d <= 5 ? {'gym'} : {'work'},
          mode: d.isEven ? 'work' : 'personal',
          photo: d <= 6,
        ),
    ];
    final out = computeInsights(pages, ctx);
    expect(
      out.firstWhere((i) => i.kind == InsightKind.moodTag).params['tag'],
      'gym',
    );
    expect(kinds(out), contains(InsightKind.moodPhotos));
    // #work pages are mostly Okay: never "pages tagged #work feel worse".
    expect(out.where((i) => i.kind == InsightKind.moodTag).length, 1);
    final few = [
      for (var d = 1; d <= 3; d++) fact(d, mood: 5, tags: {'gym'}),
    ];
    expect(
      kinds(computeInsights(few, ctx)),
      isNot(contains(InsightKind.moodTag)),
    );
  });

  test('month recap on the 1st to 3rd, week recap on Sunday and Monday', () {
    final dec2 = DateTime(2026, 12, 2, 10);
    final nov = [
      for (var d = 2; d <= 20; d++) fact(d, now: dec2, mood: d.isEven ? 5 : 3),
    ];
    final m = computeInsights(
      nov,
      InsightContext(now: dec2),
    ).firstWhere((i) => i.kind == InsightKind.monthRecap);
    expect((m.params['month']! as DateTime).month, 11);
    expect(m.params['count'], nov.length);
    expect(
      kinds(computeInsights(nov, InsightContext(now: DateTime(2026, 12, 5)))),
      isNot(contains(InsightKind.monthRecap)),
    );

    final sunday = DateTime(2026, 12, 13, 10);
    final week = [for (var d = 0; d < 5; d++) fact(d, now: sunday, mood: 4)];
    final w = computeInsights(
      week,
      InsightContext(now: sunday),
    ).firstWhere((i) => i.kind == InsightKind.weekRecap);
    expect(w.params['count'], 5);
    expect(w.params['mood'], 4);
    expect(
      kinds(computeInsights(week, ctx)),
      isNot(contains(InsightKind.weekRecap)),
    );
  });

  test('on this day, milestones and priority order', () {
    final lastYear = PageFact(
      id: 'old',
      createdAt: DateTime(2025, 12, 12, 20),
      localDate: '2025-12-12',
      mode: 'personal',
      mood: 5,
    );
    final pages = [lastYear, for (var d = 0; d < 6; d++) fact(d)];
    final out = computeInsights(pages, ctx);
    expect(out.first.kind, InsightKind.onThisDay);
    expect(out.first.params['entryId'], 'old');
    expect(
      out
          .firstWhere((i) => i.kind == InsightKind.milestonePages)
          .params['count'],
      7,
    );
    expect(kinds(out), contains(InsightKind.milestoneStreak));
  });

  test('weekly rhythm: a quiet weekday is named on that weekday', () {
    // Pages Monday to Friday for 5 weeks; today is Saturday.
    final pages = [
      for (var d = 1; d <= 35; d++)
        if (DateTime(2026, 12, 12 - d).weekday < DateTime.saturday) fact(d),
    ];
    final i = computeInsights(
      pages,
      ctx,
    ).firstWhere((i) => i.kind == InsightKind.weekdayQuiet);
    expect(i.params['weekday'], DateTime.saturday);
    expect(i.action, InsightAction.write);
  });

  test('RULE-14 ignored reminder days', () {
    DateTime at(int daysAgo, [int h = 9]) =>
        DateTime(2026, 12, 12 - daysAgo, h);
    final since = at(10);
    expect(
      ignoredReminderDays(
        createdAt: [at(5), at(4)],
        since: since,
        now: testNow,
      ),
      3,
    );
    expect(
      ignoredReminderDays(
        createdAt: [at(4), at(0)],
        since: since,
        now: testNow,
      ),
      0,
    );
    // Counting starts the day the reminder was turned on.
    expect(
      ignoredReminderDays(createdAt: const [], since: at(2), now: testNow),
      2,
    );
  });
}
