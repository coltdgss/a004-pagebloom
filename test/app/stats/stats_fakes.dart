// © 2026 G-SS CO.,LTD
import 'package:flutter_test/flutter_test.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/features/stats/stats_screen.dart';

import '../today/today_fakes.dart';

class StatsHarness extends TodayHarness {
  Future<void> pumpStats(
    WidgetTester tester, {
    String mode = 'personal',
  }) async {
    await tester.pumpWidget(
      PagebloomApp(
        home: StatsScreen(
          entries: reader,
          settings: settings,
          analytics: analytics,
          mode: mode,
          clock: () => testNow,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}
