// © 2026 G-SS CO.,LTD
// A004-CR-048 (ITEM-SCR13-21): Interface style, set per part, with a preview.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/theme/bubble_nav.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/theme/page_skeleton.dart';
import 'package:pagebloom/theme/notched_nav.dart';
import 'package:pagebloom/core/gss/screens/settings_list.dart';
import 'package:pagebloom/core/gss/screens/jelly_switch.dart';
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
    await loadFont('PagebloomHand', 'Caveat-SemiBold.ttf');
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

  final list = find
      .descendant(
        of: find.byKey(UiKitScreen.listKey),
        matching: find.byType(Scrollable),
      )
      .first;

  testWidgets('ITEM-SCR13-21: a tap saves at once (no Save button), shows '
      'a toast, and the whole app follows; Undo puts it back', (tester) async {
    final (h, kit) = await open(tester);
    expect(find.byKey(UiKitScreen.previewKey), findsOneWidget);
    for (final p in UiKit.presets.keys) {
      expect(find.byKey(UiKitScreen.presetKey(p)), findsOneWidget);
    }
    await tester.ensureVisible(
      find.byKey(UiKitScreen.presetKey(KitPreset.retro)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(UiKitScreen.presetKey(KitPreset.retro)));
    await tester.pumpAndSettle();
    expect(kit.value, UiKit.presets[KitPreset.retro]);
    final stored = await tester.runAsync(
      () => h.settings.read(UiKitSetting.key),
    );
    expect(UiKit.decode(stored), UiKit.presets[KitPreset.retro]);
    expect(find.text('Interface style saved'), findsOneWidget);
    await tester.drag(list, const Offset(0, 2000));
    await tester.pumpAndSettle();
    expect(previewCard(tester), isA<RetroBorder>());
    // The screen itself already wears the new style.
    expect(
      KitLook.of(tester.element(find.byKey(UiKitScreen.previewKey))),
      UiKit.presets[KitPreset.retro],
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../../docs/screens/CR-048/scr13_ui_kit_retro.png'),
    );
    await tester.tap(find.byKey(UiKitScreen.undoKey));
    await tester.pumpAndSettle();
    expect(kit.value, UiKit.modern);
    await finish(tester);
  });

  testWidgets('ITEM-SCR13-21: changing one part makes a Custom style and '
      'keeps the others; Reset returns to Modern', (tester) async {
    final (_, kit) = await open(tester);
    await tester.ensureVisible(
      find.byKey(UiKitScreen.presetKey(KitPreset.vintage)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(UiKitScreen.presetKey(KitPreset.vintage)));
    await tester.pumpAndSettle();
    final pill = find.byKey(UiKitScreen.partKey(KitButton.pill));
    await tester.scrollUntilVisible(pill, 80, scrollable: list);
    await tester.pumpAndSettle();
    await tester.tap(pill);
    await tester.pumpAndSettle();
    expect(kit.value.preset, KitPreset.custom);
    expect(kit.value.button, KitButton.pill);
    // The paper frame and serif headings of Vintage stay.
    expect(kit.value.frame, KitFrame.paper);
    expect(kit.value.font, KitFont.serif);
    await tester.pump(const Duration(seconds: 4)); // toast gone
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../../docs/screens/CR-048/scr13_ui_kit_custom.png'),
    );
    await tester.tap(find.byKey(UiKitScreen.resetKey));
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
    final bar = tester.getRect(find.byType(BubbleNav));
    expect(bar.bottom, lessThan(640));
    expect(bar.left, greaterThan(0));
    for (var i = 0; i < AppTab.values.length; i++) {
      final size = tester.getSize(find.byKey(BubbleNav.tabKey(i)));
      expect(size.height >= 48 && size.width >= 48, isTrue);
    }
    await tester.tap(find.byKey(BubbleNav.tabKey(AppTab.stats.index)));
    await tester.pumpAndSettle();
    expect(
      tester.widget<BubbleNav>(find.byType(BubbleNav)).selected,
      AppTab.stats.index,
    );
    kit.value = UiKit.modern;
    await tester.pumpAndSettle();
    expect(find.byType(FloatingNav), findsNothing);
  });

  testWidgets('ITEM-SCR13-21 rev 3 (nav/thanh-tab-co-khuyet): the Notched '
      'tab bar slides its notch to the tapped tab; Soft uses it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    expect(UiKit.presets[KitPreset.soft]!.nav, KitNav.notched);
    final kit = UiKitSetting(UiKit.presets[KitPreset.soft]!);
    await tester.pumpWidget(PagebloomApp(kit: kit));
    await tester.pumpAndSettle();
    expect(find.byType(NotchedNav), findsOneWidget);
    expect(find.byType(BubbleNav), findsNothing);
    expect(tester.widget<NotchedNav>(find.byType(NotchedNav)).selected, 0);
    await tester.tap(find.text('Stats'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<NotchedNav>(find.byType(NotchedNav)).selected,
      AppTab.stats.index,
    );
    final bar = tester.getRect(find.byType(NotchedNav));
    expect(bar.height, greaterThanOrEqualTo(64));
    await expectLater(
      find.byType(NotchedNav),
      matchesGoldenFile(
        '../../../docs/screens/CR-048/scr05_tabbar_notched.png',
      ),
    );
  });

  testWidgets('rev 3 (buttons/cong-tac-co-gian-nhu-thach): the jelly switch '
      'toggles by tap on it or its row, says its state, and stretches while '
      'held', (tester) async {
    var on = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, set) => GssSwitchRow(
              title: 'Lock',
              value: on,
              onChanged: (v) => set(() => on = v),
            ),
          ),
        ),
      ),
    );
    final sw = find.byType(GssJellySwitch);
    expect(tester.getSize(sw).height, greaterThanOrEqualTo(48));
    final g = await tester.startGesture(tester.getCenter(sw));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 200));
    final knob = find.descendant(
      of: sw,
      matching: find.byType(AnimatedContainer),
    );
    expect(tester.getSize(knob.last).width, greaterThan(24));
    await g.up();
    await tester.pumpAndSettle();
    expect(on, isTrue);
    await tester.tap(find.text('Lock'));
    await tester.pumpAndSettle();
    expect(on, isFalse);
    expect(
      tester.getSemantics(sw),
      isSemantics(
        label: 'Lock',
        hasToggledState: true,
        isToggled: false,
        hasTapAction: true,
      ),
    );
  });

  testWidgets('rev 3 (states/khung-xuong-khi-tai): the loading skeleton has '
      'the page-card layout, its light sweep stops by itself, and nothing '
      'moves with reduced motion', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: PageSkeleton(count: 2))),
    );
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle(); // the sweep runs a few times, then rests
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: const Scaffold(body: PageSkeleton(key: ValueKey(2))),
          ),
        ),
      ),
    );
    expect(tester.hasRunningAnimations, isFalse);
  });
}
