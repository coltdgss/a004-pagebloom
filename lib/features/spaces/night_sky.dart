// © 2026 G-SS CO.,LTD
// A004-CR-052: the Calm Night look (UI KB v7.19 family ho-thien-ngu,
// "Thiền & giấc ngủ"). A still night sky behind every screen: deep indigo,
// soft aurora glows, a crescent moon, fine stars and far dusk hills. Nothing
// moves, so it is safe next to the native ad on History (motion level 0).
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'depth.dart';

/// Colour tokens of the family (dark skin), from its token board.
abstract final class NightTokens {
  static const bg = Color(0xFF0D1024);
  static const ink = Color(0xFFEEF0FF);
  static const ink2 = Color(0xFFA9B0D6);
  static const ink3 = Color(0xFF646B94);
  static const accent = Color(0xFFA5B0FF);
  static const accent2 = Color(0xFF7A86E8);
  static const good = Color(0xFF7FDCC0);
  static const bad = Color(0xFFFF9AA9);
  static const c1 = Color(0xFF6F7CFF);
  static const c2 = Color(0xFFD47FB8);
  static const c3 = Color(0xFF4FC3B0);
  static const c4 = Color(0xFFF0C27B);

  /// Glass surface: white at 7 % over the sky.
  static const surface = Color(0x12FFFFFF);
  static const line = Color(0x1FC8D2FF);

  /// The solid colour a glass card reads as over the sky, for sheets and
  /// menus that cannot be see-through.
  static const solid = Color(0xFF1A1E3A);
}

/// Paints the night sky. [quiet] (the writing page) drops the hills and
/// most stars so the page stays calm.
class NightSkyPainter extends CustomPainter {
  const NightSkyPainter({this.quiet = false});
  final bool quiet;

  @override
  void paint(Canvas canvas, Size s) {
    final rect = Offset.zero & s;
    final w = s.width, h = s.height;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF14183A), NightTokens.bg, Color(0xFF1B1636)],
          stops: [0, .55, 1],
        ).createShader(rect),
    );
    // Aurora: three wide, soft glows in the family's accent colours.
    void glow(Offset c, double r, Color col, double a) => canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            col.withValues(alpha: a),
            col.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    glow(Offset(w * .85, h * .08), w * .75, NightTokens.c1, .28);
    glow(Offset(w * .05, h * .42), w * .7, NightTokens.c2, .16);
    glow(Offset(w * .7, h * .86), w * .8, NightTokens.c3, .14);
    // Stars: fine points, a few brighter ones with a soft halo.
    final r = math.Random(21);
    final n = quiet ? 24 : 90;
    for (var i = 0; i < n; i++) {
      final p = Offset(r.nextDouble() * w, r.nextDouble() * h * .62);
      final big = r.nextDouble() < .12;
      final a = .35 + r.nextDouble() * .5;
      if (big) {
        canvas.drawCircle(
          p,
          3,
          Paint()
            ..color = NightTokens.ink.withValues(alpha: .12)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
        );
      }
      canvas.drawCircle(
        p,
        big ? 1.2 : .7,
        Paint()..color = NightTokens.ink.withValues(alpha: a),
      );
    }
    if (!quiet) {
      // Crescent moon between the title and the avatar, with a faint halo.
      final m = Offset(w * .66, h * .055);
      final mr = w * .035;
      canvas.drawCircle(
        m,
        mr * 3,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFFE9B8).withValues(alpha: .18),
              const Color(0xFFFFE9B8).withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: m, radius: mr * 3)),
      );
      final moon = Path()
        ..addOval(Rect.fromCircle(center: m, radius: mr))
        ..fillType = PathFillType.evenOdd;
      final bite = Path()
        ..addOval(
          Rect.fromCircle(center: m + Offset(mr * .45, -mr * .3), radius: mr),
        );
      canvas.drawPath(
        Path.combine(PathOperation.difference, moon, bite),
        Paint()..color = const Color(0xFFFFE6B0),
      );
      // Far dusk hills, back to front.
      Depth.ridges(
        canvas,
        s,
        layers: const [Color(0xFF2A2C5E), Color(0xFF22234D), Color(0xFF1A1A3C)],
        top: .86,
        bottom: .93,
        seed: 12,
        rough: .7,
        lip: .14,
      );
    }
    Depth.grain(canvas, s, dark: true, seed: 5);
  }

  @override
  bool shouldRepaint(NightSkyPainter old) => old.quiet != quiet;
}

/// The sky behind a screen, with the screen on top.
class NightSkyLayer extends StatelessWidget {
  const NightSkyLayer({super.key, required this.child, this.quiet = false});
  final Widget child;
  final bool quiet;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: NightSkyPainter(quiet: quiet),
    isComplex: true,
    willChange: false,
    child: child,
  );
}
