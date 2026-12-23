// © 2026 G-SS CO.,LTD
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/brand.dart';
import '../spaces/particles.dart';
import '../spaces/depth.dart';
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
        break;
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
    // CR-051: light, vignette and washi grain on every Space.
    Depth.atmosphere(canvas, size, dark: theme.isDark);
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
    // CR-051: a paper-cut garden with depth. A pale sun behind the branch,
    // far violet hills, a mist band, then near matcha hills; the middle of
    // the screen stays clear for text.
    final sun = Offset(w * .8, h * .1);
    canvas.drawCircle(
      sun,
      w * .2,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFF4E4).withValues(alpha: .95),
            const Color(0xFFFFE3EC).withValues(alpha: .5),
            const Color(0xFFFFE3EC).withValues(alpha: 0),
          ],
          stops: const [0, .55, 1],
        ).createShader(Rect.fromCircle(center: sun, radius: w * .2)),
    );
    Depth.kasumi(
      canvas,
      bands: [
        Rect.fromLTWH(w * .52, h * .155, w * .56, h * .014),
        Rect.fromLTWH(w * .62, h * .174, w * .46, h * .014),
      ],
      fill: Colors.white.withValues(alpha: .42),
    );
    Depth.ridges(
      canvas,
      s,
      layers: const [Color(0xFFD3C6F4), Color(0xFFE6C8EC)],
      top: .73,
      bottom: .78,
      seed: 4,
    );
    Depth.kasumi(
      canvas,
      bands: [
        Rect.fromLTWH(-w * .08, h * .795, w * .5, h * .016),
        Rect.fromLTWH(w * .04, h * .816, w * .34, h * .016),
        Rect.fromLTWH(w * .62, h * .805, w * .5, h * .016),
      ],
      fill: Colors.white.withValues(alpha: .5),
    );
    Depth.ridges(
      canvas,
      s,
      layers: const [Color(0xFFC6E2CC), Color(0xFF9DCDAE)],
      top: .845,
      bottom: .905,
      seed: 9,
      rough: .7,
    );
    _cherryBranch(canvas, s);
  }

  /// CR-051: a sumi-brush branch from the top right, blossoms in small
  /// clusters at the twig ends as on a real tree, buds still closed.
  void _cherryBranch(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    const bark = Color(0xFF4E2F3C);
    final main = Path()
      ..moveTo(w * 1.03, h * .015)
      ..cubicTo(w * .9, h * .03, w * .78, h * .085, w * .58, h * .1);
    final twigs = [
      Path()
        ..moveTo(w * .82, h * .06)
        ..quadraticBezierTo(w * .77, h * .12, w * .7, h * .148),
      Path()
        ..moveTo(w * .68, h * .093)
        ..quadraticBezierTo(w * .63, h * .062, w * .56, h * .052),
      Path()
        ..moveTo(w * .94, h * .026)
        ..quadraticBezierTo(w * .92, h * .085, w * .87, h * .118),
    ];
    Depth.brush(canvas, main, w0: w * .03, w1: w * .006, ink: bark);
    for (final t in twigs) {
      Depth.brush(canvas, t, w0: w * .012, w1: w * .003, ink: bark);
    }
    final r = math.Random(34);
    // Clusters: three to four flowers on short stalks near each tip.
    final tips = <Offset>[
      for (final p in [main, ...twigs])
        for (final m in p.computeMetrics()) ...[
          m.getTangentForOffset(m.length)!.position,
          m.getTangentForOffset(m.length * .55)!.position,
        ],
    ];
    final stalk = Paint()
      ..color = const Color(0xFF7A4A55)
      ..strokeWidth = .9
      ..strokeCap = StrokeCap.round;
    for (final tip in tips) {
      final n = 2 + r.nextInt(3);
      for (var i = 0; i < n; i++) {
        final a = -math.pi / 2 + (r.nextDouble() - .5) * math.pi * 1.6;
        final at =
            tip + Offset.fromDirection(a, w * (.02 + r.nextDouble() * .02));
        canvas.drawLine(tip, at, stalk);
        if (r.nextDouble() < .22) {
          Depth.bud(canvas, at, w * .016, a + math.pi / 2);
        } else {
          Depth.blossom(
            canvas,
            at,
            w * (.024 + r.nextDouble() * .01),
            r.nextDouble() * math.pi,
            open: .85 + r.nextDouble() * .15,
          );
        }
      }
    }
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
