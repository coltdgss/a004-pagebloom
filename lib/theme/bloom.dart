// © 2026 G-SS CO.,LTD
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../features/spaces/particles.dart';
import '../features/templates/themes.dart';
import 'brand.dart';
import 'motion.dart';

/// A004-CR-031 (A004-DEC-28): after a page is saved a small flower opens over
/// Today and fades, under one second: the "bloom" in Pagebloom, a reward for
/// writing. Decorative only: no touch, no screen reader node (the saved tick
/// already says Saved), and nothing at all when the system removes animations.
///
/// A004-CR-032: with a Space open, a burst of that Space's own particles
/// (petals, bubbles, stars, sweets...) flies out from the flower.
void showBloom(BuildContext context, {PagebloomTheme? theme}) {
  if (Motion.reduced(context)) return;
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => Bloom(
      theme: theme,
      onDone: () {
        if (entry.mounted) entry.remove();
      },
    ),
  );
  overlay.insert(entry);
}

class Bloom extends StatefulWidget {
  const Bloom({super.key = bloomKey, required this.onDone, this.theme});
  final VoidCallback onDone;
  final PagebloomTheme? theme;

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
              // Room for a Space's burst; the flower alone keeps 140.
              size: Size.square(
                (widget.theme?.particles ?? ParticleKind.none) ==
                        ParticleKind.none
                    ? 140
                    : 220,
              ),
              painter: _FlowerPainter(_c.value, widget.theme),
            ),
          ),
        ),
      ),
    );
  }
}

class _FlowerPainter extends CustomPainter {
  _FlowerPainter(this.t, this.theme);
  final double t;
  final PagebloomTheme? theme;

  @override
  void paint(Canvas canvas, Size size) {
    // 0–0.6 open (ease out), 0.6–1 fade.
    final open = Curves.easeOutBack.transform((t / .6).clamp(0.0, 1.0));
    final fade = 1 - ((t - .6) / .4).clamp(0.0, 1.0);
    if (fade <= 0) return;
    final c = size.center(Offset.zero);
    final r = 70 * open; // the flower keeps its CR-031 size (140)
    final space = theme;
    if (space != null && space.particles != ParticleKind.none) {
      // 12 shapes fly out and turn while the flower opens.
      final go = Curves.easeOut.transform(t);
      for (var i = 0; i < 12; i++) {
        final a = i * 2 * math.pi / 12 + .3;
        final at = c + Offset(math.cos(a), math.sin(a)) * (30 + 75 * go);
        SpaceParticlesPainter.drawOne(
          canvas,
          space.particles,
          at,
          7,
          space.sparks[i % 3].withValues(alpha: .9 * fade),
          a + t * 3,
        );
      }
    }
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
  bool shouldRepaint(_FlowerPainter old) => old.t != t || old.theme != theme;
}
