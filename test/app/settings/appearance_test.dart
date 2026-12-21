// © 2026 G-SS CO.,LTD
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/settings/settings_screen.dart';
import 'package:pagebloom/features/spaces/space_scene.dart';
import 'package:pagebloom/features/templates/themes.dart';
import 'package:pagebloom/theme/appearance.dart';

import 'settings_fakes.dart';

void phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('Appearance > Space: pick Neon City (was Futuristic), it applies at once and '
      'is kept', (tester) async {
    phone(tester);
    // The previews tint by the hour: a fixed clock keeps the golden stable
    // whatever time the suite runs.
    SpaceScene.clock = () => DateTime(2026, 12, 12, 10);
    addTearDown(SpaceScene.reset);
    final h = SettingsHarness();
    addTearDown(h.db.close);
    final a = await tester.runAsync(() => Appearance.load(h.settings));
    expect(a!.value, PagebloomTheme.classic);
    await h.pumpSettings(tester, appearance: a);
    await tester.scrollUntilVisible(
      find.byKey(SettingsScreen.themeRowKey),
      100,
    );
    expect(find.text('Classic'), findsOneWidget);
    await tester.tap(find.byKey(SettingsScreen.themeRowKey));
    await tester.pumpAndSettle();
    for (final t in PagebloomTheme.values) {
      expect(find.byKey(SettingsScreen.themeKey(t.id)), findsOneWidget);
    }
    await expectLater(
      find.byType(BottomSheet),
      matchesGoldenFile('../../../docs/screens/CR-010/scr13_themes.png'),
    );
    await tester.tap(find.byKey(SettingsScreen.themeKey('futuristic')));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(a.value, PagebloomTheme.futuristic);
    expect(find.text('Neon City'), findsOneWidget); // the row's value (CR-032)
    final scheme = Theme.of(
      tester.element(find.byKey(SettingsScreen.themeRowKey)),
    ).colorScheme;
    expect(scheme.surface, PagebloomTheme.futuristic.surface);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../../docs/screens/CR-010/scr13_futuristic.png'),
    );
    await tester.pumpWidget(const SizedBox()); // stop the screen's watches
    await tester.pump(const Duration(seconds: 1));
  });

  test('every theme keeps text at 4.5:1 on its surface', () {
    double ratio(Color a, Color b) {
      final l1 = a.computeLuminance(), l2 = b.computeLuminance();
      final hi = l1 > l2 ? l1 : l2, lo = l1 > l2 ? l2 : l1;
      return (hi + .05) / (lo + .05);
    }

    for (final t in PagebloomTheme.values) {
      expect(ratio(t.ink, t.surface), greaterThanOrEqualTo(4.5), reason: t.id);
      expect(
        ratio(t.inkOnBackground, t.background),
        greaterThanOrEqualTo(4.5),
        reason: t.id,
      );
    }
  });

  test('the theme is kept in TBL-07 and read back at start', () async {
    final h = SettingsHarness();
    addTearDown(h.db.close);
    final a = await Appearance.load(h.settings);
    await a.choose(h.settings, PagebloomTheme.kpop);
    expect(await h.settings.read('theme'), 'kpop');
    expect((await Appearance.load(h.settings)).value, PagebloomTheme.kpop);
  });
}
