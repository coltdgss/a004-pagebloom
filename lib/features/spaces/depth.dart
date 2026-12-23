// © 2026 G-SS CO.,LTD
// A004-CR-051 (Owner 23/12): a background with real depth, and decoration
// made with a craftsperson's care. The look follows Japanese paper craft:
// layered paper cut-outs (kirie) that cast soft shadows on the layer behind,
// mist bands (kasumi) that set distance, a washi grain, light from the top
// left, and restraint: the middle of the screen, where text sits, stays calm.
// Everything is drawn in code once per scene; nothing moves here.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show PointMode;

import 'package:material_ui/material_ui.dart';

/// Shared depth tools for the Space backdrops.
abstract final class Depth {
  /// Light from the top left, a soft vignette and a washi grain: the three
  /// things that turn a flat colour into a surface. [dark] themes get a
  /// lighter touch so text contrast holds.
  static void atmosphere(Canvas c, Size s, {required bool dark, int seed = 7}) {
    final rect = Offset.zero & s;
    final d = math.sqrt(s.width * s.width + s.height * s.height);
    // Key light.
    c.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.9, -1),
          radius: 1.1,
          colors: [
            Colors.white.withValues(alpha: dark ? .06 : .32),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(rect),
    );
    // Vignette: the edges fall away, the middle comes forward.
    c.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          radius: d / math.max(s.width, s.height) * .62,
          colors: [
            Colors.black.withValues(alpha: 0),
            Colors.black.withValues(alpha: 0),
            Colors.black.withValues(alpha: dark ? .22 : .07),
          ],
          stops: const [0, .62, 1],
        ).createShader(rect),
    );
    grain(c, s, dark: dark, seed: seed);
  }

  /// Fine washi fibres: tiny light and dark specks plus a few short
  /// fibres, far below the eye's notice one by one.
  static void grain(Canvas c, Size s, {required bool dark, int seed = 7}) {
    final r = math.Random(seed);
    final n = (s.width * s.height / 90).clamp(400, 9000).round();
    Float32List pts(int count) {
      final out = Float32List(count * 2);
      for (var i = 0; i < count; i++) {
        out[i * 2] = r.nextDouble() * s.width;
        out[i * 2 + 1] = r.nextDouble() * s.height;
      }
      return out;
    }

    c.drawRawPoints(
      PointMode.points,
      pts(n),
      Paint()
        ..color = Colors.white.withValues(alpha: dark ? .05 : .22)
        ..strokeWidth = 1,
    );
    c.drawRawPoints(
      PointMode.points,
      pts(n ~/ 2),
      Paint()
        ..color = Colors.black.withValues(alpha: dark ? .10 : .035)
        ..strokeWidth = 1,
    );
    final fibre = Paint()
      ..color = (dark ? Colors.white : const Color(0xFF8A6F5A)).withValues(
        alpha: dark ? .035 : .05,
      )
      ..strokeWidth = .6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < n ~/ 60; i++) {
      final a = Offset(r.nextDouble() * s.width, r.nextDouble() * s.height);
      final dir = r.nextDouble() * math.pi;
      final len = 4 + r.nextDouble() * 10;
      final b = a + Offset.fromDirection(dir, len);
      final m = Offset.lerp(a, b, .5)! + Offset.fromDirection(dir + 1.5, 1.5);
      c.drawPath(
        Path()
          ..moveTo(a.dx, a.dy)
          ..quadraticBezierTo(m.dx, m.dy, b.dx, b.dy),
        fibre,
      );
    }
  }

  /// Paper-cut ridges, back to front. Each layer is a sheet: it casts a soft
  /// shadow on the one behind and its top edge catches the light. Colours
  /// go from [layers].first (far, misty) to last (near, rich).
  static void ridges(
    Canvas c,
    Size s, {
    required List<Color> layers,
    double top = .74,
    double bottom = .9,
    int seed = 3,
    double rough = 1,
    double lip = .55,
  }) {
    final r = math.Random(seed);
    final w = s.width, h = s.height;
    for (var i = 0; i < layers.length; i++) {
      final k = layers.length == 1 ? 1.0 : i / (layers.length - 1);
      final base = h * (top + (bottom - top) * k);
      final amp = h * (.035 + .02 * (1 - k)) * rough;
      final phase = r.nextDouble() * math.pi * 2;
      final f1 = 1.2 + r.nextDouble() * 1.2, f2 = 2.6 + r.nextDouble() * 2;
      double y(double x) {
        final u = x / w;
        return base -
            amp *
                (.65 * math.sin(u * math.pi * f1 + phase) +
                    .35 * math.sin(u * math.pi * f2 + phase * 1.7));
      }

      final edge = Path()..moveTo(-4, y(-4));
      for (var x = -4.0; x <= w + 4; x += 6) {
        edge.lineTo(x, y(x));
      }
      final sheet = Path.from(edge)
        ..lineTo(w + 4, h + 4)
        ..lineTo(-4, h + 4)
        ..close();
      // Shadow on the layer behind: up and soft, as from a lamp above.
      c.drawPath(
        sheet.shift(const Offset(0, -3)),
        Paint()
          ..color = Colors.black.withValues(alpha: .10 + .05 * k)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
      c.drawPath(
        sheet,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              layers[i],
              Color.lerp(layers[i], Colors.black, .06 + .04 * k)!,
            ],
          ).createShader(Rect.fromLTWH(0, base - amp, w, h - base + amp)),
      );
      // The cut edge catches the light.
      c.drawPath(
        edge,
        Paint()
          ..color = Colors.white.withValues(alpha: math.max(0, lip - .2 * k))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
  }

  /// Kasumi: soft mist bands that fade out at both ends, the way Japanese
  /// painting says "far away". No hard edge, so they never read as UI.
  static void kasumi(
    Canvas c, {
    required List<Rect> bands,
    required Color fill,
  }) {
    for (final b in bands) {
      final rr = RRect.fromRectAndRadius(b, Radius.circular(b.height / 2));
      c.drawRRect(
        rr,
        Paint()
          ..shader = LinearGradient(
            colors: [
              fill.withValues(alpha: 0),
              fill,
              fill,
              fill.withValues(alpha: 0),
            ],
            stops: const [0, .3, .7, 1],
          ).createShader(b)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, b.height * .6),
      );
    }
  }

  /// A brush-drawn branch: a filled stroke that tapers from [w0] to [w1],
  /// with a darker underside, like sumi ink on washi.
  static void brush(
    Canvas c,
    Path spine, {
    required double w0,
    required double w1,
    required Color ink,
  }) {
    for (final m in spine.computeMetrics()) {
      final left = <Offset>[], right = <Offset>[];
      final steps = math.max(8, (m.length / 3).round());
      for (var i = 0; i <= steps; i++) {
        final t = m.getTangentForOffset(m.length * i / steps)!;
        final u = i / steps;
        // A little swell a third of the way, as a brush loads and lifts.
        final width =
            (w0 + (w1 - w0) * u) * (1 + .18 * math.sin(u * math.pi * 1.5));
        final n = Offset(-t.vector.dy, t.vector.dx);
        left.add(t.position + n * width / 2);
        right.add(t.position - n * width / 2);
      }
      final shape = Path()..moveTo(left.first.dx, left.first.dy);
      for (final p in left.skip(1)) {
        shape.lineTo(p.dx, p.dy);
      }
      for (final p in right.reversed) {
        shape.lineTo(p.dx, p.dy);
      }
      shape.close();
      c.drawPath(shape, Paint()..color = ink);
      // Dry-brush light along the upper side.
      final hi = Path()..moveTo(left.first.dx, left.first.dy);
      for (final p in left.skip(1)) {
        hi.lineTo(p.dx, p.dy);
      }
      c.drawPath(
        hi,
        Paint()
          ..color = Colors.white.withValues(alpha: .18)
          ..style = PaintingStyle.stroke
          ..strokeWidth = .8,
      );
    }
  }

  /// A cherry blossom drawn like a print: five notched petals with a tint
  /// that deepens to the heart, a hairline edge, a star of colour at the
  /// centre, and fine stamens with pollen tips.
  static void blossom(
    Canvas c,
    Offset at,
    double size,
    double turn, {
    double open = 1,
  }) {
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(turn);
    final petal = Path()
      ..moveTo(0, 0)
      ..cubicTo(-.55, -.25, -.62, -.85, -.22, -1.0)
      ..lineTo(0, -.86)
      ..lineTo(.22, -1.0)
      ..cubicTo(.62, -.85, .55, -.25, 0, 0)
      ..close();
    final r = size * open;
    final fill = Paint()
      ..shader = RadialGradient(
        colors: const [Color(0xFFF3A0BC), Color(0xFFFCE0EA), Color(0xFFFFFAFC)],
        stops: const [0, .38, 1],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: r));
    final edge = Paint()
      ..color = const Color(0xFFD9708F).withValues(alpha: .45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .6 / r;
    // A soft shadow under the flower lifts it off the paper.
    c.drawCircle(
      const Offset(.8, 1.4),
      r * .78,
      Paint()
        ..color = const Color(0xFF5A2A3C).withValues(alpha: .16)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .25),
    );
    for (var k = 0; k < 5; k++) {
      c.save();
      c.rotate(k * math.pi * 2 / 5);
      c.scale(r, r);
      c.drawPath(petal, fill);
      c.drawPath(petal, edge);
      c.restore();
    }
    // Heart: a small deep-pink star.
    final heart = Path();
    for (var k = 0; k < 10; k++) {
      final a = -math.pi / 2 + k * math.pi / 5;
      final p = Offset.fromDirection(a, r * (k.isEven ? .26 : .1));
      k == 0 ? heart.moveTo(p.dx, p.dy) : heart.lineTo(p.dx, p.dy);
    }
    c.drawPath(heart..close(), Paint()..color = const Color(0xFFE0507E));
    final stem = Paint()
      ..color = const Color(0xFFC2416C)
      ..strokeWidth = math.max(.5, r * .035)
      ..strokeCap = StrokeCap.round;
    final pollen = Paint()..color = const Color(0xFFF3C95A);
    for (var k = 0; k < 9; k++) {
      final a = k * math.pi * 2 / 9 + .2;
      final tip = Offset.fromDirection(a, r * (.38 + .06 * (k % 2)));
      c.drawLine(Offset.zero, tip, stem);
      c.drawCircle(tip, math.max(.7, r * .055), pollen);
    }
    c.restore();
  }

  /// A closed bud: a pink drop in a green-brown calyx.
  static void bud(Canvas c, Offset at, double size, double turn) {
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(turn);
    c.drawPath(
      Path()
        ..moveTo(0, 0)
        ..cubicTo(-size * .5, -size * .4, -size * .3, -size, 0, -size * 1.1)
        ..cubicTo(size * .3, -size, size * .5, -size * .4, 0, 0)
        ..close(),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF58FB2), Color(0xFFE0507E)],
        ).createShader(Rect.fromLTWH(-size, -size * 1.1, size * 2, size)),
    );
    c.drawPath(
      Path()
        ..moveTo(-size * .32, -size * .15)
        ..quadraticBezierTo(0, -size * .5, size * .32, -size * .15)
        ..lineTo(0, size * .1)
        ..close(),
      Paint()..color = const Color(0xFF7A5A3A),
    );
    c.restore();
  }
}
