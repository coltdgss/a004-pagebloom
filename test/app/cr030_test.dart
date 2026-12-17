// © 2026 G-SS CO.,LTD
// A004-CR-030 (A004-DEC-27): motion settings, rolling numbers, saved tick,
// Stats empty state, page card shadow (98_UIUX knowledge, rewritten in Flutter).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';
import 'package:pagebloom/features/stats/stats_screen.dart';
import 'package:pagebloom/theme/motion.dart';
import 'package:pagebloom/theme/odometer.dart';

import 'editor/chrome_helpers.dart';
import 'editor/editor_fakes.dart';
import 'shell/shell_test.dart' show loadBrandFont;
import 'stats/stats_fakes.dart';

void main() {
  setUpAll(loadBrandFont);

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Widget host(Widget child, {bool reduced = false}) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: Builder(
        builder: (c) => Scaffold(body: Center(child: child)),
      ),
    ),
  );

  testWidgets('Motion.of is zero when the system removes animations', (
    tester,
  ) async {
    late Duration on, off;
    await tester.pumpWidget(
      host(
        Builder(
          builder: (c) {
            on = Motion.of(c, Motion.count);
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpWidget(
      host(
        Builder(
          builder: (c) {
            off = Motion.of(c, Motion.count);
            return const SizedBox();
          },
        ),
        reduced: true,
      ),
    );
    expect(on, Motion.count);
    expect(off, Duration.zero);
  });

  testWidgets('the odometer rolls to the new number and reads as text', (
    tester,
  ) async {
    await tester.pumpWidget(host(const Odometer(text: '3')));
    await tester.pumpWidget(host(const Odometer(text: '7')));
    await tester.pump(const Duration(milliseconds: 100));
    // Mid roll two digits are drawn.
    expect(find.byType(Text), findsNWidgets(2));
    await tester.pumpAndSettle();
    expect(find.text('7'), findsOneWidget);
    expect(find.bySemanticsLabel('7'), findsOneWidget);
  });

  testWidgets('with animations off the odometer jumps at once', (
    tester,
  ) async {
    await tester.pumpWidget(host(const Odometer(text: '3'), reduced: true));
    await tester.pumpWidget(host(const Odometer(text: '7'), reduced: true));
    await tester.pump();
    expect(find.text('7'), findsOneWidget);
    expect(find.text('3'), findsNothing);
  });

  testWidgets('a save draws the tick, then the editor closes', (
    tester,
  ) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    await tester.tap(find.byKey(EditorScreen.moodKey(3)));
    await tester.enterText(find.byKey(EditorScreen.textKey), 'Hi');
    await tester.pump();
    await tapSave(tester);
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 20));
      if (find.byKey(EditorScreen.savedKey).evaluate().isNotEmpty) break;
    }
    expect(find.byKey(EditorScreen.savedKey), findsOneWidget);
    expect(find.bySemanticsLabel('Saved'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(EditorScreen), findsNothing);
    await h.finish(tester);
  });

  testWidgets('Stats under 3 pages: one line and a Write a page button', (
    tester,
  ) async {
    phone(tester);
    final h = StatsHarness();
    addTearDown(h.db.close);
    var opened = 0;
    await h.pumpStats(tester, onWrite: () => opened++);
    expect(find.text('Write 3 pages to see your trends.'), findsOneWidget);
    await tester.tap(find.byKey(StatsScreen.writeKey));
    expect(opened, 1);
    // Unmount the Drift watch stream before the database closes.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
