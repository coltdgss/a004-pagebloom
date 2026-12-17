// © 2026 G-SS CO.,LTD
// A004-T-018: SCR-19 Trash states, days left, screenshots.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/trash/trash_screen.dart';

import '../shell/shell_test.dart' show loadBrandFont;
import '../today/today_fakes.dart' show testNow;
import 'trash_fakes.dart';

void main() {
  setUpAll(loadBrandFont);

  void phone(
    WidgetTester tester, {
    Brightness b = Brightness.light,
    double scale = 1,
  }) {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.platformBrightnessTestValue = b;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
  }

  test('days left: 30 on the day of deletion, never below 1', () {
    final h = TrashHarness();
    addTearDown(h.db.close);
    expect(h.trash.daysLeft(testNow), 30);
    expect(
      h.trash.daysLeft(testNow.subtract(const Duration(days: 29, hours: 1))),
      1,
    );
    expect(h.trash.daysLeft(testNow.subtract(const Duration(days: 40))), 1);
    expect(h.trash.daysLeft(testNow.subtract(const Duration(days: 1))), 29);
  });

  testWidgets('empty state with footer', (tester) async {
    phone(tester);
    final h = TrashHarness();
    addTearDown(h.db.close);
    await h.pumpTrash(tester);
    expect(find.text('Trash is empty'), findsOneWidget);
    expect(
      find.text('Pages are deleted for good after 30 days.'),
      findsOneWidget,
    );
    await expectLater(
      find.byType(TrashScreen),
      matchesGoldenFile('../../../docs/screens/T-018/scr19_empty_light.png'),
    );
    await h.finish(tester);
  });

  testWidgets('list: oldest deletion first, days left (plural)', (
    tester,
  ) async {
    phone(tester, b: Brightness.dark);
    final h = TrashHarness();
    addTearDown(h.db.close);
    final a = await h.pageWithMedia('Deleted long ago');
    final b = await h.pageWithMedia('Deleted today', daysAgo: 2);
    h.now = testNow.subtract(const Duration(days: 29));
    await h.writer.moveToTrash(a);
    h.now = testNow;
    await h.writer.moveToTrash(b);
    await h.pumpTrash(tester);
    expect(find.text('1 day left'), findsOneWidget);
    expect(find.text('30 days left'), findsOneWidget);
    final ya = tester.getTopLeft(find.byKey(TrashScreen.restoreKey(a))).dy;
    final yb = tester.getTopLeft(find.byKey(TrashScreen.restoreKey(b))).dy;
    expect(ya, lessThan(yb));
    await expectLater(
      find.byType(TrashScreen),
      matchesGoldenFile('../../../docs/screens/T-018/scr19_list_dark.png'),
    );
    await h.finish(tester);
  });

  testWidgets('opening Trash purges pages past 30 days', (tester) async {
    phone(tester);
    final h = TrashHarness();
    addTearDown(h.db.close);
    final id = await h.pageWithMedia('expired');
    h.now = testNow.subtract(const Duration(days: 31));
    await h.writer.moveToTrash(id);
    h.now = testNow;
    await h.pumpTrash(tester);
    expect(find.byKey(TrashScreen.emptyKey), findsOneWidget);
    expect(h.media.files, isEmpty);
    await h.finish(tester);
  });

  testWidgets('200% font: no overflow', (tester) async {
    phone(tester, scale: 2);
    final h = TrashHarness();
    addTearDown(h.db.close);
    final id = await h.pageWithMedia('A page with a longer first line');
    await h.writer.moveToTrash(id);
    await h.pumpTrash(tester);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(TrashScreen),
      matchesGoldenFile('../../../docs/screens/T-018/scr19_list_light_200.png'),
    );
    await h.finish(tester);
  });
}
