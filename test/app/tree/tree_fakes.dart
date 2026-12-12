// © 2026 G-SS CO.,LTD
import 'package:flutter_test/flutter_test.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/data/repos/branch_repository.dart';
import 'package:pagebloom/features/history/history_screen.dart';

import '../history/history_fakes.dart';
import '../today/today_fakes.dart';

/// History with the Tree view (FN-27).
class TreeHarness extends HistoryHarness {
  late BranchRepository branches = BranchRepository(db);

  /// Pumps History with the Tree segment and switches to it.
  Future<void> pumpTree(WidgetTester tester, {bool pick = true}) async {
    await tester.pumpWidget(
      PagebloomApp(
        home: HistoryScreen(
          entries: reader,
          settings: settings,
          analytics: analytics,
          clock: () => testNow,
          onOpenEntry: opened.add,
          onNewPage: () => firstPageTaps++,
          branches: branches,
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (pick) {
      await tester.tap(find.text('Tree'));
      await tester.pumpAndSettle();
    }
  }

  /// A fresh repository and screen on the same database: what the user sees
  /// after the app restarts.
  Future<void> restart(WidgetTester tester) async {
    await finish(tester);
    branches = BranchRepository(db);
    await pumpTree(tester, pick: false);
  }
}
