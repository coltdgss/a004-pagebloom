// © 2026 G-SS CO.,LTD
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/settings/settings_screen.dart';
import 'package:pagebloom/features/spaces/night_sky.dart';
import 'package:pagebloom/features/styles/desk_paper.dart';
import 'package:pagebloom/features/styles/diary_style.dart';
import 'package:pagebloom/features/spaces/space_scene.dart';
import 'package:pagebloom/features/templates/themes.dart';
import 'package:pagebloom/theme/app_theme.dart';
import 'package:pagebloom/theme/appearance.dart';
import 'package:pagebloom/theme/calm_night.dart';

import '../shell/shell_test.dart' show loadBrandFont;
import 'settings_fakes.dart';

Future<void> _loadCalmFonts() async {
  for (final (family, files) in [
    ('CalmHead', ['Lora-Medium.ttf', 'Lora-SemiBold.ttf']),
    ('CalmText', ['Quicksand-Medium.ttf', 'Quicksand-Bold.ttf']),
  ]) {
    final loader = FontLoader(family);
    for (final f in files) {
      final bytes = File('assets/fonts/$f').readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }
}

void main() {
  setUpAll(() async {
    await loadBrandFont();
    await _loadCalmFonts();
  });

  test('A004-CR-053: Calm Night veils light paper and keeps ink readable', () {
    final day = DeskLook.of(DiaryStyle.notebook, WritingDesk.paper)!;
    final night = DeskLook.of(
      DiaryStyle.notebook,
      WritingDesk.paper,
      night: true,
    )!;
    expect(day.veiled, isFalse);
    expect(night.veiled, isTrue);
    // Rain and lamp are dark already: no veil, their own ink.
    final lamp = DeskLook.of(
      DiaryStyle.notebook,
      WritingDesk.lamp,
      night: true,
    )!;
    expect(lamp.veiled, isFalse);
    expect(lamp.ink, DeskLook.of(DiaryStyle.notebook, WritingDesk.lamp)!.ink);
    // Ink on the veiled notebook paper keeps ≥ 4.5:1 (RULE-01 contrast).
    final paper = Color.alphaBlend(DeskLook.veil, const Color(0xFFFFFBF0));
    double lum(Color c) => c.computeLuminance();
    final ratio = (lum(night.ink) + .05) / (lum(paper) + .05);
    expect(ratio, greaterThan(4.5));
    expect(lum(paper), lessThan(.06)); // no glare: a dark page
  });

  test('A004-CR-052: the Calm Night theme follows the ho-thien-ngu tokens', () {
    final t = AppTheme.calm();
    expect(t.brightness, Brightness.dark);
    expect(t.colorScheme.primary, NightTokens.accent);
    expect(t.colorScheme.onSurface, NightTokens.ink);
    expect(t.textTheme.titleLarge?.fontFamily, 'CalmHead');
    expect(t.textTheme.bodyMedium?.fontFamily, 'CalmText');
    final card = t.cardTheme.shape! as RoundedRectangleBorder;
    expect(card.borderRadius, BorderRadius.circular(24));
    expect(card.side, BorderSide.none);
    expect(t.scaffoldBackgroundColor, Colors.transparent);
    // Text on the sky keeps AA contrast (family board: 16.6:1).
    final contrast =
        (NightTokens.ink.computeLuminance() + .05) /
        (NightTokens.bg.computeLuminance() + .05);
    expect(contrast, greaterThan(7));
  });

  testWidgets('A004-CR-052 ITEM-SCR13-23: the Calm Night switch turns the '
      'whole app to the night look and back to the Space, and is saved', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SpaceScene.clock = () => DateTime(2026, 12, 12, 10);
    addTearDown(SpaceScene.reset);
    final h = SettingsHarness();
    addTearDown(h.db.close);
    final a = await tester.runAsync(() => Appearance.load(h.settings));
    final look = AppLookSetting();
    await h.pumpSettings(tester, appearance: a, look: look);
    await tester.pumpAndSettle();

    final row = find.byKey(SettingsScreen.lookRowKey);
    expect(row, findsOneWidget);
    expect(find.text('Calm Night look'), findsOneWidget);
    BuildContext ctx() => tester.element(find.byType(SettingsScreen));
    expect(Theme.of(ctx()).colorScheme.primary, isNot(NightTokens.accent));

    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(look.value, AppLook.calmNight);
    expect(Theme.of(ctx()).colorScheme.primary, NightTokens.accent);
    expect(find.byType(NightSkyLayer), findsWidgets);
    expect(
      await tester.runAsync(() => h.settings.read(AppLookSetting.key)),
      'calmNight',
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../../docs/screens/CR-052/scr13_calm_night.png'),
    );

    // A fresh start reads the saved look.
    final again = AppLookSetting();
    await tester.runAsync(() => again.load(h.settings));
    expect(again.value, AppLook.calmNight);

    // Off: the Space comes back as it was; the Space itself never changed.
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(look.value, AppLook.pagebloom);
    expect(a!.value, PagebloomTheme.classic);
    expect(Theme.of(ctx()).colorScheme.primary, isNot(NightTokens.accent));
    expect(find.byType(NightSkyLayer), findsNothing);
    expect(
      await tester.runAsync(() => h.settings.read(AppLookSetting.key)),
      'pagebloom',
    );
    // Unmount so the screen's database streams end before the close.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('A004-CR-052: the writing page gets the quiet sky (no moon, '
      'no hills)', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: [
            Expanded(child: NightSkyLayer(child: SizedBox.expand())),
            Expanded(
              child: NightSkyLayer(quiet: true, child: SizedBox.expand()),
            ),
          ],
        ),
      ),
    );
    await expectLater(
      find.byType(Row),
      matchesGoldenFile('../../../docs/screens/CR-052/night_sky.png'),
    );
  });
}
