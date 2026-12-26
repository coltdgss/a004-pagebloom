// © 2026 G-SS CO.,LTD
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// What flies in a Space (A004-CR-032). Every shape is drawn in code: nothing
/// is downloaded and no image ships.
enum ParticleKind {
  none,
  petals, // Blossom Garden: cherry petals and young leaves on the wind
  clouds, // Dreamy Sky: pastel clouds drifting, small balloons rising
  stars, // Starry Galaxy: a star field coming towards you, shooting stars
  bubbles, // Ocean Bubbles: bubbles rising and wobbling
  fireflies, // Firefly Forest: glowing fireflies, a few golden leaves
  candy, // Candy Pop 3D: sweets, stars and hearts spinning in 3D
  neonRain, // Neon City: neon rain streaks
  stage, // K-pop Stage: sweeping stage lights and confetti
}

/// One frame's moving inputs. A [SpaceLayer] changes it on each tick and the
/// painter repaints from it, so no widget rebuilds while the scene moves.
class SpaceFrame extends ChangeNotifier {
  double t = 0; // seconds of scene time (already multiplied by mood pace)
  Offset tilt = Offset.zero; // -1..1, smoothed
  double scroll = 0; // pixels scrolled on this screen
  final List<Impulse> impulses = [];

  void tick() => notifyListeners();
}

/// A tap that pushes nearby particles away for about a second.
class Impulse {
  Impulse(this.at, this.t);
  final Offset at;
  final double t;
}

/// Paints the moving particles of a Space. Positions are a pure function of
/// time and a fixed seed, so a frame costs no allocation and a still frame
/// (t = 0) is the same in the app and in golden tests.
class SpaceParticlesPainter extends CustomPainter {
  SpaceParticlesPainter({
    required this.kind,
    required this.colors,
    required this.count,
    required this.frame,
    this.depth = true,
    this.near = true,
    this.front = false,
  }) : super(repaint: frame);

  final ParticleKind kind;

  /// Accent colours of the Space, first is the main one.
  final List<Color> colors;
  final int count;
  final SpaceFrame frame;

  /// Tilt and scroll move near particles more than far ones (3D feel).
  final bool depth;

  /// Big out-of-focus particles close to the eyes (off on the writing page).
  final bool near;

  /// Paint only the near particles, as a layer above the screen's content
  /// (petals drifting in front of the eyes). The layer behind leaves them out.
  final bool front;

  static double _h(int i, int salt) {
    // Cheap stable hash to 0..1.
    final x = math.sin(i * 12.9898 + salt * 78.233) * 43758.5453;
    return x - x.floorToDouble();
  }

  Offset _push(Offset p) {
    var out = p;
    for (final im in frame.impulses) {
      final age = frame.t - im.t;
      if (age < 0 || age > 1.2) continue;
      final d = p - im.at;
      final dist = d.distance;
      if (dist > 120 || dist == 0) continue;
      final k = (1 - dist / 120) * (1 - age / 1.2) * 60;
      out += d / dist * k;
    }
    return out;
  }

  Offset _parallax(double z) {
    if (!depth) return Offset.zero;
    return Offset(frame.tilt.dx * 22 * z, frame.tilt.dy * 16 * z) +
        Offset(0, -(frame.scroll * .12 * z) % 2000);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (kind == ParticleKind.none || count == 0 || size.isEmpty) return;
    switch (kind) {
      case ParticleKind.none:
        return;
      case ParticleKind.petals:
        _petals(canvas, size);
      case ParticleKind.clouds:
        _clouds(canvas, size);
      case ParticleKind.stars:
        _stars(canvas, size);
      case ParticleKind.bubbles:
        _bubbles(canvas, size);
      case ParticleKind.fireflies:
        _fireflies(canvas, size);
      case ParticleKind.candy:
        _candy(canvas, size);
      case ParticleKind.neonRain:
        _rain(canvas, size);
      case ParticleKind.stage:
        _stage(canvas, size);
    }
  }

  double _wrap(double v, double span) => ((v % span) + span) % span;

  /// A cherry petal, unit size (about 2 tall): narrow white base at the
  /// bottom, wide top with the notch that makes it a sakura petal.
  static final Path sakuraPetal = Path()
    ..moveTo(0, 1)
    ..cubicTo(.9, .55, .95, -.55, .34, -.92)
    ..quadraticBezierTo(.13, -1.02, 0, -.72)
    ..quadraticBezierTo(-.13, -1.02, -.34, -.92)
    ..cubicTo(-.95, -.55, -.9, .55, 0, 1)
    ..close();

  static const _sakuraEdge = [
    Color(0xFFFF8DB8),
    Color(0xFFFFA3C6),
    Color(0xFFF7709F),
  ];

  /// Paints for the front and the slightly darker back of a petal, built once
  /// per frame in unit space so no petal allocates.
  static List<Paint> _sakuraPaints(Color edge, {required bool back}) {
    final tip = back ? Color.lerp(edge, const Color(0xFFD9467E), .22)! : edge;
    return [
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment(0, 1),
          end: Alignment(0, -1),
          colors: [Color(0xFFFFFBFD), Color(0xFFFFE6EF), Color(0x00000000)],
          stops: [0, .45, 1],
        ).createShader(const Rect.fromLTRB(-1, -1, 1, 1)),
      Paint()..color = tip,
    ];
  }

  void _petals(Canvas canvas, Size s) {
    final t = frame.t;
    // Three depths: far petals small and soft, mid petals sharp, and when
    // [near] a few big blurred petals drifting right in front of the eyes.
    final nearN = near ? (count >= 30 ? 3 : (count >= 14 ? 2 : 0)) : 0;
    final fronts = [for (final c in _sakuraEdge) _sakuraPaints(c, back: false)];
    final backs = [for (final c in _sakuraEdge) _sakuraPaints(c, back: true)];
    final vein = Paint()
      ..color = const Color(0x66FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .05;
    final shade = Paint();
    for (var i = front ? 0 : nearN; i < (front ? nearN : count); i++) {
      final isNear = i < nearN;
      final z = isNear ? 1.6 + _h(i, 1) * .5 : .25 + _h(i, 1) * .75;
      final r = isNear ? 20 + 10 * _h(i, 7) : 3.6 + 6.8 * z;
      final speed = isNear ? 58 + 20 * _h(i, 2) : 14 + 30 * z;
      final span = s.height + r * 4;
      final y = _wrap(_h(i, 2) * span + t * speed, span) - r * 2;
      final sway = math.sin(t * (.55 + .4 * _h(i, 8)) + i * 1.7);
      final x =
          _wrap(
            _h(i, 3) * s.width + t * speed * .32 + sway * (14 + 16 * z),
            s.width + r * 4,
          ) -
          r * 2;
      final p = isNear ? Offset(x, y) : _push(Offset(x, y) + _parallax(z));
      // Tumble: the petal turns about its long axis (width goes through 0
      // and shows its back) while it slowly spins in the screen plane.
      final flip = math.cos(t * (1.1 + .9 * _h(i, 5)) + i * 2.3);
      final pitch = .72 + .28 * math.cos(t * (.8 + .5 * _h(i, 9)) + i);
      final k = i % _sakuraEdge.length;
      final paints = flip >= 0 ? fronts[k] : backs[k];
      final alpha = isNear ? .62 : .66 + .32 * math.min(1, z);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(sway * .9 + t * (.25 + .35 * _h(i, 6)) + i);
      final sx = r * math.max(.12, flip.abs()), sy = r * pitch;
      canvas.scale(sx, sy);
      if (isNear) {
        // Out of focus, right in front of the eyes: a blurred layer. At most
        // three of these, so the cost stays small.
        canvas.saveLayer(
          const Rect.fromLTRB(-1.8, -1.8, 1.8, 1.8),
          Paint()
            ..color = Color.fromRGBO(0, 0, 0, alpha)
            // The layer is in petal units, so divide by the scale to blur
            // about 2 screen pixels whichever way the petal is turned.
            ..imageFilter = ui.ImageFilter.blur(
              sigmaX: 2.2 / sx,
              sigmaY: 2.2 / sy,
            ),
        );
      } else {
        canvas.save();
      }
      final a = isNear ? 1.0 : alpha;
      // Paint alpha also fades the gradient shader, so no layer is needed.
      paints[1].color = paints[1].color.withValues(alpha: a);
      paints[0].color = Color.fromRGBO(0, 0, 0, a);
      if (!isNear && z > .55) {
        shade.color = Color.fromRGBO(184, 87, 126, .16 * a);
        canvas.drawPath(sakuraPetal.shift(const Offset(.1, .12)), shade);
      }
      canvas.drawPath(sakuraPetal, paints[1]);
      canvas.drawPath(sakuraPetal, paints[0]);
      if (!isNear && z > .5) {
        canvas.drawLine(const Offset(0, .9), const Offset(0, -.6), vein);
      }
      canvas.restore();
      canvas.restore();
    }
  }

  void _clouds(Canvas canvas, Size s) {
    final t = frame.t;
    final n = math.max(3, count ~/ 6);
    for (var i = 0; i < n; i++) {
      final z = .3 + _h(i, 1) * .7;
      final w = s.width * (.28 + .22 * z);
      final x =
          _wrap(_h(i, 2) * s.width + t * (6 + 10 * z), s.width + w * 2) - w;
      final y = s.height * (.04 + .8 * _h(i, 3));
      final c = _push(Offset(x, y) + _parallax(z));
      final paint = Paint()
        ..color = Color.lerp(
          Colors.white,
          colors[i % colors.length],
          .25,
        )!.withValues(alpha: .6 + .3 * z)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3 * (1.2 - z));
      for (var k = 0; k < 4; k++) {
        canvas.drawCircle(
          c + Offset((k - 1.5) * w * .22, (k.isOdd ? -1 : 0) * w * .08),
          w * (.16 + .05 * (k % 2)),
          paint,
        );
      }
    }
    // Small balloons rising slowly.
    final b = math.max(1, count ~/ 20);
    for (var i = 0; i < b; i++) {
      final y =
          s.height - _wrap(_h(i, 7) * s.height + t * 14, s.height + 60) + 30;
      final x = s.width * (.15 + .7 * _h(i, 8)) + math.sin(t * .7 + i) * 10;
      final p = _push(Offset(x, y) + _parallax(.8));
      final col = colors[(i + 1) % colors.length];
      canvas.drawLine(
        p + const Offset(0, 9),
        p + const Offset(0, 24),
        Paint()
          ..color = col.withValues(alpha: .6)
          ..strokeWidth = 1,
      );
      canvas.drawOval(
        Rect.fromCenter(center: p, width: 14, height: 18),
        Paint()..color = col.withValues(alpha: .85),
      );
      canvas.drawCircle(
        p + const Offset(-3, -4),
        2,
        Paint()..color = Colors.white.withValues(alpha: .7),
      );
    }
  }

  void _stars(Canvas canvas, Size s) {
    final t = frame.t;
    final c = s.center(Offset.zero) + _parallax(1) * .6;
    final k = s.shortestSide * .5;
    for (var i = 0; i < count; i++) {
      // Each star travels from far (z=1) to near (z=0.08), then starts over.
      final z = 1 - _wrap(_h(i, 1) + t * .035, .92);
      final dir = Offset(_h(i, 2) * 2 - 1, _h(i, 3) * 2 - 1);
      final p = _push(c + dir * k / (z * 2.4));
      if (p.dx < -8 || p.dy < -8 || p.dx > s.width + 8 || p.dy > s.height + 8) {
        continue;
      }
      final twinkle = .55 + .45 * math.sin(t * 3 + i * 1.7);
      final r = (.5 + 1.6 * (1 - z)) * (.8 + .4 * twinkle);
      canvas.drawCircle(
        p,
        r,
        Paint()
          ..color = Color.lerp(
            Colors.white,
            colors[i % colors.length],
            .3,
          )!.withValues(alpha: (.35 + .6 * (1 - z)) * twinkle),
      );
    }
    // A shooting star every ~7 s.
    final phase = _wrap(t, 7);
    if (phase < 1) {
      final cycle = (t / 7).floor();
      final start = Offset(
        s.width * (.2 + .6 * _h(cycle, 9)),
        s.height * (.05 + .25 * _h(cycle, 10)),
      );
      final head = start + Offset(phase * 160, phase * 70);
      canvas.drawLine(
        head - const Offset(44, 19),
        head,
        Paint()
          ..shader = LinearGradient(
            colors: [Colors.white.withValues(alpha: 0), Colors.white],
          ).createShader(Rect.fromPoints(head - const Offset(44, 19), head))
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _bubbles(Canvas canvas, Size s) {
    final t = frame.t;
    for (var i = 0; i < count; i++) {
      final z = .3 + _h(i, 1) * .7;
      final r = 3 + 9 * z * _h(i, 2) + 2;
      final y =
          s.height -
          _wrap(_h(i, 3) * s.height + t * (14 + 30 * z), s.height + 40) +
          20;
      final x = _h(i, 4) * s.width + math.sin(t * 1.3 + i) * 8 * z;
      final p = _push(Offset(x, y) + _parallax(z));
      canvas.drawCircle(
        p,
        r,
        Paint()
          ..color = Colors.white.withValues(alpha: .18 + .25 * z)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      canvas.drawCircle(
        p,
        r,
        Paint()..color = colors[0].withValues(alpha: .08 + .1 * z),
      );
      canvas.drawCircle(
        p + Offset(-r * .35, -r * .35),
        r * .22,
        Paint()..color = Colors.white.withValues(alpha: .6),
      );
    }
  }

  void _fireflies(Canvas canvas, Size s) {
    final t = frame.t;
    final flies = (count * .75).round();
    for (var i = 0; i < flies; i++) {
      final z = .3 + _h(i, 1) * .7;
      final x =
          s.width * _h(i, 2) +
          math.sin(t * .5 + i) * 30 +
          math.sin(t * 1.3 + i * 2) * 12;
      final y =
          s.height * (.15 + .8 * _h(i, 3)) + math.cos(t * .4 + i * 1.3) * 26;
      final p = _push(Offset(x, y) + _parallax(z));
      final glow = .25 + .75 * math.pow(math.sin(t * 1.6 + i * 2.1).abs(), 3);
      canvas.drawCircle(
        p,
        7 * z + 2,
        Paint()
          ..color = colors[0].withValues(alpha: .35 * glow)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawCircle(
        p,
        1.6 * z + .6,
        Paint()..color = const Color(0xFFFFF7C2).withValues(alpha: glow),
      );
    }
    for (var i = flies; i < count; i++) {
      final z = .4 + _h(i, 1) * .6;
      final y = _wrap(_h(i, 2) * s.height + t * 20, s.height + 30) - 15;
      final x = _h(i, 3) * s.width + math.sin(t + i) * 22;
      final p = _push(Offset(x, y) + _parallax(z));
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(math.sin(t * 1.2 + i) * 1.2);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: 9 * z + 3,
          height: 4 * z + 2,
        ),
        Paint()..color = const Color(0xFFE3A33B).withValues(alpha: .7),
      );
      canvas.restore();
    }
  }

  void _candy(Canvas canvas, Size s) {
    final t = frame.t;
    for (var i = 0; i < count ~/ 2 + 1; i++) {
      final z = .35 + _h(i, 1) * .65;
      final r = (6 + 10 * z);
      final y =
          s.height -
          _wrap(_h(i, 2) * s.height + t * (8 + 14 * z), s.height + 60) +
          30;
      final x = _h(i, 3) * s.width + math.sin(t * .6 + i) * 14;
      final p = _push(Offset(x, y) + _parallax(z));
      final spin = math.cos(t * (1 + _h(i, 4)) + i); // -1..1, 3D turn
      final col = colors[i % colors.length];
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.scale(.25 + .75 * spin.abs(), 1);
      final shade = RadialGradient(
        center: const Alignment(-.4, -.5),
        colors: [
          Color.lerp(col, Colors.white, .65)!,
          col,
          Color.lerp(col, Colors.black, .25)!,
        ],
        stops: const [0, .55, 1],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: r));
      final paint = Paint()..shader = shade;
      switch (i % 3) {
        case 0: // wrapped sweet
          canvas.drawCircle(Offset.zero, r * .7, paint);
          for (final d in [-1.0, 1.0]) {
            canvas.drawPath(
              Path()
                ..moveTo(d * r * .6, 0)
                ..lineTo(d * r * 1.15, -r * .45)
                ..lineTo(d * r * 1.15, r * .45)
                ..close(),
              paint,
            );
          }
        case 1: // star
          canvas.drawPath(_star(r, 5, .45), paint);
        default: // heart
          canvas.drawPath(_heart(r * 1.3), paint);
      }
      canvas.restore();
    }
  }

  void _rain(Canvas canvas, Size s) {
    final t = frame.t;
    for (var i = 0; i < count; i++) {
      final z = .3 + _h(i, 1) * .7;
      final len = 10 + 22 * z;
      final y =
          _wrap(_h(i, 2) * s.height + t * (160 + 220 * z), s.height + len) -
          len;
      final x = _h(i, 3) * s.width;
      final p = _push(Offset(x, y) + _parallax(z));
      final col = colors[i % colors.length];
      canvas.drawLine(
        p,
        p + Offset(-len * .12, len),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              col.withValues(alpha: 0),
              col.withValues(alpha: .5 + .4 * z),
            ],
          ).createShader(Rect.fromPoints(p, p + Offset(1, len)))
          ..strokeWidth = .8 + 1.2 * z
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _stage(Canvas canvas, Size s) {
    final t = frame.t;
    // Three sweeping beams from the top.
    for (var b = 0; b < 3; b++) {
      final origin = Offset(s.width * (.2 + .3 * b), -10) + _parallax(.4);
      final a = math.sin(t * .6 + b * 2.1) * .55;
      final len = s.height * .95;
      final dir = Offset(math.sin(a), math.cos(a));
      final side = Offset(dir.dy, -dir.dx) * (len * .16);
      final end = origin + dir * len;
      final beam = Path()
        ..moveTo(origin.dx, origin.dy)
        ..lineTo(end.dx + side.dx, end.dy + side.dy)
        ..lineTo(end.dx - side.dx, end.dy - side.dy)
        ..close();
      canvas.drawPath(
        beam,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              colors[b % colors.length].withValues(alpha: .28),
              colors[b % colors.length].withValues(alpha: 0),
            ],
          ).createShader(Rect.fromPoints(origin, end)),
      );
    }
    // Confetti.
    for (var i = 0; i < count; i++) {
      final z = .35 + _h(i, 1) * .65;
      final y =
          _wrap(_h(i, 2) * s.height + t * (30 + 40 * z), s.height + 20) - 10;
      final x = _h(i, 3) * s.width + math.sin(t * 2 + i) * 10;
      final p = _push(Offset(x, y) + _parallax(z));
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(t * 3 + i);
      canvas.scale(math.cos(t * 4 + i), 1);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset.zero,
          width: 6 * z + 2,
          height: 3 * z + 1.5,
        ),
        Paint()..color = colors[i % colors.length].withValues(alpha: .85),
      );
      canvas.restore();
    }
    // A row of glowing light sticks along the bottom, bobbing to a beat.
    final sticks = 9;
    for (var i = 0; i < sticks; i++) {
      final x = s.width * (i + .5) / sticks;
      final bob = math.sin(t * 4 + i * .9) * 5;
      final top = Offset(x, s.height - 34 + bob);
      canvas.drawCircle(
        top,
        7,
        Paint()
          ..color = colors[i % colors.length].withValues(alpha: .55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawLine(
        top,
        top + const Offset(0, 18),
        Paint()
          ..color = Colors.white.withValues(alpha: .35)
          ..strokeWidth = 2,
      );
    }
  }

  static Path _star(double r, int points, double inner) {
    final p = Path();
    for (var i = 0; i < points * 2; i++) {
      final rad = i.isEven ? r : r * inner;
      final a = -math.pi / 2 + i * math.pi / points;
      final pt = Offset(math.cos(a), math.sin(a)) * rad;
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    return p..close();
  }

  static Path _heart(double w) {
    final h = w * .9;
    return Path()
      ..moveTo(0, h * .45)
      ..cubicTo(-w * .95, -h * .05, -w * .4, -h * .75, 0, -h * .25)
      ..cubicTo(w * .4, -h * .75, w * .95, -h * .05, 0, h * .45)
      ..close();
  }

  /// One small shape of [kind] for the save burst (CR-031 bloom, per Space).
  static void drawOne(
    Canvas canvas,
    ParticleKind kind,
    Offset at,
    double r,
    Color color,
    double turn,
  ) {
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(turn);
    final paint = Paint()..color = color;
    switch (kind) {
      case ParticleKind.stars:
      case ParticleKind.stage:
        canvas.drawPath(_star(r, 5, .45), paint);
      case ParticleKind.bubbles:
        canvas.drawCircle(
          Offset.zero,
          r * .8,
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      case ParticleKind.candy:
        canvas.drawPath(_heart(r * 1.2), paint);
      case ParticleKind.fireflies:
        canvas.drawCircle(
          Offset.zero,
          r * .9,
          Paint()
            ..color = color
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
        );
        canvas.drawCircle(Offset.zero, r * .35, Paint()..color = Colors.white);
      case ParticleKind.neonRain:
        canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: r * .4, height: r * 1.8),
          paint,
        );
      case ParticleKind.clouds:
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: r * 1.3, height: r * 1.6),
          paint,
        );
      case ParticleKind.petals:
        canvas.save();
        canvas.scale(r, r);
        canvas.drawPath(sakuraPetal, paint);
        canvas.drawPath(sakuraPetal, _sakuraPaints(color, back: false)[0]);
        canvas.restore();
      case ParticleKind.none:
        canvas.drawPath(
          Path()
            ..moveTo(0, -r)
            ..quadraticBezierTo(r * .9, -r * .2, 0, r)
            ..quadraticBezierTo(-r * .9, -r * .2, 0, -r)
            ..close(),
          paint,
        );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(SpaceParticlesPainter old) =>
      old.kind != kind ||
      old.count != count ||
      old.frame != frame ||
      old.depth != depth ||
      old.near != near ||
      old.front != front;
}
