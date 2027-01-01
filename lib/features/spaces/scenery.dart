// © 2026 G-SS CO.,LTD
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../templates/themes.dart';

/// Still scenery for the Spaces added by A004-CR-032. Like the CR-010 themes,
/// the busy parts sit in the top band and the bottom fifth, never behind the
/// middle of a screen where text is.
abstract final class SpaceScenery {
  static void paint(PagebloomTheme t, Canvas canvas, Size s) {
    switch (t) {
      case PagebloomTheme.sky:
        _sky(t, canvas, s);
      case PagebloomTheme.galaxy:
        _galaxy(t, canvas, s);
      case PagebloomTheme.ocean:
        _ocean(t, canvas, s);
      case PagebloomTheme.firefly:
        _forest(t, canvas, s);
      case PagebloomTheme.candy:
        _candy(t, canvas, s);
      default:
        return;
    }
  }

  static void _sky(PagebloomTheme t, Canvas c, Size s) {
    final w = s.width, h = s.height;
    // Low sun glow.
    c.drawCircle(
      Offset(w * .8, h * .1),
      w * .22,
      Paint()
        ..color = t.spark.withValues(alpha: .45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30),
    );
    // Soft cloud bank along the bottom.
    final bank = Paint()..color = Colors.white.withValues(alpha: .8);
    for (var i = 0; i < 7; i++) {
      c.drawCircle(
        Offset(w * (i / 6), h * (.97 - (i.isEven ? .02 : 0))),
        w * (.14 + .03 * (i % 3)),
        bank,
      );
    }
  }

  static void _galaxy(PagebloomTheme t, Canvas c, Size s) {
    final w = s.width, h = s.height;
    // Nebula clouds.
    for (final (o, r, col) in [
      (Offset(w * .2, h * .12), w * .35, t.accent),
      (Offset(w * .85, h * .2), w * .28, t.accent2),
      (Offset(w * .6, h * .92), w * .4, const Color(0xFFFF6FB5)),
    ]) {
      c.drawCircle(
        o,
        r,
        Paint()
          ..color = col.withValues(alpha: .22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 40),
      );
    }
    // A ringed planet low on the right.
    final pc = Offset(w * .82, h * .9);
    final rect = Rect.fromCircle(center: pc, radius: w * .09);
    c.drawCircle(
      pc,
      w * .09,
      Paint()
        ..shader = LinearGradient(
          colors: [t.accent, const Color(0xFF3A1650)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(rect),
    );
    c.save();
    c.translate(pc.dx, pc.dy);
    c.rotate(-.3);
    c.drawOval(
      Rect.fromCenter(center: Offset.zero, width: w * .3, height: w * .06),
      Paint()
        ..color = t.spark.withValues(alpha: .8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    c.restore();
  }

  static void _ocean(PagebloomTheme t, Canvas c, Size s) {
    final w = s.width, h = s.height;
    // Light rays from the surface.
    for (var i = 0; i < 4; i++) {
      final x = w * (.15 + .25 * i);
      c.drawPath(
        Path()
          ..moveTo(x - 10, 0)
          ..lineTo(x + 10, 0)
          ..lineTo(x + 60, h * .6)
          ..lineTo(x + 10, h * .6)
          ..close(),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: .16),
              Colors.white.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromLTWH(x, 0, 60, h * .6)),
      );
    }
    // Sand and sea grass.
    c.drawPath(
      Path()
        ..moveTo(0, h * .93)
        ..quadraticBezierTo(w * .5, h * .88, w, h * .94)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      Paint()..color = const Color(0xFF0A2C44),
    );
    final grass = Paint()
      ..color = const Color(0xFF2FA58C).withValues(alpha: .8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 9; i++) {
      final x = w * (.05 + .11 * i);
      c.drawPath(
        Path()
          ..moveTo(x, h)
          ..quadraticBezierTo(
            x + 10,
            h * .93,
            x - 4,
            h * (.86 + .03 * (i % 3)),
          ),
        grass,
      );
    }
  }

  static void _forest(PagebloomTheme t, Canvas c, Size s) {
    final w = s.width, h = s.height;
    // Moon behind the trees.
    c.drawCircle(
      Offset(w * .78, h * .09),
      w * .07,
      Paint()..color = const Color(0xFFFFF4C9).withValues(alpha: .9),
    );
    c.drawCircle(
      Offset(w * .78, h * .09),
      w * .16,
      Paint()
        ..color = const Color(0xFFFFF4C9).withValues(alpha: .18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
    // Two layers of pine silhouettes at the bottom.
    void pines(double base, double size, Color color, int seed) {
      final r = math.Random(seed);
      final p = Paint()..color = color;
      var x = -size * .3;
      while (x < w + size) {
        final ht = size * (.8 + .5 * r.nextDouble());
        c.drawPath(
          Path()
            ..moveTo(x, base)
            ..lineTo(x + size * .32, base - ht)
            ..lineTo(x + size * .64, base)
            ..close(),
          p,
        );
        x += size * (.42 + .2 * r.nextDouble());
      }
      c.drawRect(Rect.fromLTRB(0, base, w, h), p);
    }

    pines(h * .93, w * .2, const Color(0xFF1E3A2B), 4);
    pines(h * .985, w * .16, const Color(0xFF0A140E), 8);
  }

  static void _candy(PagebloomTheme t, Canvas c, Size s) {
    final w = s.width, h = s.height;
    // Polka dots in the top band.
    final r = math.Random(21);
    for (var i = 0; i < 16; i++) {
      c.drawCircle(
        Offset(r.nextDouble() * w, r.nextDouble() * h * .2),
        3 + r.nextDouble() * 5,
        Paint()..color = t.sparks[i % 3].withValues(alpha: .35),
      );
    }
    // Swirl lollipops at the bottom.
    for (final (x, col) in [
      (w * .14, t.accent),
      (w * .5, t.spark),
      (w * .86, t.accent2),
    ]) {
      final cen = Offset(x, h * .9);
      c.drawLine(
        cen,
        Offset(x, h),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 4,
      );
      c.drawCircle(cen, w * .07, Paint()..color = col);
      final swirl = Path();
      for (var a = 0.0; a < math.pi * 5; a += .2) {
        final rr = w * .065 * a / (math.pi * 5);
        final pt = cen + Offset(math.cos(a), math.sin(a)) * rr;
        a == 0 ? swirl.moveTo(pt.dx, pt.dy) : swirl.lineTo(pt.dx, pt.dy);
      }
      c.drawPath(
        swirl,
        Paint()
          ..color = Colors.white.withValues(alpha: .8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }
  }
}
