// © 2026 G-SS CO.,LTD
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/insights/insight_engine.dart';
import 'package:pagebloom/features/insights/insight_view.dart';
import 'package:pagebloom/features/insights/insights_service.dart';
import 'package:pagebloom/features/reminder/reminder_service.dart';
import 'package:pagebloom/features/insights/streak.dart';

import '../shell/shell_test.dart' show loadBrandFont;
import '../today/today_fakes.dart';
import 'insights_fakes.dart';

void main() {
  setUpAll(loadBrandFont);

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> eveningWriter(InsightsHarness h) async {
    for (var d = 1; d <= 6; d++) {
      await h.addPage(daysAgo: d, hour: 22);
    }
    await h.reminder.enable(const TimeOfDay(hour: 20, minute: 0));
  }

  testWidgets('Today card: reminder fit, action and golden', (tester) async {
    phone(tester);
    final h = InsightsHarness();
    addTearDown(h.db.close);
    await eveningWriter(h);
    await h.pumpToday(tester);
    expect(
      find.byKey(InsightCard.keyFor(InsightKind.reminderTime)),
      findsOneWidget,
    );
    expect(
      find.text('You usually write around 10:00 PM. Move your reminder?'),
      findsOneWidget,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../../docs/screens/T-029/today_card.png'),
    );
    await tester.tap(find.byKey(InsightCard.actionKey));
    await tester.pumpAndSettle();
    expect(h.moved, [22 * 60]);
    expect(await h.reminder.time(), const TimeOfDay(hour: 22, minute: 0));
    expect(find.byType(InsightCard), findsNothing);
    await h.finish(tester);
  });

  testWidgets('Why sheet explains and can turn insights off', (tester) async {
    phone(tester);
    final h = InsightsHarness();
    addTearDown(h.db.close);
    await eveningWriter(h);
    await h.pumpToday(tester);
    await tester.tap(find.byKey(InsightCard.whyKey));
    await tester.pumpAndSettle();
    expect(
      find.text('Based on the times of your last 14 pages.'),
      findsOneWidget,
    );
    expect(
      find.text('Your words are never read. Everything stays on this phone.'),
      findsOneWidget,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../../docs/screens/T-029/why_sheet.png'),
    );
    await tester.tap(find.byKey(const ValueKey('insight.turnOff')));
    await tester.pumpAndSettle();
    expect(find.byType(InsightCard), findsNothing);
    expect(await h.insights.enabled(), isFalse);
    await h.finish(tester);
  });

  testWidgets('closing a card hides that kind for 14 days', (tester) async {
    final h = InsightsHarness();
    addTearDown(h.db.close);
    await eveningWriter(h);
    await h.pumpToday(tester);
    await tester.tap(find.byKey(InsightCard.closeKey));
    await tester.pumpAndSettle();
    expect(find.byType(InsightCard), findsNothing);
    expect(
      await h.settings.read(
        InsightsService.dismissedKey(InsightKind.reminderTime),
      ),
      localDateKey(testNow),
    );
    await h.finish(tester);
    await h.pumpToday(tester);
    expect(
      find.byKey(InsightCard.keyFor(InsightKind.reminderTime)),
      findsNothing,
    );
    await h.finish(tester);
  });

  testWidgets('Stats lists every pattern', (tester) async {
    tester.view.physicalSize = const Size(360, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = InsightsHarness();
    addTearDown(h.db.close);
    for (var d = 1; d <= 30; d++) {
      await h.tagged(d, d <= 6 ? ['gym'] : ['walk'], mood: d <= 6 ? 5 : 3);
    }
    await h.pumpStats(tester);
    expect(find.text('Patterns'), findsOneWidget);
    expect(
      find.text('Pages tagged #gym are mostly Good or Great.'),
      findsOneWidget,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../../docs/screens/T-029/stats_patterns.png'),
    );
    await h.finish(tester);
  });

  testWidgets('facts reader never selects the body', (tester) async {
    final h = InsightsHarness();
    addTearDown(h.db.close);
    await h.tagged(1, ['gym', 'sleep']);
    expect(InsightFactsReader.sql.contains('body'), isFalse);
    final facts = await InsightFactsReader(h.db).load();
    expect(facts.single.tags, {'gym', 'sleep'});
    expect(facts.single.hasPhoto, isFalse);
    expect(facts.single.createdAt.hour, 9);
  });

  testWidgets('RULE-14: back-off arms every other day', (tester) async {
    final h = InsightsHarness();
    addTearDown(h.db.close);
    await h.reminder.enable(const TimeOfDay(hour: 20, minute: 0));
    await h.settings.write(
      ReminderService.sinceKey,
      localDateKey(testNow.subtract(const Duration(days: 10))),
    );
    for (final d in [6, 5, 4]) {
      await h.addPage(daysAgo: d, hour: 21);
    }
    expect(await h.reminder.backedOff(), isTrue);
    await h.reminder.rearm();
    expect(h.notifications.scheduled.map((s) => s.id), [0, 2, 4, 6]);
    expect(
      (await h.insights.all()).map((i) => i.kind),
      contains(InsightKind.backoff),
    );
    await h.addPage(daysAgo: 0, hour: 9);
    expect(await h.reminder.backedOff(), isFalse);
  });
}
