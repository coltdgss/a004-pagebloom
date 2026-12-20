// © 2026 G-SS CO.,LTD
// A004-CR-032 (A004-DEC-29): Spaces. Moving particles and depth behind the
// screens, only when allowed; the picker, its locks and the streak gift.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/core/gss/billing/ad_free.dart';
import 'package:pagebloom/core/gss/screens/unlock_sheet.dart';
import 'package:pagebloom/features/settings/settings_screen.dart';
import 'package:pagebloom/features/spaces/particles.dart';
import 'package:pagebloom/features/spaces/space_layer.dart';
import 'package:pagebloom/features/spaces/space_picker.dart';
import 'package:pagebloom/features/spaces/space_scene.dart';
import 'package:pagebloom/features/spaces/space_unlocks.dart';
import 'package:pagebloom/features/templates/themes.dart';
import 'package:pagebloom/theme/appearance.dart';
import 'package:pagebloom/theme/bloom.dart';
import 'package:pagebloom/theme/motion.dart';

import 'purchase/purchase_fakes.dart';
import 'settings/settings_fakes.dart';
import 'stickers/sticker_fakes.dart' show FakeRewarded;

class _FakeTilt implements TiltPort {
  final c = StreamController<Offset>.broadcast();
  int listens = 0;
  @override
  Stream<Offset> watch() {
    listens++;
    return c.stream;
  }
}

class _Power implements PowerPort {
  bool on = false;
  @override
  Future<bool> saving() async => on;
}

void main() {
  late DateTime now;
  setUp(() {
    SpaceScene.reset();
    now = DateTime(2026, 12, 20, 13);
    SpaceScene.clock = () => now;
    SpaceScene.power = _Power();
  });
  tearDown(SpaceScene.reset);

  Future<SpaceLayerState> layer(
    WidgetTester tester, {
    PagebloomTheme theme = PagebloomTheme.fairyland,
    bool quiet = false,
    bool reduced = false,
  }) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: SpaceLayer(
            theme: theme,
            quiet: quiet,
            child: const Center(child: Text('Today')),
          ),
        ),
      ),
    );
    return tester.state<SpaceLayerState>(find.byType(SpaceLayer));
  }

  group('SpaceLayer moves only when it may', () {
    testWidgets('still until the effects setting is loaded (tests settle)', (
      tester,
    ) async {
      final s = await layer(tester);
      expect(s.moving, isFalse);
      expect(find.byKey(const ValueKey('space.particles')), findsOneWidget);
      await tester.pumpAndSettle(); // nothing keeps scheduling frames
    });

    testWidgets('Full: it moves, then holds still after 20 s untouched; a '
        'touch wakes it and nudges particles', (tester) async {
      SpaceScene.effects.value = SpaceEffects.full;
      final s = await layer(tester);
      expect(s.moving, isTrue);
      final t0 = s.frame.t;
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(s.frame.t, greaterThan(t0));
      now = now.add(const Duration(seconds: 21));
      await tester.pump(const Duration(milliseconds: 40));
      await tester.pump(const Duration(milliseconds: 40));
      expect(s.moving, isFalse);
      await tester.tap(find.text('Today'));
      await tester.pump();
      expect(s.moving, isTrue);
      expect(s.frame.impulses, isNotEmpty);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('fewer animations asked by the system: still', (tester) async {
      SpaceScene.effects.value = SpaceEffects.full;
      final s = await layer(tester, reduced: true);
      expect(s.moving, isFalse);
    });

    testWidgets('battery saver: still', (tester) async {
      SpaceScene.effects.value = SpaceEffects.full;
      SpaceScene.saving.value = true;
      final s = await layer(tester);
      expect(s.moving, isFalse);
      SpaceScene.saving.value = false;
      await tester.pump();
      expect(s.moving, isTrue);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('Classic has no particles and never ticks', (tester) async {
      SpaceScene.effects.value = SpaceEffects.full;
      final s = await layer(tester, theme: PagebloomTheme.classic);
      expect(s.moving, isFalse);
      expect(find.byKey(const ValueKey('space.particles')), findsNothing);
    });

    testWidgets('writing page: holds still while typing, moves again 3 s '
        'after the last keystroke', (tester) async {
      SpaceScene.effects.value = SpaceEffects.full;
      final s = await layer(tester, quiet: true);
      expect(s.moving, isTrue);
      SpaceScene.poke();
      await tester.pump();
      expect(s.moving, isFalse);
      now = now.add(const Duration(seconds: 3));
      await tester.pump(SpaceLayer.typingHold);
      expect(s.moving, isTrue);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('Tilt to move: listens to the sensor only when on and Full', (
      tester,
    ) async {
      final tilt = _FakeTilt();
      SpaceScene.tiltPort = tilt;
      SpaceScene.effects.value = SpaceEffects.full;
      final s = await layer(tester);
      expect(tilt.listens, 0);
      SpaceScene.tilt.value = true;
      await tester.pump();
      expect(tilt.listens, 1);
      tilt.c.add(const Offset(1, 0));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      expect(s.frame.tilt.dx, greaterThan(.5));
      SpaceScene.effects.value = SpaceEffects.light;
      await tester.pump();
      expect(tilt.c.hasListener, isFalse); // Light: no depth, no sensor
      await tester.pumpWidget(const SizedBox());
      SpaceScene.tiltPort = SensorTilt();
    });

    testWidgets('mood sets the pace: a low day is slower and thinner', (
      tester,
    ) async {
      SpaceScene.mood.value = 1;
      expect(SpaceScene.pace, lessThan(1));
      expect(SpaceScene.fill, lessThan(1));
      SpaceScene.mood.value = 5;
      expect(SpaceScene.pace, greaterThan(1));
      expect(SpaceScene.fill, 1);
    });
  });

  test('Effects and Tilt are kept in TBL-07 and read back at start', () async {
    final h = SettingsHarness();
    addTearDown(h.db.close);
    expect((await h.settings.read(SpaceScene.effectsKey)), isNull);
    await SpaceScene.load(h.settings);
    expect(SpaceScene.effects.value, SpaceEffects.full); // default once loaded
    await SpaceScene.setEffects(h.settings, SpaceEffects.light);
    await SpaceScene.setTilt(h.settings, true);
    SpaceScene.reset();
    SpaceScene.power = _Power();
    await SpaceScene.load(h.settings);
    expect(SpaceScene.effects.value, SpaceEffects.light);
    expect(SpaceScene.tilt.value, isTrue);
  });

  group('SpaceUnlocks', () {
    late SettingsHarness h;
    late FakeRewarded ads;
    var under13 = false;
    var pack = false;
    SpaceUnlocks make() => SpaceUnlocks(
      settings: h.settings,
      packOwned: () => pack,
      under13: () => under13,
      rewardedOffered: () => true,
      rewarded: ads,
    );
    setUp(() {
      h = SettingsHarness();
      ads = FakeRewarded();
      under13 = false;
      pack = false;
    });
    tearDown(() => h.db.close());

    test(
      '4 free, 5 locked; one earned reward opens a Space for good',
      () async {
        final u = make();
        await u.load();
        expect(PagebloomTheme.values.where((t) => t.free), hasLength(4));
        expect(u.isOpen(PagebloomTheme.ocean), isFalse);
        expect(await u.watchToUnlock(PagebloomTheme.ocean), isTrue);
        expect(u.isOpen(PagebloomTheme.ocean), isTrue);
        final again = make();
        await again.load();
        expect(again.isOpen(PagebloomTheme.ocean), isTrue);
        expect(again.isOpen(PagebloomTheme.kpop), isFalse);
      },
    );

    test('ad closed early: stays locked', () async {
      ads.earn = false;
      final u = make();
      await u.load();
      expect(await u.watchToUnlock(PagebloomTheme.ocean), isFalse);
      expect(u.isOpen(PagebloomTheme.ocean), isFalse);
    });

    test('the Spaces pack opens every Space', () async {
      pack = true;
      final u = make();
      await u.load();
      expect(PagebloomTheme.values.every(u.isOpen), isTrue);
    });

    test('under 13: only free Spaces, no ad, no gift', () async {
      under13 = true;
      pack = true;
      final u = make();
      await u.load();
      expect(u.canOfferAd, isFalse);
      expect(u.isListed(PagebloomTheme.ocean), isFalse);
      expect(u.isOpen(PagebloomTheme.ocean), isFalse);
      expect(await u.grantStreakGift(40), isFalse);
      expect(PagebloomTheme.values.where(u.isListed), hasLength(4));
    });

    test('a 30-day streak opens Candy Pop 3D once', () async {
      final u = make();
      await u.load();
      expect(await u.grantStreakGift(29), isFalse);
      expect(await u.grantStreakGift(30), isTrue);
      expect(u.isOpen(PagebloomTheme.candy), isTrue);
      expect(await u.grantStreakGift(31), isFalse);
    });
  });

  group('SCR-13 Spaces sheet and settings rows', () {
    void phone(WidgetTester tester) {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    Future<void> openSheet(WidgetTester tester) async {
      await tester.scrollUntilVisible(
        find.byKey(SettingsScreen.themeRowKey),
        100,
      );
      await tester.tap(find.byKey(SettingsScreen.themeRowKey));
      await tester.pumpAndSettle();
    }

    testWidgets('locked Spaces carry a lock; watching an ad opens and applies '
        'it; the pack shows the store price', (tester) async {
      phone(tester);
      final h = SettingsHarness();
      addTearDown(h.db.close);
      final ads = FakeRewarded();
      final billing = FakeBilling();
      final pack = AdFreeEntitlement(
        productId: spacesPackSku,
        store: billing,
        entitlements: MemoryEntitlements(),
        purchasesVisible: () => true,
      );
      final u = SpaceUnlocks(
        settings: h.settings,
        packOwned: () => pack.owned,
        under13: () => false,
        rewardedOffered: () => true,
        rewarded: ads,
      );
      final a = await tester.runAsync(() => Appearance.load(h.settings));
      await h.pumpSettings(tester, appearance: a, spaces: u, spacesPack: pack);
      await openSheet(tester);
      for (final t in PagebloomTheme.values) {
        expect(find.byKey(SpacePicker.tileKey(t.id)), findsOneWidget);
        expect(
          find.byKey(SpacePicker.lockKey(t.id)),
          t.free ? findsNothing : findsOneWidget,
          reason: t.id,
        );
      }
      await expectLater(
        find.byType(BottomSheet),
        matchesGoldenFile('../../docs/screens/CR-032/scr13_spaces_locked.png'),
      );
      await tester.tap(find.byKey(SpacePicker.tileKey('ocean')));
      await tester.pumpAndSettle();
      expect(find.byType(GssUnlockSheet), findsOneWidget);
      expect(find.text(r'Get all spaces · $3.99'), findsOneWidget);
      await expectLater(
        find.byType(GssUnlockSheet),
        matchesGoldenFile('../../docs/screens/CR-032/scr16_space_unlock.png'),
      );
      await tester.tap(find.byKey(GssUnlockSheet.watchKey));
      await tester.pumpAndSettle();
      expect(ads.shown, 1);
      expect(a!.value, PagebloomTheme.ocean);
      expect(u.isOpen(PagebloomTheme.ocean), isTrue);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('under 13 the sheet lists only the 4 free Spaces', (
      tester,
    ) async {
      phone(tester);
      final h = SettingsHarness();
      addTearDown(h.db.close);
      final u = SpaceUnlocks(
        settings: h.settings,
        packOwned: () => false,
        under13: () => true,
        rewardedOffered: () => false,
      );
      final a = await tester.runAsync(() => Appearance.load(h.settings));
      await h.pumpSettings(tester, appearance: a, spaces: u);
      await openSheet(tester);
      for (final t in PagebloomTheme.values) {
        expect(
          find.byKey(SpacePicker.tileKey(t.id)),
          t.free ? findsOneWidget : findsNothing,
          reason: t.id,
        );
      }
      expect(find.byKey(SpacePicker.lockKey('ocean')), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('Effects row picks Light; Tilt switch turns on', (
      tester,
    ) async {
      phone(tester);
      final h = SettingsHarness();
      addTearDown(h.db.close);
      final a = await tester.runAsync(() => Appearance.load(h.settings));
      await h.pumpSettings(tester, appearance: a);
      await tester.scrollUntilVisible(
        find.byKey(SettingsScreen.tiltRowKey),
        100,
      );
      expect(find.text('Off'), findsOneWidget); // not loaded in tests
      await tester.tap(find.byKey(SettingsScreen.effectsRowKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(SettingsScreen.effectsKey('light')));
      await tester.pumpAndSettle();
      expect(SpaceScene.effects.value, SpaceEffects.light);
      expect(
        await tester.runAsync(() => h.settings.read('space.effects')),
        'light',
      );
      await tester.tap(find.byKey(SettingsScreen.tiltRowKey));
      await tester.pumpAndSettle();
      expect(SpaceScene.tilt.value, isTrue);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  });

  testWidgets('every Space, still (Effects Off / fewer animations)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(720, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: GridView.count(
            crossAxisCount: 3,
            childAspectRatio: 240 / 300,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final t in PagebloomTheme.values)
                Padding(
                  padding: const EdgeInsets.all(4),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SpaceLayer(
                      theme: t,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          color: t.surface,
                          child: Text(t.id, style: TextStyle(color: t.ink)),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('../../docs/screens/CR-032/spaces_still.png'),
    );
  });

  testWidgets('saving a page in a Space: its own burst around the flower, '
      'gone in under a second', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late BuildContext ctx;
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Builder(
          builder: (c) {
            ctx = c;
            return const Scaffold(body: Text('Today'));
          },
        ),
      ),
    );
    showBloom(ctx, theme: PagebloomTheme.galaxy);
    await tester.pump();
    await tester.pump(Motion.bloom ~/ 2);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../docs/screens/CR-032/bloom_galaxy.png'),
    );
    await tester.pump(Motion.bloom);
    expect(find.byKey(Bloom.bloomKey), findsNothing);
  });

  test('every Space has particles except Classic, and an id kept from '
      'CR-010 for the upgraded ones', () {
    for (final t in PagebloomTheme.values) {
      expect(
        t.particles == ParticleKind.none,
        t == PagebloomTheme.classic,
        reason: t.id,
      );
    }
    expect(PagebloomTheme.fromId('fairyland'), PagebloomTheme.fairyland);
    expect(PagebloomTheme.fromId('futuristic'), PagebloomTheme.futuristic);
    expect(PagebloomTheme.fromId('kpop'), PagebloomTheme.kpop);
  });
}
