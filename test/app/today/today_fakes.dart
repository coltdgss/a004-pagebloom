// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/core/gss/adapters/noop_ports.dart';
import 'package:pagebloom/core/gss/analytics.dart';
import 'package:pagebloom/data/repos/entry_repository.dart';
import 'package:pagebloom/data/repos/profile_repository.dart';
import 'package:pagebloom/data/repos/settings_repository.dart';
import 'package:pagebloom/features/insights/streak.dart';
import 'package:pagebloom/features/today/today_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import '../profile/profile_fakes.dart';

/// Today = 2026-12-12 10:00 local in these tests.
final testNow = DateTime(2026, 12, 12, 10);

class TodayHarness extends ProfileHarness {
  late final reader = EntryReader(db);
  late final settings = SettingsRepository(db);
  final analytics = GssAnalytics(NoopAnalyticsPort());
  final newPages = <String>[];
  final opened = <String>[];

  /// Adds one page on [daysAgo] (0 = today) at [hour].
  Future<String> addPage({
    int daysAgo = 0,
    int hour = 9,
    int mood = 4,
    String mode = 'personal',
    String body = '',
  }) {
    final day = DateTime(
      testNow.year,
      testNow.month,
      testNow.day - daysAgo,
      hour,
    );
    return EntryWriter(db, clock: () => day).create(
      EntryDraft(
        mode: mode,
        mood: mood,
        localDate: localDateKey(day),
        body: body,
      ),
    );
  }

  /// Unmounts the screen so Drift stream queries close before the DB does
  /// (their cancel timer only runs while the fake clock moves).
  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> pump(WidgetTester tester, {Profile? profile}) async {
    final p = profile ?? await service.skipWelcome();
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
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}
