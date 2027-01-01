// © 2026 G-SS CO.,LTD
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// Ink of the line-art room.
const roomInkColor = Color(0xFF3B3631);

/// A004-CR-057: turns the coloured room into a colouring page. Every filled
/// shape is drawn in white (or in the user's crayon, shaded as the original)
/// with a dark ink outline; lines become ink; soft shadows, blurs and faint
/// marks are left out. The furniture painters stay as they are: they just
/// draw through this canvas.
class InkCanvas implements Canvas {
  InkCanvas(this.c, {this.fill, this.line = 1.25, this.sketch = false});

  /// Hand-drawn lines (CR-058): outlines wobble a little, corners round
  /// off, closed shapes overshoot where the pen comes back, and a faint
  /// second pass follows the first, like ink on a colouring page.
  final bool sketch;

  final Canvas c;

  /// The crayon for what is drawn now, or null for white.
  Color? fill;

  /// Outline width.
  final double line;

  static const _white = Color(0xFFFFFFFF);

  /// A colour of the original art turned into the crayon, keeping its light
  /// and shade; uncoloured art is white.
  Color tone(Color col) {
    final f = fill;
    if (f == null) return _white;
    final l = col.computeLuminance();
    // Luminance is not linear: lift it so mid colours sit near the crayon.
    final t = math.pow(l, .45) - .62;
    return t >= 0
        ? Color.lerp(f, _white, (t * 1.6).clamp(0, .7))!
        : Color.lerp(f, const Color(0xFF000000), (-t * .7).clamp(0, .45))!;
  }

  Paint get _outline => Paint()
    ..color = roomInkColor
    ..style = PaintingStyle.stroke
    ..strokeWidth = line
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  /// Draws a shape the line-art way.
  void _shape(Paint p, void Function(Paint) draw, Path Function() shape) {
    if (p.maskFilter != null || p.imageFilter != null) return;
    if (p.style == PaintingStyle.stroke) {
      _stroke(p, draw, shape);
      return;
    }
    if (p.shader == null && p.color.a < .5) return;
    draw(
      Paint()
        ..color = p.shader == null ? tone(p.color) : (fill ?? _white)
        ..blendMode = BlendMode.srcOver,
    );
    if (sketch) {
      _rough(shape(), _outline);
    } else {
      draw(_outline);
    }
  }

  /// Draws [src] as a hand-drawn line with [pen].
  void _rough(Path src, Paint pen) {
    final b = src.getBounds();
    final seed = (b.left * 0.37 + b.top * 0.71 + b.width * 0.13).abs();
    c.drawPath(roughPath(src, seed), pen);
    if (b.longestSide > 10) {
      c.drawPath(
        roughPath(src, seed + 7.3, amp: .8),
        Paint()
          ..color = roomInkColor.withValues(alpha: .4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = pen.strokeWidth * .5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  /// A wobbly copy of [src]: resampled every few pixels, pushed sideways by
  /// a smooth noise, joined with curves (which also rounds the corners).
  static Path roughPath(Path src, double seed, {double amp = 1}) {
    final out = Path();
    for (final m in src.computeMetrics()) {
      final len = m.length;
      if (len < .5) continue;
      final a = math.min(.85, .25 + len * .02) * amp;
      final over = m.isClosed ? math.min(5.0, len * .06) : 0.0;
      final total = len + over;
      final step = (len / 14).clamp(3.0, 11.0);
      final n = math.max(2, (total / step).ceil());
      final pts = <Offset>[];
      for (var i = 0; i <= n; i++) {
        var t = total * i / n;
        if (m.isClosed) t %= len;
        final tan = m.getTangentForOffset(math.min(t, len));
        if (tan == null) continue;
        final nrm = Offset(-tan.vector.dy, tan.vector.dx);
        final w =
            math.sin(i * .37 + seed) * .6 +
            math.sin(i * 1.9 + seed * 1.7) * .25 +
            math.sin(i * 4.3 + seed * 3.1) * .15;
        pts.add(tan.position + nrm * (w * a));
      }
      if (pts.length < 2) continue;
      out.moveTo(pts.first.dx, pts.first.dy);
      if (pts.length == 2) {
        out.lineTo(pts.last.dx, pts.last.dy);
        continue;
      }
      for (var i = 1; i < pts.length - 1; i++) {
        final mid = (pts[i] + pts[i + 1]) / 2;
        out.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
      }
      out.lineTo(pts.last.dx, pts.last.dy);
    }
    return out;
  }

  void _stroke(Paint p, void Function(Paint) draw, [Path Function()? shape]) {
    // Faint strokes (edges of lit faces) are covered by the outlines.
    if (p.shader == null && p.color.a < .3) return;
    final w = p.strokeWidth;
    final base = _outline
      ..strokeCap = p.strokeCap
      ..strokeJoin = p.strokeJoin;
    if (w > 2.6) {
      // A thick stroke (a lamp pole, a frame): outlined, coloured inside.
      draw(base..strokeWidth = w);
      draw(
        Paint()
          ..color = p.shader == null ? tone(p.color) : (fill ?? _white)
          ..style = PaintingStyle.stroke
          ..strokeCap = p.strokeCap
          ..strokeJoin = p.strokeJoin
          ..strokeWidth = math.max(.5, w - line * 2),
      );
    } else {
      final pen = base
        ..strokeWidth = math.max(line * .8, math.min(w, line * 1.2));
      if (sketch && shape != null) {
        c.drawPath(roughPath(shape(), shape().getBounds().left * .5), pen);
      } else {
        draw(pen);
      }
    }
  }

  // ---- shapes ------------------------------------------------------------
  @override
  void drawRect(Rect rect, Paint paint) =>
      _shape(paint, (p) => c.drawRect(rect, p), () => Path()..addRect(rect));
  @override
  void drawRRect(RRect rrect, Paint paint) => _shape(
    paint,
    (p) => c.drawRRect(rrect, p),
    () => Path()..addRRect(rrect),
  );
  @override
  void drawDRRect(RRect outer, RRect inner, Paint paint) => _shape(
    paint,
    (p) => c.drawDRRect(outer, inner, p),
    () => Path()
      ..addRRect(outer)
      ..addRRect(inner),
  );
  @override
  void drawRSuperellipse(RSuperellipse r, Paint paint) => _shape(
    paint,
    (p) => c.drawRSuperellipse(r, p),
    () => Path()..addRect(r.outerRect),
  );
  @override
  void drawOval(Rect rect, Paint paint) =>
      _shape(paint, (p) => c.drawOval(rect, p), () => Path()..addOval(rect));
  @override
  void drawCircle(Offset o, double radius, Paint paint) => _shape(
    paint,
    (p) => c.drawCircle(o, radius, p),
    () => Path()..addOval(Rect.fromCircle(center: o, radius: radius)),
  );
  @override
  void drawArc(Rect r, double a, double s, bool useCenter, Paint paint) =>
      _shape(paint, (p) => c.drawArc(r, a, s, useCenter, p), () {
        final path = Path();
        if (useCenter) path.moveTo(r.center.dx, r.center.dy);
        path.arcTo(r, a, s, !useCenter);
        if (useCenter) path.close();
        return path;
      });
  @override
  void drawPath(Path path, Paint paint) =>
      _shape(paint, (p) => c.drawPath(path, p), () => path);
  @override
  void drawLine(Offset p1, Offset p2, Paint paint) => _stroke(
    paint,
    (p) => c.drawLine(p1, p2, p),
    () => Path()
      ..moveTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy),
  );
  @override
  void drawPoints(ui.PointMode m, List<Offset> pts, Paint paint) =>
      _stroke(paint, (p) => c.drawPoints(m, pts, p));
  @override
  void drawRawPoints(ui.PointMode m, Float32List pts, Paint paint) =>
      _stroke(paint, (p) => c.drawRawPoints(m, pts, p));

  // Left out of a colouring page.
  @override
  void drawPaint(Paint paint) {}
  @override
  void drawColor(Color color, BlendMode blendMode) {}
  @override
  void drawShadow(Path path, Color color, double e, bool t) {}

  // ---- passed through ----------------------------------------------------
  @override
  void save() => c.save();
  @override
  void saveLayer(Rect? bounds, Paint paint) => c.saveLayer(bounds, paint);
  @override
  void restore() => c.restore();
  @override
  void restoreToCount(int count) => c.restoreToCount(count);
  @override
  int getSaveCount() => c.getSaveCount();
  @override
  void translate(double dx, double dy) => c.translate(dx, dy);
  @override
  void scale(double sx, [double? sy]) => c.scale(sx, sy);
  @override
  void rotate(double r) => c.rotate(r);
  @override
  void skew(double sx, double sy) => c.skew(sx, sy);
  @override
  void transform(Float64List m) => c.transform(m);
  @override
  Float64List getTransform() => c.getTransform();
  @override
  void clipRect(
    Rect rect, {
    ui.ClipOp clipOp = ui.ClipOp.intersect,
    bool doAntiAlias = true,
  }) => c.clipRect(rect, clipOp: clipOp, doAntiAlias: doAntiAlias);
  @override
  void clipRRect(RRect r, {bool doAntiAlias = true}) =>
      c.clipRRect(r, doAntiAlias: doAntiAlias);
  @override
  void clipRSuperellipse(RSuperellipse r, {bool doAntiAlias = true}) =>
      c.clipRSuperellipse(r, doAntiAlias: doAntiAlias);
  @override
  void clipPath(Path path, {bool doAntiAlias = true}) =>
      c.clipPath(path, doAntiAlias: doAntiAlias);
  @override
  Rect getLocalClipBounds() => c.getLocalClipBounds();
  @override
  Rect getDestinationClipBounds() => c.getDestinationClipBounds();
  @override
  void drawImage(ui.Image image, Offset offset, Paint paint) =>
      c.drawImage(image, offset, paint);
  @override
  void drawImageRect(ui.Image image, Rect src, Rect dst, Paint paint) =>
      c.drawImageRect(image, src, dst, paint);
  @override
  void drawImageNine(ui.Image image, Rect center, Rect dst, Paint paint) =>
      c.drawImageNine(image, center, dst, paint);
  @override
  void drawPicture(ui.Picture picture) => c.drawPicture(picture);
  @override
  void drawParagraph(ui.Paragraph paragraph, Offset offset) =>
      c.drawParagraph(paragraph, offset);
  @override
  void drawVertices(ui.Vertices v, BlendMode m, Paint paint) =>
      c.drawVertices(v, m, paint);
  @override
  void drawAtlas(
    ui.Image atlas,
    List<RSTransform> transforms,
    List<Rect> rects,
    List<Color>? colors,
    BlendMode? blendMode,
    Rect? cullRect,
    Paint paint,
  ) =>
      c.drawAtlas(atlas, transforms, rects, colors, blendMode, cullRect, paint);
  @override
  void drawRawAtlas(
    ui.Image atlas,
    Float32List rstTransforms,
    Float32List rects,
    Int32List? colors,
    BlendMode? blendMode,
    Rect? cullRect,
    Paint paint,
  ) => c.drawRawAtlas(
    atlas,
    rstTransforms,
    rects,
    colors,
    blendMode,
    cullRect,
    paint,
  );
}
