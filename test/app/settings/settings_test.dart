// © 2026 G-SS CO.,LTD
// A004-T-020: SCR-13 Settings and SCR-18 Legal states, screenshots.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/core/gss/screens/legal_screen.dart';
import 'package:pagebloom/data/repos/entry_repository.dart';
import 'package:pagebloom/features/lock/lock_screen.dart';
import 'package:pagebloom/features/lock/pin_setup_screen.dart';
import 'package:pagebloom/features/settings/settings_screen.dart';
import 'package:pagebloom/core/gss/screens/jelly_switch.dart';

import '../shell/shell_test.dart' show loadBrandFont;
import 'settings_fakes.dart';

void main() {
  setUpAll(loadBrandFont);

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('groups, rows and version; later rows stay hidden', (
    tester,
  ) async {
    phone(tester);
    final h = SettingsHarness();
    addTearDown(h.db.close);
    await h.service.skipWelcome();
    await h.pumpSettings(tester);

    for (final t in [
      'Privacy',
      'App lock',
      'Privacy options',
      'Accessibility',
      'Mood symbols',
      'Data',
      'Trash',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    // Rows whose tasks have not landed yet are hidden, never dead buttons.
    for (final t in [
      'Daily reminder',
      'Backup and restore',
      'Remove ads',
      'Restore purchases',
    ]) {
      expect(find.text(t), findsNothing, reason: t);
    }
    await expectLater(
      find.byType(SettingsScreen),
      matchesGoldenFile('../../../docs/screens/T-020/scr13_default.png'),
    );
    await tester.scrollUntilVisible(find.text('Version 1.0.0 (100)'), 100);
    expect(find.text('Legal and about'), findsOneWidget);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(SettingsScreen),
      matchesGoldenFile('../../../docs/screens/T-020/scr13_about.png'),
    );
    await h.finish(tester);
  });

  testWidgets('profile card opens SCR-14 with the current profile', (
    tester,
  ) async {
    final h = SettingsHarness();
    addTearDown(h.db.close);
    final p = await h.service.skipWelcome();
    await h.service.save(p.copyWith(displayName: 'Mia', mainMode: 'work'));
    await h.pumpSettings(tester);
    expect(find.text('Mia'), findsOneWidget);
    expect(find.text('Work'), findsOneWidget);
    await tester.tap(find.byKey(SettingsScreen.profileKey));
    await tester.pumpAndSettle();
    expect(h.profilesOpened.single.displayName, 'Mia');
    await h.finish(tester);
  });

  testWidgets('Privacy options offline shows MSG-E-15', (tester) async {
    final h = SettingsHarness();
    addTearDown(h.db.close);
    h.consent.offline = true;
    await h.pumpSettings(tester);
    await tester.tap(find.byKey(SettingsScreen.privacyOptionsKey));
    await tester.pumpAndSettle();
    expect(
      find.text("You're offline. Try again when you're connected."),
      findsOneWidget,
    );
    await h.finish(tester);
  });

  testWidgets('App lock on: choose and confirm a PIN, FLAG_SECURE on', (
    tester,
  ) async {
    phone(tester);
    final h = SettingsHarness();
    addTearDown(h.db.close);
    await h.pumpSettings(tester);
    await tester.tap(find.byKey(SettingsScreen.lockKey));
    await tester.pumpAndSettle();
    expect(find.byType(PinSetupScreen), findsOneWidget);
    expect(find.text('Choose a 4-digit PIN'), findsOneWidget);
    await h.typePin(tester, '12');
    await expectLater(
      find.byType(PinSetupScreen),
      matchesGoldenFile('../../../docs/screens/T-020/scr13_pin_setup.png'),
    );
    await h.typePin(tester, '34');
    expect(find.text('Enter the same PIN again'), findsOneWidget);
    await h.typePin(tester, '1234');
    expect(find.byType(PinSetupScreen), findsNothing);
    expect(await h.lock.isEnabled(), isTrue);
    expect(h.secure.on, isTrue);
    expect(
      tester.widget<GssJellySwitch>(find.byType(GssJellySwitch).first).value,
      isTrue,
    );
    await h.finish(tester);
  });

  testWidgets('PIN mismatch starts again; back leaves Lock off', (
    tester,
  ) async {
    phone(tester);
    final h = SettingsHarness();
    addTearDown(h.db.close);
    await h.pumpSettings(tester);
    await tester.tap(find.byKey(SettingsScreen.lockKey));
    await tester.pumpAndSettle();
    await h.typePin(tester, '1234');
    await h.typePin(tester, '5678');
    expect(find.text("PINs don't match. Try again."), findsOneWidget);
    await expectLater(
      find.byType(PinSetupScreen),
      matchesGoldenFile('../../../docs/screens/T-020/scr13_pin_mismatch.png'),
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(await h.lock.isEnabled(), isFalse);
    await h.finish(tester);
  });

  testWidgets('App lock off asks for the current PIN first (10e)', (
    tester,
  ) async {
    final h = SettingsHarness();
    addTearDown(h.db.close);
    h.bio.enrolled = false;
    await h.lock.setPin('2468');
    await h.pumpSettings(tester);
    // Cold start with Lock on: unlock the gate first.
    await h.typePin(tester, '2468');
    await tester.tap(find.byKey(SettingsScreen.lockKey));
    await tester.pumpAndSettle();
    expect(find.byType(LockScreen), findsOneWidget);
    await h.typePin(tester, '0000');
    expect(await h.lock.isEnabled(), isTrue);
    await h.typePin(tester, '2468');
    expect(find.byType(LockScreen), findsNothing);
    expect(await h.lock.isEnabled(), isFalse);
    expect(h.secure.on, isFalse);
    await h.finish(tester);
  });

  testWidgets('Mood symbols switch is stored in TBL-07', (tester) async {
    final h = SettingsHarness();
    addTearDown(h.db.close);
    await h.pumpSettings(tester);
    await tester.tap(find.byKey(SettingsScreen.moodSymbolsRowKey));
    await tester.pumpAndSettle();
    expect(await h.settings.read(SettingsScreen.moodSymbolsKey), 'true');
    await h.finish(tester);
  });

  testWidgets('Trash row shows the count and opens SCR-19', (tester) async {
    final h = SettingsHarness();
    addTearDown(h.db.close);
    final id = await h.addPage();
    await EntryWriter(h.db).moveToTrash(id);
    await h.pumpSettings(tester);
    final row = find.byKey(SettingsScreen.trashKey);
    expect(find.descendant(of: row, matching: find.text('1')), findsOneWidget);
    await tester.tap(row);
    expect(h.trashOpened, 1);
    await h.finish(tester);
  });

  testWidgets('Legal and about: bundled texts, Licences, version', (
    tester,
  ) async {
    phone(tester);
    final h = SettingsHarness();
    addTearDown(h.db.close);
    await h.pumpSettings(
      tester,
      legal: const [
        GssLegalDocument(title: 'Terms of use', asset: 'assets/legal/t.txt'),
      ],
    );
    await tester.scrollUntilVisible(find.byKey(SettingsScreen.legalKey), 100);
    await tester.ensureVisible(find.byKey(SettingsScreen.legalKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(SettingsScreen.legalKey));
    await tester.pumpAndSettle();
    expect(find.byType(GssLegalScreen), findsOneWidget);
    expect(find.text('Terms of use'), findsOneWidget);
    expect(find.text('Licences'), findsOneWidget);
    expect(find.text('Version 1.0.0 (100)'), findsOneWidget);
    // Decode the company mark for the golden (real asset IO).
    await tester.runAsync(() async {
      final ctx = tester.element(find.byType(GssLegalScreen));
      await precacheImage(const AssetImage(GssPublisher.colourAsset), ctx);
    });
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(GssLegalScreen),
      matchesGoldenFile('../../../docs/screens/T-020/scr18_legal.png'),
    );
    await h.finish(tester);
  });
}
