// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import 'lock_ports.dart';
import 'lock_screen.dart';
import 'lock_service.dart';

/// Shows SCR-01 over the app when Lock is on: at cold start and after
/// [LockService.relockAfter] in the background. While Lock is on, FLAG_SECURE
/// stays set on every screen (P-020, AC FN10-03). Content is not built until
/// unlocked, so nothing personal can show behind the gate.
class LockGate extends StatefulWidget {
  const LockGate({
    super.key,
    required this.lock,
    required this.biometrics,
    required this.child,
    this.secure = const MethodChannelSecureScreen(),
    this.clock = DateTime.now,
  });

  final LockService lock;
  final BiometricPort biometrics;
  final SecureScreenPort secure;
  final Widget child;
  final DateTime Function() clock;

  @override
  State<LockGate> createState() => LockGateState();
}

class LockGateState extends State<LockGate> with WidgetsBindingObserver {
  bool? _enabled;
  bool _locked = true;
  DateTime? _backgroundSince;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Re-reads the Lock setting (call after Settings turns Lock on or off).
  Future<void> refresh() async {
    final on = await widget.lock.isEnabled();
    await widget.secure.setSecure(on);
    if (!mounted) return;
    setState(() {
      if (_enabled == null) _locked = on; // cold start
      if (!on) _locked = false;
      _enabled = on;
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_enabled != true) return;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _backgroundSince ??= widget.clock();
    } else if (state == AppLifecycleState.resumed) {
      final since = _backgroundSince;
      _backgroundSince = null;
      if (since != null &&
          widget.clock().difference(since) >= LockService.relockAfter) {
        setState(() => _locked = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_enabled == null) return const ColoredBox(color: Color(0xFF0A1C2A));
    if (_enabled! && _locked) {
      return LockScreen(
        lock: widget.lock,
        biometrics: widget.biometrics,
        onUnlocked: () => setState(() => _locked = false),
      );
    }
    return widget.child;
  }
}
