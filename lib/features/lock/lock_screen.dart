// © 2026 G-SS CO.,LTD
import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import '../../theme/motion.dart';
import '../../theme/glyphs.dart';
import 'lock_ports.dart';
import 'lock_service.dart';

/// SCR-01 Lock (FN-10): logo mark, PIN dots, own keypad, biometric button and
/// Forgot PIN. Nothing personal and no content is shown (P-020).
class LockScreen extends StatefulWidget {
  const LockScreen({
    super.key,
    required this.lock,
    required this.biometrics,
    required this.onUnlocked,
  });

  final LockService lock;
  final BiometricPort biometrics;
  final VoidCallback onUnlocked;

  static const dotsKey = ValueKey('lock.dots');
  static const biometricKey = ValueKey('lock.biometric');
  static const deleteKey = ValueKey('lock.delete');
  static const forgotKey = ValueKey('lock.forgot');
  static const messageKey = ValueKey('lock.message');
  static ValueKey<String> digitKey(int d) => ValueKey('lock.key.$d');

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: Motion.shake,
  );
  String _pin = '';
  int _length = 4;
  bool _bioAvailable = false;
  bool _checking = false;
  bool _wrong = false;
  Duration? _wait;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _tick?.cancel();
    _shake.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final length = await widget.lock.pinLength();
    final bio = await widget.biometrics.available();
    final wait = await widget.lock.lockoutRemaining();
    if (!mounted) return;
    setState(() {
      _length = length;
      _bioAvailable = bio;
    });
    if (wait != null) {
      _startCountdown(wait);
    } else if (bio) {
      _biometric(); // EVT-SCR01-01: the prompt opens at once
    }
  }

  Future<void> _biometric() async {
    final l10n = AppLocalizations.of(context);
    final ml = MaterialLocalizations.of(context);
    final ok = await widget.biometrics.authenticate(
      reason: l10n.lockBiometric,
      cancel: ml.cancelButtonLabel,
    );
    if (!ok || !mounted) return;
    await widget.lock.unlockedByBiometrics();
    widget.onUnlocked();
  }

  void _startCountdown(Duration wait) {
    _tick?.cancel();
    setState(() {
      _wait = wait;
      _pin = '';
    });
    _tick = Timer.periodic(const Duration(seconds: 1), (t) {
      final left = (_wait ?? Duration.zero) - const Duration(seconds: 1);
      if (!mounted) return;
      setState(() => _wait = left > Duration.zero ? left : null);
      if (_wait == null) t.cancel();
    });
  }

  Future<void> _digit(int d) async {
    if (_checking || _wait != null || _pin.length >= _length) return;
    setState(() {
      _pin += '$d';
      _wrong = false;
    });
    if (_pin.length < _length) return;
    _checking = true;
    final result = await widget.lock.verify(_pin);
    _checking = false;
    if (!mounted) return;
    switch (result) {
      case PinOk():
        widget.onUnlocked();
      case PinWrong():
        _shake.duration = Motion.of(context, Motion.shake);
        _shake.forward(from: 0);
        setState(() {
          _pin = '';
          _wrong = true;
        });
        final wait = await widget.lock.lockoutRemaining();
        if (wait != null && mounted) _startCountdown(wait);
      case PinLockedOut(:final remaining):
        _startCountdown(remaining);
    }
  }

  void _delete() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  void _forgot() {
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.lockForgotBody),
              const SizedBox(height: 12),
              Text(l10n.lockForgotBiometric),
              const SizedBox(height: 12),
              Text(l10n.lockForgotReset),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ml = MaterialLocalizations.of(context);
    const fg = Colors.white;
    final locked = _wait != null;
    final message = locked
        ? l10n.msgE10(_wait!.inSeconds.clamp(1, 3600))
        : _wrong
        ? l10n.msgE01
        : l10n.lockEnterPin;
    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(context).textTheme
            .apply(bodyColor: fg, displayColor: fg),
      ),
      child: Scaffold(
        backgroundColor: Brand.navy,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: box.maxHeight,
                  minWidth: box.maxWidth,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    const SizedBox(height: 16),
                    const ExcludeSemantics(child: BrandMark(size: 64)),
                    const SizedBox(height: 16),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        message,
                        key: LockScreen.messageKey,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(height: 16),
                    AnimatedBuilder(
                      animation: _shake,
                      builder: (context, child) {
                        final t = _shake.value;
                        final dx = t == 0
                            ? 0.0
                            : 8 * (1 - t) * math.sin(t * math.pi * 6);
                        return Transform.translate(
                          offset: Offset(dx, 0),
                          child: child,
                        );
                      },
                      child: PinDots(
                        key: LockScreen.dotsKey,
                        length: _length,
                        filled: _pin.length,
                      ),
                    ),
                    const SizedBox(height: 24),
                    PinKeypad(
                      enabled: !locked,
                      onDigit: _digit,
                      onDelete: _delete,
                      deleteLabel: ml.deleteButtonTooltip,
                      biometric: _bioAvailable
                          ? IconButton(
                              key: LockScreen.biometricKey,
                              tooltip: l10n.lockBiometric,
                              iconSize: 28,
                              color: fg,
                              constraints: const BoxConstraints.tightFor(
                                width: 64,
                                height: 64,
                              ),
                              onPressed: _biometric,
                              icon: const _FingerprintGlyph(),
                            )
                          : null,
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      key: LockScreen.forgotKey,
                      style: TextButton.styleFrom(
                        foregroundColor: Brand.mint,
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: _forgot,
                      child: Text(l10n.lockForgot),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// PIN dots (shared with the Settings PIN setup).
class PinDots extends StatelessWidget {
  const PinDots({super.key, required this.length, required this.filled});
  final int length;
  final int filled;

  @override
  Widget build(BuildContext context) {
    final size = 14 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < length; i++)
            Container(
              width: size,
              height: size,
              margin: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < filled ? Colors.white : Colors.transparent,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
        ],
      ),
    );
  }
}

/// ITEM-SCR01-03 (also the Settings PIN setup): 3×4 grid of 64 dp keys; stays 3×4 at 200% font.
class PinKeypad extends StatelessWidget {
  const PinKeypad({
    super.key,
    required this.enabled,
    required this.onDigit,
    required this.onDelete,
    required this.deleteLabel,
    this.biometric,
  });
  final bool enabled;
  final ValueChanged<int> onDigit;
  final VoidCallback onDelete;
  final String deleteLabel;
  final Widget? biometric;

  @override
  Widget build(BuildContext context) {
    Widget key(int d) => SizedBox.square(
      dimension: 64,
      child: TextButton(
        key: LockScreen.digitKey(d),
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white30,
          shape: const CircleBorder(),
          textStyle: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        onPressed: enabled ? () => onDigit(d) : null,
        child: FittedBox(
          child: Text(MaterialLocalizations.of(context).formatDecimal(d)),
        ),
      ),
    );
    final rows = [
      [key(1), key(2), key(3)],
      [key(4), key(5), key(6)],
      [key(7), key(8), key(9)],
      [
        biometric ?? const SizedBox.square(dimension: 64),
        key(0),
        SizedBox.square(
          dimension: 64,
          child: IconButton(
            key: LockScreen.deleteKey,
            tooltip: deleteLabel,
            color: Colors.white,
            disabledColor: Colors.white30,
            onPressed: enabled ? onDelete : null,
            icon: const GlyphIcon(GssGlyph.back),
          ),
        ),
      ],
    ];
    return Column(
      children: [
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final k in r)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: k,
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Fingerprint glyph drawn in code (no icon font).
class _FingerprintGlyph extends StatelessWidget {
  const _FingerprintGlyph();

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 28,
    child: CustomPaint(
      painter: _FingerprintPainter(IconTheme.of(context).color ?? Colors.white),
    ),
  );
}

class _FingerprintPainter extends CustomPainter {
  _FingerprintPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round;
    const c = Offset(12, 13);
    for (final r in [3.0, 6.0, 9.0]) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        math.pi * 1.05,
        math.pi * 0.9,
        false,
        p,
      );
    }
    canvas.drawLine(const Offset(12, 13), const Offset(12, 20), p);
    canvas.drawLine(const Offset(9, 14), const Offset(8.5, 19), p);
    canvas.drawLine(const Offset(15, 14), const Offset(15.5, 19), p);
  }

  @override
  bool shouldRepaint(_FingerprintPainter old) => old.color != color;
}

/// Pagebloom mark (logo 10): an open page with a fan of the brand colours.
/// Drawn in code so no image asset is needed on the lock screen.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 64});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _MarkPainter()),
  );
}

class _MarkPainter extends CustomPainter {
  static const _fan = [
    Brand.mint,
    Brand.blue,
    Brand.violet,
    Brand.magenta,
    Brand.yellow,
    Brand.orange,
    Brand.pink,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final base = Offset(s / 2, s * 0.68);
    for (var i = 0; i < _fan.length; i++) {
      final a = math.pi * (1.1 + 0.8 * i / (_fan.length - 1));
      final tip = base + Offset(math.cos(a), math.sin(a)) * s * 0.46;
      final path = Path()
        ..moveTo(base.dx, base.dy)
        ..quadraticBezierTo(
          base.dx + (tip.dx - base.dx) * 0.4 - 4,
          base.dy + (tip.dy - base.dy) * 0.6,
          tip.dx,
          tip.dy,
        )
        ..quadraticBezierTo(
          base.dx + (tip.dx - base.dx) * 0.6 + 4,
          base.dy + (tip.dy - base.dy) * 0.4,
          base.dx,
          base.dy,
        );
      canvas.drawPath(path, Paint()..color = _fan[i]);
    }
    final page = Paint()..color = Colors.white;
    final book = Path()
      ..moveTo(s * 0.12, s * 0.70)
      ..quadraticBezierTo(s * 0.32, s * 0.62, s * 0.5, s * 0.72)
      ..quadraticBezierTo(s * 0.68, s * 0.62, s * 0.88, s * 0.70)
      ..lineTo(s * 0.88, s * 0.80)
      ..quadraticBezierTo(s * 0.68, s * 0.72, s * 0.5, s * 0.84)
      ..quadraticBezierTo(s * 0.32, s * 0.72, s * 0.12, s * 0.80)
      ..close();
    canvas.drawPath(book, page);
  }

  @override
  bool shouldRepaint(_MarkPainter old) => false;
}
