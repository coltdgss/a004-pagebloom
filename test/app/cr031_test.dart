// © 2026 G-SS CO.,LTD
// A004-CR-031 (A004-DEC-28): a flower opens over Today after a save.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/theme/bloom.dart';
import 'package:pagebloom/theme/motion.dart';

void main() {
  Future<BuildContext> pump(WidgetTester tester, {bool reduced = false}) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late BuildContext ctx;
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Builder(
            builder: (c) {
              ctx = c;
              return const Scaffold(body: Text('Today'));
            },
          ),
        ),
      ),
    );
    return ctx;
  }

  testWidgets('the flower opens, takes no touches, is not read, and is gone '
      'in under a second', (tester) async {
    final ctx = await pump(tester);
    showBloom(ctx);
    await tester.pump();
    expect(find.byKey(Bloom.bloomKey), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byKey(Bloom.bloomKey),
        matching: find.byType(IgnorePointer),
      ),
      findsNothing, // IgnorePointer sits inside the Bloom widget
    );
    expect(
      find.descendant(
        of: find.byKey(Bloom.bloomKey),
        matching: find.byType(ExcludeSemantics),
      ),
      findsWidgets,
    );
    await tester.pump(Motion.bloom ~/ 2);
    expect(find.byKey(Bloom.bloomKey), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../docs/screens/CR-031/bloom_mid.png'),
    );
    await tester.pump(Motion.bloom);
    expect(find.byKey(Bloom.bloomKey), findsNothing);
    expect(Motion.bloom, lessThan(const Duration(seconds: 1)));
  });

  testWidgets('with animations off there is no flower', (tester) async {
    final ctx = await pump(tester, reduced: true);
    showBloom(ctx);
    await tester.pump();
    expect(find.byKey(Bloom.bloomKey), findsNothing);
  });
}
