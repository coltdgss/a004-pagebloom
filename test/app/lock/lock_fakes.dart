// © 2026 G-SS CO.,LTD
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/features/lock/lock_gate.dart';
import 'package:pagebloom/features/lock/lock_ports.dart';
import 'package:pagebloom/features/lock/lock_service.dart';
import 'package:pagebloom/features/lock/pin_hasher.dart';

import '../today/today_fakes.dart';

class FakeBiometrics implements BiometricPort {
  bool enrolled = true;
  bool succeed = true;
  int prompts = 0;
  @override
  Future<bool> available() async => enrolled;
  @override
  Future<bool> authenticate({
    required String reason,
    required String cancel,
  }) async {
    prompts++;
    return succeed;
  }
}

class FakeSecure implements SecureScreenPort {
  final calls = <bool>[];
  bool get on => calls.isNotEmpty && calls.last;
  @override
  Future<void> setSecure(bool on) async => calls.add(on);
}

/// Small Argon2id parameters so tests stay fast; production uses the defaults.
const testHasher = PinHasher(memoryKiB: 64, iterations: 1);

class LockHarness extends TodayHarness {
  DateTime now = testNow;
  final bio = FakeBiometrics();
  final secure = FakeSecure();
  late final lock = LockService(settings, hasher: testHasher, clock: () => now);
  final gateKey = GlobalKey<LockGateState>();

  Future<void> pumpGate(WidgetTester tester) async {
    await tester.pumpWidget(
      PagebloomApp(
        home: LockGate(
          key: gateKey,
          lock: lock,
          biometrics: bio,
          secure: secure,
          clock: () => now,
          child: const Scaffold(
            body: Text('content', key: ValueKey('content')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> typePin(WidgetTester tester, String pin) async {
    for (final c in pin.split('')) {
      await tester.tap(find.byKey(ValueKey('lock.key.$c')));
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }
}
