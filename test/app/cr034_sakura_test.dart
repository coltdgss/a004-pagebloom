// © 2026 G-SS CO.,LTD
// A004-CR-034: sakura petals in Blossom Garden, and no motion next to ads.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/spaces/ad_calm.dart';
import 'package:pagebloom/features/spaces/space_layer.dart';
import 'package:pagebloom/features/spaces/space_scene.dart';
import 'package:pagebloom/features/templates/themes.dart';

class _Power implements PowerPort {
  @override
  Future<bool> saving() async => false;
}

void main() {
  late DateTime now;
  setUp(() {
    SpaceScene.reset();
    now = DateTime(2026, 12, 21, 9);
    SpaceScene.clock = () => now;
    SpaceScene.power = _Power();
  });
  tearDown(SpaceScene.reset);

  Widget card(PagebloomTheme t) => Center(
    child: Container(
      width: 300,
      height: 180,
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(20),
      ),
    ),
  );

  testWidgets('Blossom Garden, Full: far, mid and near petals, branch', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SpaceScene.effects.value = SpaceEffects.full;
    const t = PagebloomTheme.fairyland;
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: SpaceLayer(theme: t, child: card(t)),
      ),
    );
    final s = tester.state<SpaceLayerState>(find.byType(SpaceLayer));
    expect(s.moving, isTrue);
    s.frame.t = 6.4;
    s.frame.tick();
    await tester.pump();
    await expectLater(
      find.byType(SpaceLayer),
      matchesGoldenFile('../../docs/screens/CR-034/blossom_full.png'),
    );
    SpaceScene.effects.value = SpaceEffects.off;
    await tester.pump();
  });

  group('no continuous motion next to an ad', () {
    late ValueChanged<bool> visible;

    Future<SpaceLayerState> build(WidgetTester tester, {bool tab = true}) async {
      SpaceScene.effects.value = SpaceEffects.full;
      await tester.pumpWidget(
        MaterialApp(
          home: SpaceLayer(
            theme: PagebloomTheme.fairyland,
            child: TickerMode(
              enabled: tab,
              child: AdCalm(
                builder: (v) {
                  visible = v;
                  return const SizedBox(height: 50);
                },
              ),
            ),
          ),
        ),
      );
      return tester.state<SpaceLayerState>(find.byType(SpaceLayer));
    }

    testWidgets('an ad on screen holds the Space still; it moves again after', (
      tester,
    ) async {
      final s = await build(tester);
      expect(s.moving, isTrue);
      visible(true);
      await tester.pump();
      expect(SpaceScene.adsShown.value, 1);
      expect(s.moving, isFalse);
      visible(false);
      await tester.pump();
      expect(SpaceScene.adsShown.value, 0);
      expect(s.moving, isTrue);
      SpaceScene.effects.value = SpaceEffects.off;
      await tester.pump();
    });

    testWidgets('an ad on a hidden tab does not count; removing a shown slot '
        'gives the count back', (tester) async {
      final s = await build(tester, tab: false);
      visible(true);
      await tester.pump();
      expect(SpaceScene.adsShown.value, 0);
      expect(s.moving, isTrue);
      await build(tester); // the tab comes to the front
      await tester.pump();
      expect(SpaceScene.adsShown.value, 1);
      expect(s.moving, isFalse);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(SpaceScene.adsShown.value, 0);
    });
  });
}
