// © 2026 G-SS CO.,LTD
// A004-T-005: SCR-02 Age check states (STD-SCR-02@1) and screenshots.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/core/gss/screens/age_check_screen.dart';

import '../shell/shell_test.dart' show loadBrandFont;

void main() {
  setUpAll(loadBrandFont);

  Future<List<int>> pump(
    WidgetTester tester, {
    Brightness b = Brightness.light,
    double scale = 1,
  }) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.platformBrightnessTestValue = b;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final chosen = <int>[];
    await tester.pumpWidget(
      PagebloomApp(
        home: AgeCheckScreen(
          title: 'What year were you born?',
          continueLabel: 'Continue',
          now: DateTime(2026, 12, 12),
          onYearChosen: chosen.add,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return chosen;
  }

  testWidgets('Continue only after a year; one tap only (no double submit)', (
    tester,
  ) async {
    final chosen = await pump(tester);
    await tester.tap(find.byKey(AgeCheckScreen.continueKey));
    expect(chosen, isEmpty);
    await tester.drag(
      find.byKey(AgeCheckScreen.wheelKey),
      const Offset(0, -48.0), // one row past the empty slot = 20 years back
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AgeCheckScreen.continueKey));
    await tester.pump();
    await tester.tap(find.byKey(AgeCheckScreen.continueKey));
    expect(chosen, [2006]);
  });

  testWidgets('200% font at 360x640: no overflow', (tester) async {
    await pump(tester, scale: 2);
    expect(tester.takeException(), isNull);
  });

  group('screenshots', () {
    testWidgets('age empty (light)', (tester) async {
      await pump(tester);
      await expectLater(
        find.byType(AgeCheckScreen),
        matchesGoldenFile('../../../docs/screens/T-005/scr02_empty_light.png'),
      );
    });
    testWidgets('age picked (dark)', (tester) async {
      await pump(tester, b: Brightness.dark);
      await tester.drag(
        find.byKey(AgeCheckScreen.wheelKey),
        const Offset(0, -48.0), // one row past the empty slot = 20 years back
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(AgeCheckScreen),
        matchesGoldenFile('../../../docs/screens/T-005/scr02_picked_dark.png'),
      );
    });
  });
}
