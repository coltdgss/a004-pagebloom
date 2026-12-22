// © 2026 G-SS CO.,LTD
import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/settings/settings_screen.dart';
import 'package:pagebloom/features/spaces/space_scene.dart';
import 'package:pagebloom/theme/appearance.dart';

import '../shell/shell_test.dart' show loadBrandFont;
import 'settings_fakes.dart';

void main() {
  setUpAll(loadBrandFont);

  testWidgets('A004-CR-049 ITEM-SCR13-22: Settings zones start closed, a tap '
      'opens one, opening another closes it, a tap elsewhere closes it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SpaceScene.clock = () => DateTime(2026, 12, 12, 10);
    addTearDown(SpaceScene.reset);
    final h = SettingsHarness();
    addTearDown(h.db.close);
    final a = await tester.runAsync(() => Appearance.load(h.settings));
    await h.pumpSettings(tester, appearance: a, zonesOpen: false);
    await tester.pumpAndSettle();

    final look = find.byKey(SettingsScreen.zoneKey('appearance'));
    final privacy = find.byKey(SettingsScreen.zoneKey('privacy'));
    expect(look, findsOneWidget);
    expect(privacy, findsOneWidget);
    // Closed: no rows from any zone.
    expect(find.byKey(SettingsScreen.themeRowKey), findsNothing);
    expect(find.byKey(SettingsScreen.lockKey), findsNothing);
    expect(
      tester.getSemantics(look).flagsCollection.isExpanded,
      Tristate.isFalse,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../../docs/screens/CR-049/scr13_zones_closed.png'),
    );

    await tester.tap(look);
    await tester.pumpAndSettle();
    expect(find.byKey(SettingsScreen.themeRowKey), findsOneWidget);
    expect(
      tester.getSemantics(look).flagsCollection.isExpanded,
      Tristate.isTrue,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../../docs/screens/CR-049/scr13_zones_appearance.png',
      ),
    );

    // A tap on another zone opens it and closes the first.
    await tester.tap(privacy);
    await tester.pumpAndSettle();
    expect(find.byKey(SettingsScreen.themeRowKey), findsNothing);
    expect(find.byKey(SettingsScreen.lockKey), findsOneWidget);

    // A tap on its own header closes it again.
    await tester.tap(privacy);
    await tester.pumpAndSettle();
    expect(find.byKey(SettingsScreen.lockKey), findsNothing);

    // A tap outside the open zone (the version line) closes it.
    await tester.tap(look);
    await tester.pumpAndSettle();
    expect(find.byKey(SettingsScreen.themeRowKey), findsOneWidget);
    final version = find.textContaining('1.0.0');
    await tester.scrollUntilVisible(version, 200);
    await tester.tap(version);
    await tester.pumpAndSettle();
    expect(find.byKey(SettingsScreen.themeRowKey), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
