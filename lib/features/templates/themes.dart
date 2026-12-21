// © 2026 G-SS CO.,LTD
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/brand.dart';
import '../spaces/particles.dart';
import '../spaces/scenery.dart';

/// App themes (CR-010, A004-DEC-11), grown into Spaces by A004-CR-032
/// (A004-DEC-29): each one also has moving particles and depth, drawn by
/// SpaceLayer. Picked in SCR-13 Appearance and stored in TBL-07 key `theme` as
/// [id]. Classic is the default. Every theme keeps text at
/// 4.5:1 or more on [surface] and on [background].
enum PagebloomTheme {
  classic(
    id: 'classic',
    background: Brand.paper,
    gradient: [Brand.paper, Brand.paper],
    surface: Colors.white,
    ink: Brand.navy,
    inkOnBackground: Brand.navy,
    accent: Brand.violet,
    accent2: Brand.mint,
    spark: Brand.violet,
    particles: ParticleKind.none,
  ),
  // CR-032: Fairyland became Blossom Garden (same id, so a saved pick moves on).
  fairyland(
    id: 'fairyland',
    background: Color(0xFFF3E9FF),
    gradient: [Color(0xFFD9C8FF), Color(0xFFF6DDF4), Color(0xFFFFE9D2)],
    surface: Color(0xFFFFFBF4),
    ink: Color(0xFF3B2459),
    inkOnBackground: Color(0xFF3B2459),
    accent: Color(0xFFB065E8),
    accent2: Color(0xFF5BC79A),
    spark: Color(0xFFFF9FC4),
    particles: ParticleKind.petals,
  ),
  sky(
    id: 'sky',
    background: Color(0xFFEAF1FF),
    gradient: [Color(0xFFC4DCFF), Color(0xFFF2E3FF), Color(0xFFFFE7EE)],
    surface: Color(0xFFFDFBFF),
    ink: Color(0xFF24305E),
    inkOnBackground: Color(0xFF24305E),
    accent: Color(0xFF5B7BEA),
    accent2: Color(0xFFFF9EC7),
    spark: Color(0xFFFFD27A),
    particles: ParticleKind.clouds,
  ),
  galaxy(
    id: 'galaxy',
    background: Color(0xFF080A1F),
    gradient: [Color(0xFF080A1F), Color(0xFF1B1446), Color(0xFF3A1650)],
    surface: Color(0xFF141A3D),
    ink: Color(0xFFEEF0FF),
    inkOnBackground: Color(0xFFEEF0FF),
    accent: Color(0xFFB69CFF),
    accent2: Color(0xFF6FE3FF),
    spark: Color(0xFFFFE6A8),
    particles: ParticleKind.stars,
  ),
  ocean(
    id: 'ocean',
    background: Color(0xFF0B3A5C),
    gradient: [Color(0xFF0E6A8C), Color(0xFF0B3A5C), Color(0xFF082640)],
    surface: Color(0xFF0F3550),
    ink: Color(0xFFE9FBFF),
    inkOnBackground: Color(0xFFE9FBFF),
    accent: Color(0xFF5FE0E6),
    accent2: Color(0xFFFFC66B),
    spark: Color(0xFF9FEFFF),
    particles: ParticleKind.bubbles,
  ),
  firefly(
    id: 'firefly',
    background: Color(0xFF0F1F17),
    gradient: [Color(0xFF1B2E3A), Color(0xFF13261C), Color(0xFF0B1810)],
    surface: Color(0xFF18291F),
    ink: Color(0xFFF1F7EC),
    inkOnBackground: Color(0xFFF1F7EC),
    accent: Color(0xFFF6D55C),
    accent2: Color(0xFF8FD18A),
    spark: Color(0xFFF6D55C),
    particles: ParticleKind.fireflies,
  ),
  candy(
    id: 'candy',
    background: Color(0xFFFFF0F6),
    gradient: [Color(0xFFFFD6EC), Color(0xFFFFF0D9), Color(0xFFD9F5FF)],
    surface: Colors.white,
    ink: Color(0xFF4A1D3F),
    inkOnBackground: Color(0xFF4A1D3F),
    accent: Color(0xFFE0458A),
    accent2: Color(0xFF39C6E6),
    spark: Color(0xFFFFB13B),
    particles: ParticleKind.candy,
  ),
  // CR-032: Futuristic became Neon City.
  futuristic(
    id: 'futuristic',
    background: Color(0xFF070B1E),
    gradient: [Color(0xFF070B1E), Color(0xFF1A0F45), Color(0xFF2B0B4A)],
    surface: Color(0xFF121A3A),
    ink: Color(0xFFE8F7FF),
    inkOnBackground: Color(0xFFE8F7FF),
    accent: Color(0xFF29E7FF),
    accent2: Color(0xFFFF3DCB),
    spark: Color(0xFF29E7FF),
    particles: ParticleKind.neonRain,
  ),
  // CR-032: K-pop pink became K-pop Stage (a generic style, no real group).
  kpop(
    id: 'kpop',
    background: Color(0xFF0E0B10),
    gradient: [Color(0xFF0E0B10), Color(0xFF1C0D17)],
    surface: Color(0xFF1E1620),
    ink: Color(0xFFFFF1F7),
    inkOnBackground: Color(0xFFFFF1F7),
    accent: Color(0xFFFF5FA8),
    accent2: Color(0xFFFFC2DA),
    spark: Colors.white,
    particles: ParticleKind.stage,
  );

  const PagebloomTheme({
    required this.id,
    required this.background,
    required this.gradient,
    required this.surface,
    required this.ink,
    required this.inkOnBackground,
    required this.accent,
    required this.accent2,
    required this.spark,
    required this.particles,
  });

  final String id;
  final Color background;
  final List<Color> gradient;
  final Color surface;
  final Color ink;
  final Color inkOnBackground;
  final Color accent;
  final Color accent2;

  /// Third colour of the Space's particles (CR-032).
  final Color spark;

  /// What flies in this Space (CR-032); none for Classic.
  final ParticleKind particles;

  /// Colours handed to the particle painter, main one first.
  List<Color> get sparks => [spark, accent, accent2];

  /// Free for everyone; the others open with one rewarded ad, the Spaces
  /// pack, or a 30-day streak (Candy Pop), never for users under 13.
  bool get free => switch (this) {
    classic || fairyland || sky || galaxy => true,
    _ => false,
  };

  bool get isDark => background.computeLuminance() < .2;

  static PagebloomTheme fromId(String? id) =>
      values.firstWhere((t) => t.id == id, orElse: () => classic);
}

/// Paints a theme's decorative backdrop behind the screen content. Purely
/// decorative: it is excluded from semantics and never covers controls (the
/// busy art sits in the top band and the bottom 22%).
class ThemeBackdropPainter extends CustomPainter {
  const ThemeBackdropPainter(this.theme);
  final PagebloomTheme theme;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: theme.gradient,
        ).createShader(rect),
    );
    switch (theme) {
      case PagebloomTheme.classic:
        return;
      case PagebloomTheme.futuristic:
        _futuristic(canvas, size);
      case PagebloomTheme.fairyland:
        _fairyland(canvas, size);
      case PagebloomTheme.kpop:
        _kpop(canvas, size);
      case PagebloomTheme.sky:
      case PagebloomTheme.galaxy:
      case PagebloomTheme.ocean:
      case PagebloomTheme.firefly:
      case PagebloomTheme.candy:
        SpaceScenery.paint(theme, canvas, size);
    }
  }

  // Seeded positions so goldens and the app draw the same scene.
  static Iterable<Offset> _scatter(Size s, int n, int seed, double maxY) sync* {
    final r = math.Random(seed);
    for (var i = 0; i < n; i++) {
      yield Offset(r.nextDouble() * s.width, r.nextDouble() * s.height * maxY);
    }
  }

  static Path _star(Offset c, double r, [int points = 4, double inner = .38]) {
    final p = Path();
    for (var i = 0; i < points * 2; i++) {
      final rad = i.isEven ? r : r * inner;
      final a = -math.pi / 2 + i * math.pi / points;
      final pt = c + Offset(math.cos(a), math.sin(a)) * rad;
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    return p..close();
  }

  static Path _heart(Offset c, double w) {
    final h = w * .9;
    return Path()
      ..moveTo(c.dx, c.dy + h * .45)
      ..cubicTo(
        c.dx - w * .95,
        c.dy - h * .05,
        c.dx - w * .4,
        c.dy - h * .75,
        c.dx,
        c.dy - h * .25,
      )
      ..cubicTo(
        c.dx + w * .4,
        c.dy - h * .75,
        c.dx + w * .95,
        c.dy - h * .05,
        c.dx,
        c.dy + h * .45,
      )
      ..close();
  }

  void _futuristic(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    // Stars.
    for (final o in _scatter(s, 40, 7, .7)) {
      canvas.drawCircle(
        o,
        .9,
        Paint()..color = Colors.white.withValues(alpha: .7),
      );
    }
    // Glowing planet with a ring.
    final pc = Offset(w * .82, h * .11);
    canvas.drawCircle(
      pc,
      w * .2,
      Paint()
        ..color = theme.accent2.withValues(alpha: .35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
    final planet = Rect.fromCircle(center: pc, radius: w * .1);
    canvas.drawCircle(
      pc,
      w * .1,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFF3DCB), Color(0xFF6A3DFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(planet),
    );
    canvas.save();
    canvas.translate(pc.dx, pc.dy);
    canvas.rotate(-.35);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: w * .34, height: w * .07),
      Paint()
        ..color = theme.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.restore();
    // Perspective neon grid in the bottom band.
    final top = h * .8;
    final horizon = Offset(w / 2, top);
    final grid = Paint()
      ..color = theme.accent.withValues(alpha: .55)
      ..strokeWidth = 1.2;
    final glow = Paint()
      ..color = theme.accent.withValues(alpha: .35)
      ..strokeWidth = 4
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawLine(Offset(0, top), Offset(w, top), glow);
    canvas.drawLine(Offset(0, top), Offset(w, top), grid);
    for (var i = -6; i <= 6; i++) {
      canvas.drawLine(horizon, Offset(w / 2 + i * w * .22, h), grid);
    }
    for (var i = 1; i <= 6; i++) {
      final y = top + (h - top) * math.pow(i / 6, 1.8);
      canvas.drawLine(Offset(0, y), Offset(w, y), grid);
    }
    // HUD corner brackets.
    final hud = Paint()
      ..color = theme.accent.withValues(alpha: .8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    const m = 8.0, l = 14.0;
    canvas.drawPath(
      Path()
        ..moveTo(m, m + l)
        ..lineTo(m, m)
        ..lineTo(m + l, m)
        ..moveTo(w - m - l, h - m)
        ..lineTo(w - m, h - m)
        ..lineTo(w - m, h - m - l),
      hud,
    );
  }

  void _fairyland(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    // CR-034: no moon any more; it sat behind the greeting and the status
    // bar. The cherry branch now carries the top of the scene.
    // Sparkles.
    final r = math.Random(11);
    for (final o in _scatter(s, 22, 3, .75)) {
      final size = 2.5 + r.nextDouble() * 4.5;
      canvas.drawPath(
        _star(o, size),
        Paint()
          ..color = (r.nextBool() ? Colors.white : const Color(0xFFFFE08A)),
      );
    }
    // Rolling hills.
    final hill = Path()
      ..moveTo(0, h * .86)
      ..quadraticBezierTo(w * .3, h * .78, w * .6, h * .85)
      ..quadraticBezierTo(w * .85, h * .9, w, h * .82)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hill, Paint()..color = const Color(0xFFB9E4C9));
    canvas.drawPath(
      Path()
        ..moveTo(0, h * .93)
        ..quadraticBezierTo(w * .5, h * .86, w, h * .94)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      Paint()..color = const Color(0xFF8FD3AE),
    );
    // Toadstools.
    void mushroom(Offset base, double sz, Color cap) {
      final stem = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: base - Offset(0, sz * .35),
          width: sz * .4,
          height: sz * .7,
        ),
        Radius.circular(sz * .15),
      );
      canvas.drawRRect(stem, Paint()..color = const Color(0xFFFFF6E6));
      final capRect = Rect.fromCenter(
        center: base - Offset(0, sz * .72),
        width: sz * 1.3,
        height: sz * .9,
      );
      final capPath = Path()
        ..addArc(capRect, math.pi, math.pi)
        ..close();
      canvas.drawPath(capPath, Paint()..color = cap);
      for (final d in [
        const Offset(-.3, -.85),
        const Offset(.18, -.98),
        const Offset(.38, -.78),
      ]) {
        canvas.drawCircle(
          base + d * sz,
          sz * .08,
          Paint()..color = Colors.white,
        );
      }
    }

    mushroom(Offset(w * .12, h * .965), w * .11, const Color(0xFFF0517E));
    mushroom(Offset(w * .22, h * .975), w * .07, const Color(0xFFB065E8));
    mushroom(Offset(w * .88, h * .955), w * .09, const Color(0xFFF08C29));
    // CR-034: a flowering cherry branch reaching in from the top right; the
    // falling petals of the Space come from it.
    _cherryBranch(canvas, s);
  }

  void _cherryBranch(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final bark = Paint()
      ..color = const Color(0xFF6B4250)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final main = Path()
      ..moveTo(w * 1.02, h * .02)
      ..cubicTo(w * .86, h * .03, w * .74, h * .09, w * .52, h * .1);
    final twigs = [
      Path()
        ..moveTo(w * .8, h * .055)
        ..quadraticBezierTo(w * .74, h * .13, w * .66, h * .16),
      Path()
        ..moveTo(w * .66, h * .09)
        ..quadraticBezierTo(w * .6, h * .05, w * .54, h * .035),
      Path()
        ..moveTo(w * .93, h * .03)
        ..quadraticBezierTo(w * .9, h * .1, w * .84, h * .13),
    ];
    canvas.drawPath(main, bark..strokeWidth = w * .016);
    for (final t in twigs) {
      canvas.drawPath(t, bark..strokeWidth = w * .008);
    }
    // Blossoms: five notched petals, white heart, a few buds.
    final r = math.Random(34);
    final spots = <Offset>[];
    for (final p in [main, ...twigs]) {
      for (final m in p.computeMetrics()) {
        for (var d = m.length * .18; d < m.length; d += w * .05) {
          spots.add(m.getTangentForOffset(d)!.position);
        }
        spots.add(m.getTangentForOffset(m.length)!.position);
      }
    }
    for (final c in spots) {
      final size = w * (.022 + r.nextDouble() * .014);
      final at =
          c + Offset((r.nextDouble() - .5) * 8, (r.nextDouble() - .2) * 8);
      if (r.nextDouble() < .2) {
        canvas.drawCircle(
          at,
          size * .45,
          Paint()..color = const Color(0xFFEF7FA8),
        );
        continue;
      }
      _blossom(canvas, at, size, r.nextDouble() * math.pi);
    }
  }

  static void _blossom(Canvas canvas, Offset c, double size, double turn) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(turn);
    final fill = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0xFFFFF7FA), Color(0xFFFFC2D8), Color(0xFFFF8DB8)],
        stops: [0, .4, 1],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: size));
    for (var k = 0; k < 5; k++) {
      canvas.save();
      canvas.rotate(k * math.pi * 2 / 5);
      canvas.translate(0, -size * .5);
      canvas.scale(size * .5, size * .5);
      canvas.drawPath(SpaceParticlesPainter.sakuraPetal, fill);
      canvas.restore();
    }
    canvas.drawCircle(
      Offset.zero,
      size * .18,
      Paint()..color = const Color(0xFFFFF4C2),
    );
    final stamen = Paint()..color = const Color(0xFFE0558A);
    for (var k = 0; k < 5; k++) {
      final a = k * math.pi * 2 / 5 + .6;
      canvas.drawCircle(
        Offset(math.cos(a), math.sin(a)) * size * .3,
        size * .05,
        stamen,
      );
    }
    canvas.restore();
  }

  void _kpop(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    // Pink and black checker band at the bottom.
    final cell = w / 12;
    final top = h - cell * 2;
    for (var row = 0; row < 2; row++) {
      for (var col = 0; col < 12; col++) {
        if ((row + col).isEven) {
          canvas.drawRect(
            Rect.fromLTWH(col * cell, top + row * cell, cell, cell),
            Paint()..color = theme.accent,
          );
        }
      }
    }
    // Diagonal pink stripe with hearts across the top-right.
    canvas.save();
    canvas.translate(w * .78, h * .06);
    canvas.rotate(.5);
    canvas.drawRect(
      Rect.fromCenter(center: Offset.zero, width: w * .9, height: 18),
      Paint()..color = theme.accent,
    );
    for (var i = -4; i <= 4; i++) {
      canvas.drawPath(
        _heart(Offset(i * w * .1, 1), 9),
        Paint()..color = const Color(0xFF0E0B10),
      );
    }
    canvas.restore();
    // Floating hearts and sparkles.
    final r = math.Random(5);
    for (final o in _scatter(s, 12, 9, .72)) {
      final big = r.nextDouble() < .35;
      final c = r.nextBool() ? theme.accent : theme.accent2;
      if (r.nextBool()) {
        canvas.drawPath(
          _heart(o, big ? 16 : 9),
          Paint()..color = c.withValues(alpha: .85),
        );
      } else {
        canvas.drawPath(
          _star(o, big ? 9 : 5),
          Paint()..color = Colors.white.withValues(alpha: .9),
        );
      }
    }
    // Ribbon bow in the top-left.
    final bc = Offset(w * .13, h * .07);
    final bow = Paint()..color = theme.accent;
    final edge = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    for (final dir in [-1.0, 1.0]) {
      final wing = Path()
        ..moveTo(bc.dx, bc.dy)
        ..quadraticBezierTo(
          bc.dx + dir * 26,
          bc.dy - 22,
          bc.dx + dir * 24,
          bc.dy,
        )
        ..quadraticBezierTo(bc.dx + dir * 26, bc.dy + 20, bc.dx, bc.dy)
        ..close();
      canvas.drawPath(wing, bow);
      canvas.drawPath(wing, edge);
      final tail = Path()
        ..moveTo(bc.dx, bc.dy)
        ..lineTo(bc.dx + dir * 14, bc.dy + 26)
        ..lineTo(bc.dx + dir * 6, bc.dy + 24)
        ..close();
      canvas.drawPath(tail, bow);
      canvas.drawPath(tail, edge);
    }
    canvas.drawCircle(bc, 5, bow);
    canvas.drawCircle(bc, 5, edge);
  }

  @override
  bool shouldRepaint(ThemeBackdropPainter old) => old.theme != theme;
}

/// Full-screen backdrop for a theme; decorative, so excluded from semantics.
class ThemeBackdrop extends StatelessWidget {
  const ThemeBackdrop({super.key, required this.theme, required this.child});
  final PagebloomTheme theme;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      ExcludeSemantics(
        child: CustomPaint(painter: ThemeBackdropPainter(theme)),
      ),
      child,
    ],
  );
}
