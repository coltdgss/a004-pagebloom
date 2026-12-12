// © 2026 G-SS CO.,LTD
// A004-T-019: SVC-07 rules, SCR-01 states, screenshots.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/lock/lock_screen.dart';
import 'package:pagebloom/features/lock/lock_service.dart';
import 'package:pagebloom/features/lock/pin_hasher.dart';

import '../shell/shell_test.dart' show loadBrandFont;
import 'lock_fakes.dart';

void main() {
  setUpAll(loadBrandFont);

  test('Argon2id hash verifies the PIN only, salted', () async {
    final a = await testHasher.hash('1234');
    final b = await testHasher.hash('1234');
    expect(a, isNot(b));
    expect(a, startsWith('argon2id|64|1|'));
    expect(await testHasher.verify('1234', a), isTrue);
    expect(await testHasher.verify('1235', a), isFalse);
    expect(await testHasher.verify('1234', 'garbage'), isFalse);
  });

  test('default parameters are the OWASP minimum (m=12 MiB, t=3)', () {
    const h = PinHasher();
    expect(h.memoryKiB, 12288);
    expect(h.iterations, 3);
  });

  test('PIN must be 4 to 6 digits; length is stored', () async {
    final h = LockHarness();
    addTearDown(h.db.close);
    expect(() => h.lock.setPin('123'), throwsArgumentError);
    expect(() => h.lock.setPin('1234567'), throwsArgumentError);
    expect(() => h.lock.setPin('12a4'), throwsArgumentError);
    await h.lock.setPin('123456');
    expect(await h.lock.pinLength(), 6);
    expect(await h.lock.isEnabled(), isTrue);
  });

  test('waits double up to 5 minutes; success resets', () async {
    final h = LockHarness();
    addTearDown(h.db.close);
    await h.lock.setPin('1111');
    final waits = <int>[];
    for (var round = 0; round < 7; round++) {
      final tries = round == 0 ? LockService.freeTries : 1;
      for (var i = 0; i < tries; i++) {
        expect(await h.lock.verify('0000'), isA<PinWrong>());
      }
      final w = (await h.lock.lockoutRemaining())!;
      waits.add(w.inSeconds);
      expect(await h.lock.verify('1111'), isA<PinLockedOut>());
      h.now = h.now.add(w + const Duration(seconds: 1));
    }
    expect(waits, [30, 60, 120, 240, 300, 300, 300]);
    expect(await h.lock.verify('1111'), isA<PinOk>());
    expect(await h.lock.lockoutRemaining(), isNull);
    for (var i = 0; i < 4; i++) {
      await h.lock.verify('0000');
    }
    expect(await h.lock.lockoutRemaining(), isNull); // counter was reset
  });

  void phone(WidgetTester tester, {double scale = 1}) {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
  }

  testWidgets('gate: dots, keypad 64 dp, biometric button, screenshot', (
    tester,
  ) async {
    phone(tester);
    final h = LockHarness();
    addTearDown(h.db.close);
    await h.lock.setPin('2468');
    h.bio.succeed = false;
    await h.pumpGate(tester);
    expect(find.text('Enter your PIN'), findsOneWidget);
    expect(find.byKey(LockScreen.biometricKey), findsOneWidget);
    expect(
      tester.getSize(find.byKey(LockScreen.digitKey(5))),
      const Size(64, 64),
    );
    await tester.tap(find.byKey(LockScreen.digitKey(2)));
    await tester.tap(find.byKey(LockScreen.digitKey(4)));
    await tester.pump();
    await expectLater(
      find.byType(LockScreen),
      matchesGoldenFile('../../../docs/screens/T-019/scr01_entering.png'),
    );
    await tester.tap(find.byKey(LockScreen.deleteKey));
    await tester.pump();
    await tester.tap(find.byKey(LockScreen.biometricKey));
    await tester.pumpAndSettle();
    expect(h.bio.prompts, 2); // once at start, once from the button
    await h.finish(tester);
  });

  testWidgets('wrong PIN shows MSG-E-01; no biometrics hides the button', (
    tester,
  ) async {
    phone(tester);
    final h = LockHarness();
    addTearDown(h.db.close);
    await h.lock.setPin('2468');
    h.bio.enrolled = false;
    await h.pumpGate(tester);
    expect(find.byKey(LockScreen.biometricKey), findsNothing);
    expect(h.bio.prompts, 0);
    await h.typePin(tester, '1111');
    expect(find.text('Wrong PIN. Try again.'), findsOneWidget);
    await expectLater(
      find.byType(LockScreen),
      matchesGoldenFile('../../../docs/screens/T-019/scr01_wrong.png'),
    );
    await h.finish(tester);
  });

  testWidgets('locked out: countdown, keypad disabled, screenshot', (
    tester,
  ) async {
    phone(tester);
    final h = LockHarness();
    addTearDown(h.db.close);
    await h.lock.setPin('2468');
    for (var i = 0; i < 5; i++) {
      await h.lock.verify('0000');
    }
    h.bio.enrolled = false;
    await h.pumpGate(tester);
    expect(
      find.text('Too many tries. Try again in 30 seconds.'),
      findsOneWidget,
    );
    final key = tester.widget<TextButton>(find.byKey(LockScreen.digitKey(1)));
    expect(key.onPressed, isNull);
    await tester.pump(const Duration(seconds: 1));
    expect(
      find.text('Too many tries. Try again in 29 seconds.'),
      findsOneWidget,
    );
    await expectLater(
      find.byType(LockScreen),
      matchesGoldenFile('../../../docs/screens/T-019/scr01_lockedout.png'),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 31));
    await h.finish(tester);
  });

  testWidgets('Forgot PIN explains the honest recovery path', (tester) async {
    phone(tester);
    final h = LockHarness();
    addTearDown(h.db.close);
    await h.lock.setPin('2468');
    h.bio.enrolled = false;
    await h.pumpGate(tester);
    await tester.tap(find.byKey(LockScreen.forgotKey));
    await tester.pumpAndSettle();
    expect(
      find.text(
        "Your PIN can't be recovered because your pages never leave this phone.",
      ),
      findsOneWidget,
    );
    await expectLater(
      find.byType(LockScreen),
      matchesGoldenFile('../../../docs/screens/T-019/scr01_forgot.png'),
    );
    await h.finish(tester);
  });

  testWidgets('Lock off: content shows directly', (tester) async {
    phone(tester);
    final h = LockHarness();
    addTearDown(h.db.close);
    await h.pumpGate(tester);
    expect(find.byKey(const ValueKey('content')), findsOneWidget);
    await h.finish(tester);
  });

  testWidgets('200% font: keypad stays 3x4, no overflow', (tester) async {
    phone(tester, scale: 2);
    final h = LockHarness();
    addTearDown(h.db.close);
    await h.lock.setPin('246810');
    h.bio.succeed = false;
    await h.pumpGate(tester);
    expect(tester.takeException(), isNull);
    final one = tester.getTopLeft(find.byKey(LockScreen.digitKey(1)));
    final three = tester.getTopLeft(find.byKey(LockScreen.digitKey(3)));
    expect(one.dy, three.dy);
    await expectLater(
      find.byType(LockScreen),
      matchesGoldenFile('../../../docs/screens/T-019/scr01_200.png'),
    );
    await h.finish(tester);
  });
}
