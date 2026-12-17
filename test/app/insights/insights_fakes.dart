// © 2026 G-SS CO.,LTD
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/data/repos/entry_repository.dart';
import 'package:pagebloom/features/insights/insight_engine.dart';
import 'package:pagebloom/features/insights/insight_view.dart';
import 'package:pagebloom/features/insights/insights_service.dart';
import 'package:pagebloom/features/insights/streak.dart';
import 'package:pagebloom/features/reminder/reminder_service.dart';
import 'package:pagebloom/features/stats/stats_screen.dart';
import 'package:pagebloom/features/today/today_screen.dart';

import '../reminder/reminder_fakes.dart';
import '../today/today_fakes.dart';

/// A fact on [daysAgo] before [testNow] at [hour].
PageFact fact(
  int daysAgo, {
  int hour = 9,
  int mood = 4,
  String mode = 'personal',
  bool photo = false,
  Set<String> tags = const {},
  DateTime? now,
}) {
  final n = now ?? testNow;
  final d = DateTime(n.year, n.month, n.day - daysAgo, hour);
  return PageFact(
    id: 'p$daysAgo-$hour',
    createdAt: d,
    localDate: localDateKey(d),
    mode: mode,
    mood: mood,
    hasPhoto: photo,
    tags: tags,
  );
}

/// Today and Stats with the real InsightsService on an in-memory DB.
class InsightsHarness extends TodayHarness {
  final notifications = FakeNotifications();
  late final reminder = ReminderService(
    settings: settings,
    entries: reader,
    notifications: notifications,
    clock: () => testNow,
  );
  late final insights = InsightsService(
    facts: InsightFactsReader(db).load,
    settings: settings,
    reminderMinutes: reminder.minutes,
    backoff: reminder.backedOff,
    clock: () => testNow,
  );
  final moved = <int>[];
  int picks = 0;
  int writes = 0;

  late final actions = InsightActions(
    moveReminder: (m) async {
      moved.add(m);
      await reminder.enable(TimeOfDay(hour: m ~/ 60, minute: m % 60));
    },
    openPage: opened.add,
    pickTime: () async => picks++,
    write: () => writes++,
  );

  Future<String> tagged(int daysAgo, List<String> tags, {int mood = 5}) {
    final day = DateTime(testNow.year, testNow.month, testNow.day - daysAgo, 9);
    return EntryWriter(db, clock: () => day).create(
      EntryDraft(
        mode: 'personal',
        mood: mood,
        localDate: localDateKey(day),
        body: 'secret words',
        tags: tags,
      ),
    );
  }

  Future<void> pumpToday(WidgetTester tester) async {
    final p = await service.skipWelcome();
    await tester.pumpWidget(
      PagebloomApp(
        home: TodayScreen(
          profile: p,
          profiles: service,
          entries: reader,
          settings: settings,
          analytics: analytics,
          clock: () => testNow,
          onNewPage: newPages.add,
          onOpenEntry: opened.add,
          onOpenProfile: (_) async => null,
          insight: TodayInsight(service: insights, actions: actions),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpStats(WidgetTester tester) async {
    await tester.pumpWidget(
      PagebloomApp(
        home: StatsScreen(
          entries: reader,
          settings: settings,
          analytics: analytics,
          mode: 'personal',
          clock: () => testNow,
          insights: InsightsList(service: insights, actions: actions),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}
