// © 2026 G-SS CO.,LTD
// A004-T-007: app shell, theme and glyphs (4 tabs P-017, 64 dp tab bar, dark mode, 200%).
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/theme/bubble_nav.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/app/shell/app_shell.dart';
import 'package:pagebloom/theme/brand.dart';

Future<void> loadBrandFont() async {
  final bytes = File('assets/fonts/PlusJakartaSans.ttf').readAsBytesSync();
  await (FontLoader(
    Brand.fontFamily,
  )..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
}

Future<void> pumpShell(
  WidgetTester tester, {
  double scale = 1,
  Brightness brightness = Brightness.light,
}) async {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(const PagebloomApp());
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadBrandFont);

  testWidgets('four tabs with labels from the ARB, Today first', (
    tester,
  ) async {
    await pumpShell(tester);
    // CR-048 rev 4: every tab carries its name for screen readers; the
    // chosen one also shows it beside the icon.
    for (final label in ['Today', 'History', 'Stats', 'Settings']) {
      expect(find.bySemanticsLabel(label), findsOneWidget);
    }
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Stats'), findsNothing);
    final bar = tester.widget<BubbleNav>(find.byType(BubbleNav));
    expect(bar.selected, AppTab.today.index);
  });

  testWidgets('tab bar is 64 dp and every tab target is at least 48 dp', (
    tester,
  ) async {
    await pumpShell(tester);
    expect(tester.getSize(find.byType(BubbleNav)).height, Brand.tabBarHeight);
    for (var i = 0; i < AppTab.values.length; i++) {
      final size = tester.getSize(find.byKey(BubbleNav.tabKey(i)));
      expect(size.height >= 48 && size.width >= 48, isTrue);
    }
  });

  testWidgets('tapping a tab selects it', (tester) async {
    await pumpShell(tester);
    await tester.tap(find.byKey(BubbleNav.tabKey(AppTab.stats.index)));
    await tester.pumpAndSettle();
    expect(
      tester.widget<BubbleNav>(find.byType(BubbleNav)).selected,
      AppTab.stats.index,
    );
    expect(find.text('Stats'), findsOneWidget);
  });

  testWidgets(
    'CR-036: system Back on another tab goes to Today; Back on Today may '
    'leave the app',
    (tester) async {
      await pumpShell(tester);
      await tester.tap(find.byKey(BubbleNav.tabKey(AppTab.history.index)));
      await tester.pumpAndSettle();
      int tab() => tester.widget<BubbleNav>(find.byType(BubbleNav)).selected;
      expect(tab(), AppTab.history.index);
      final scope = tester.widget<PopScope>(
        find
            .descendant(
              of: find.byType(AppShell),
              matching: find.byWidgetPredicate((w) => w is PopScope),
            )
            .first,
      );
      expect(scope.canPop, isFalse);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(tab(), AppTab.today.index);
      final today = tester.widget<PopScope>(
        find
            .descendant(
              of: find.byType(AppShell),
              matching: find.byWidgetPredicate((w) => w is PopScope),
            )
            .first,
      );
      expect(today.canPop, isTrue);
    },
  );

  for (final b in Brightness.values) {
    testWidgets('200% font scale at 360x640, ${b.name}: no overflow', (
      tester,
    ) async {
      await pumpShell(tester, scale: 2, brightness: b);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('dark mode follows the system', (tester) async {
    await pumpShell(tester, brightness: Brightness.dark);
    final ctx = tester.element(find.byType(AppShell));
    expect(Theme.of(ctx).brightness, Brightness.dark);
    expect(Theme.of(ctx).colorScheme.surface, Brand.navy);
  });

  group('screenshots', () {
    for (final (name, b, scale) in [
      ('light', Brightness.light, 1.0),
      ('dark', Brightness.dark, 1.0),
      ('light_200', Brightness.light, 2.0),
    ]) {
      testWidgets('shell $name', (tester) async {
        await pumpShell(tester, brightness: b, scale: scale);
        await expectLater(
          find.byType(AppShell),
          matchesGoldenFile('../../../docs/screens/T-007/shell_$name.png'),
        );
      });
    }
  });
}
