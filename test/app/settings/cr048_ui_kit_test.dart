// © 2026 G-SS CO.,LTD
// A004-CR-048 (ITEM-SCR13-21): Interface style, set per part, with a preview.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/app/shell/app_shell.dart';
import 'package:pagebloom/features/settings/settings_screen.dart';
import 'package:pagebloom/features/settings/ui_kit_screen.dart';
import 'package:pagebloom/features/spaces/space_scene.dart';
import 'package:pagebloom/features/templates/themes.dart';
import 'package:pagebloom/theme/app_theme.dart';
import 'package:pagebloom/theme/appearance.dart';
import 'package:pagebloom/theme/ui_kit.dart';

import '../shell/shell_test.dart' show loadBrandFont;
import 'cr046_language_test.dart' show finish, phone;
import 'settings_fakes.dart';

Future<void> loadFont(String family, String file) async {
  final bytes = File('assets/fonts/$file').readAsBytesSync();
  await (FontLoader(
    family,
  )..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
}

void main() {
  setUpAll(() async {
    await loadBrandFont();
    await loadFont('PagebloomSerif', 'Fraunces-SemiBold.ttf');
    await loadFont('PagebloomType', 'CourierPrime-Regular.ttf');
  });

  test('A004-CR-048: every set and part survives save and load; bad values '
      'fall back to Modern part by part', () {
    for (final k in UiKit.presets.values) {
      expect(UiKit.decode(k.encode()), k);
    }
    final custom = UiKit.modern.copyWith(
      button: KitButton.pill,
      font: KitFont.hand,
    );
    expect(custom.preset, KitPreset.custom);
    expect(UiKit.decode(custom.encode()), custom);
    // Choosing the parts of a set by hand shows that set again.
    final v = UiKit.presets[KitPreset.vintage]!;
    expect(
      UiKit.modern.copyWith(button: v.button, frame: v.frame, font: v.font),
      v,
    );
    expect(UiKit.decode(null), UiKit.modern);
    expect(UiKit.decode('garbage'), UiKit.modern);
    final broken = UiKit.decode('p=retro;b=laser;f=paper');
    expect(broken.button, KitButton.rounded);
    expect(broken.frame, KitFrame.paper);
    expect(broken.preset, KitPreset.custom);
  });

  test('A004-CR-048: Modern keeps the theme as it was; other sets change '
      'shapes, frames and headings but never the Space colours', () {
    final before = AppTheme.of(PagebloomTheme.classic, Brightness.light);
    final modern = AppTheme.of(
      PagebloomTheme.classic,
      Brightness.light,
      UiKit.modern,
    );
    expect(modern.cardTheme, before.cardTheme);
    expect(modern.outlinedButtonTheme, before.outlinedButtonTheme);
    expect(modern.extension<KitLook>()!.kit, UiKit.modern);
    for (final k in UiKit.presets.values) {
      for (final b in Brightness.values) {
        final t = AppTheme.of(PagebloomTheme.galaxy, b, k);
        expect(
          t.colorScheme.primary,
          AppTheme.of(PagebloomTheme.galaxy, b).colorScheme.primary,
        );
      }
    }
    final retro = AppTheme.of(
      PagebloomTheme.classic,
      Brightness.light,
      UiKit.presets[KitPreset.retro]!,
    );
    expect(retro.cardTheme.shape, isA<RetroBorder>());
    expect(retro.textTheme.titleLarge!.fontFamily, 'PagebloomType');
    expect(retro.visualDensity, VisualDensity.compact);
    final vintage = AppTheme.of(
      PagebloomTheme.classic,
      Brightness.dark,
      UiKit.presets[KitPreset.vintage]!,
    );
    expect(vintage.textTheme.headlineSmall!.fontFamily, 'PagebloomSerif');
    // Body text stays the reading font.
    expect(vintage.textTheme.bodyMedium!.fontFamily, isNot('PagebloomSerif'));
  });

  Future<(SettingsHarness, UiKitSetting)> open(WidgetTester tester) async {
    phone(tester);
    SpaceScene.clock = () => DateTime(2026, 12, 12, 10);
    addTearDown(SpaceScene.reset);
    final h = SettingsHarness();
    addTearDown(h.db.close);
    final a = (await tester.runAsync(() => Appearance.load(h.settings)))!;
    final kit = UiKitSetting();
    await tester.runAsync(() => kit.load(h.settings));
    await h.pumpSettings(tester, appearance: a, uiKit: kit);
    await tester.scrollUntilVisible(
      find.byKey(SettingsScreen.uiKitRowKey),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.descendant(
        of: find.byKey(SettingsScreen.uiKitRowKey),
        matching: find.text('Modern'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(SettingsScreen.uiKitRowKey));
    await tester.pumpAndSettle();
    return (h, kit);
  }

  ShapeBorder? previewCard(WidgetTester tester) => Theme.of(
    tester.element(
      find
          .descendant(
            of: find.byKey(UiKitScreen.previewKey),
            matching: find.byType(Card),
          )
          .first,
    ),
  ).cardTheme.shape;

  testWidgets('ITEM-SCR13-21: picking a set redraws the preview at once; '
      'Apply saves it and the whole app follows', (tester) async {
    final (h, kit) = await open(tester);
    expect(find.byKey(UiKitScreen.previewKey), findsOneWidget);
    for (final p in UiKit.presets.keys) {
      expect(find.byKey(UiKitScreen.presetKey(p)), findsOneWidget);
    }
    expect(
      tester.widget<FilledButton>(find.byKey(UiKitScreen.applyKey)).onPressed,
      isNull,
    );
    await tester.ensureVisible(
      find.byKey(UiKitScreen.presetKey(KitPreset.retro)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(UiKitScreen.presetKey(KitPreset.retro)));
    await tester.pumpAndSettle();
    expect(previewCard(tester), isA<RetroBorder>());
    // Nothing is saved before Apply.
    expect(kit.value, UiKit.modern);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../../docs/screens/CR-048/scr13_ui_kit_retro.png'),
    );
    await tester.tap(find.byKey(UiKitScreen.applyKey));
    await tester.pumpAndSettle();
    expect(kit.value, UiKit.presets[KitPreset.retro]);
    final stored = await tester.runAsync(
      () => h.settings.read(UiKitSetting.key),
    );
    expect(UiKit.decode(stored), UiKit.presets[KitPreset.retro]);
    // Back on Settings, which now uses the retro theme.
    expect(find.text('Saved'), findsNothing);
    expect(find.text('Retro'), findsOneWidget);
    final ctx = tester.element(find.byKey(SettingsScreen.uiKitRowKey));
    expect(KitLook.of(ctx), UiKit.presets[KitPreset.retro]);
    await finish(tester);
  });

  final list = find
      .descendant(
        of: find.byKey(UiKitScreen.listKey),
        matching: find.byType(Scrollable),
      )
      .first;

  testWidgets('ITEM-SCR13-21: changing one part makes a Custom style; Back '
      'leaves the saved style; Reset returns to Modern', (tester) async {
    final (_, kit) = await open(tester);
    await tester.ensureVisible(
      find.byKey(UiKitScreen.presetKey(KitPreset.vintage)),
    );
    await tester.tap(find.byKey(UiKitScreen.presetKey(KitPreset.vintage)));
    await tester.pumpAndSettle();
    final pill = find.byKey(UiKitScreen.partKey(KitButton.pill));
    await tester.scrollUntilVisible(pill, 80, scrollable: list);
    await tester.tap(pill);
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(pill).selected, isTrue);
    // The paper frame of Vintage stays; only the buttons changed.
    expect(
      tester
          .widget<ChoiceChip>(find.byKey(UiKitScreen.partKey(KitFrame.paper)))
          .selected,
      isTrue,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../../docs/screens/CR-048/scr13_ui_kit_custom.png'),
    );
    await tester.tap(find.byKey(UiKitScreen.resetKey));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ChoiceChip>(
            find.byKey(UiKitScreen.partKey(KitButton.rounded)),
          )
          .selected,
      isTrue,
    );
    await tester.scrollUntilVisible(
      find.byKey(UiKitScreen.presetKey(KitPreset.modern)),
      -80,
      scrollable: list,
    );
    await tester.ensureVisible(
      find.byKey(UiKitScreen.presetKey(KitPreset.neon)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(UiKitScreen.presetKey(KitPreset.neon)));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(kit.value, UiKit.modern);
    await finish(tester);
  });

  testWidgets('ITEM-SCR13-21: Floating tab bar lifts the tabs into a pill '
      'and keeps 48 dp targets', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final kit = UiKitSetting(UiKit.presets[KitPreset.glass]!);
    await tester.pumpWidget(PagebloomApp(kit: kit));
    await tester.pumpAndSettle();
    expect(find.byType(FloatingNav), findsOneWidget);
    final bar = tester.getRect(find.byType(NavigationBar));
    expect(bar.bottom, lessThan(640));
    expect(bar.left, greaterThan(0));
    for (final d in tester.widgetList(find.byType(NavigationDestination))) {
      final size = tester.getSize(find.byWidget(d));
      expect(size.height >= 48 && size.width >= 48, isTrue);
    }
    await tester.tap(find.text('Stats'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      AppTab.stats.index,
    );
    kit.value = UiKit.modern;
    await tester.pumpAndSettle();
    expect(find.byType(FloatingNav), findsNothing);
  });
}
