// © 2026 G-SS CO.,LTD
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'brand.dart';
import 'motion.dart';

/// A004-CR-031 (A004-DEC-28): after a page is saved a small flower opens over
/// Today and fades, under one second: the "bloom" in Pagebloom, a reward for
/// writing. Decorative only: no touch, no screen reader node (the saved tick
/// already says Saved), and nothing at all when the system removes animations.
void showBloom(BuildContext context) {
  if (Motion.reduced(context)) return;
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => Bloom(
      onDone: () {
        if (entry.mounted) entry.remove();
      },
    ),
  );
  overlay.insert(entry);
}

class Bloom extends StatefulWidget {
  const Bloom({super.key = bloomKey, required this.onDone});
  final VoidCallback onDone;

  static const bloomKey = ValueKey('bloom');

  @override
  State<Bloom> createState() => _BloomState();
}

class _BloomState extends State<Bloom> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Motion.bloom,
  )..forward().whenComplete(() => widget.onDone());

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Align(
          alignment: const Alignment(0, -.25),
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => CustomPaint(
              size: const Size.square(140),
              painter: _FlowerPainter(_c.value),
            ),
          ),
        ),
      ),
    );
  }
}

class _FlowerPainter extends CustomPainter {
  _FlowerPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    // 0–0.6 open (ease out), 0.6–1 fade.
    final open = Curves.easeOutBack.transform((t / .6).clamp(0.0, 1.0));
    final fade = 1 - ((t - .6) / .4).clamp(0.0, 1.0);
    if (fade <= 0) return;
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 * open;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-math.pi / 10 * (1 - open));
    for (var i = 0; i < 5; i++) {
      final a = i * 2 * math.pi / 5;
      final petal = Paint()
        ..color = Brand.moods[i].withValues(alpha: .85 * fade);
      canvas.save();
      canvas.rotate(a);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(0, -r * .48),
          width: r * .5,
          height: r * .82,
        ),
        petal,
      );
      canvas.restore();
    }
    canvas.drawCircle(
      Offset.zero,
      r * .2,
      Paint()..color = Brand.paper.withValues(alpha: fade),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FlowerPainter old) => old.t != t;
}
