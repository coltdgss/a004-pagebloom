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
  InkCanvas(this.c, {this.fill, this.line = 1.25});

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
  void _shape(Paint p, void Function(Paint) draw) {
    if (p.maskFilter != null || p.imageFilter != null) return;
    if (p.style == PaintingStyle.stroke) {
      _stroke(p, draw);
      return;
    }
    if (p.shader == null && p.color.a < .5) return;
    draw(
      Paint()
        ..color = p.shader == null ? tone(p.color) : (fill ?? _white)
        ..blendMode = BlendMode.srcOver,
    );
    draw(_outline);
  }

  void _stroke(Paint p, void Function(Paint) draw) {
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
      draw(base..strokeWidth = math.max(line * .8, math.min(w, line * 1.2)));
    }
  }

  // ---- shapes ------------------------------------------------------------
  @override
  void drawRect(Rect rect, Paint paint) =>
      _shape(paint, (p) => c.drawRect(rect, p));
  @override
  void drawRRect(RRect rrect, Paint paint) =>
      _shape(paint, (p) => c.drawRRect(rrect, p));
  @override
  void drawDRRect(RRect outer, RRect inner, Paint paint) =>
      _shape(paint, (p) => c.drawDRRect(outer, inner, p));
  @override
  void drawRSuperellipse(RSuperellipse r, Paint paint) =>
      _shape(paint, (p) => c.drawRSuperellipse(r, p));
  @override
  void drawOval(Rect rect, Paint paint) =>
      _shape(paint, (p) => c.drawOval(rect, p));
  @override
  void drawCircle(Offset o, double radius, Paint paint) =>
      _shape(paint, (p) => c.drawCircle(o, radius, p));
  @override
  void drawArc(Rect r, double a, double s, bool useCenter, Paint paint) =>
      _shape(paint, (p) => c.drawArc(r, a, s, useCenter, p));
  @override
  void drawPath(Path path, Paint paint) =>
      _shape(paint, (p) => c.drawPath(path, p));
  @override
  void drawLine(Offset p1, Offset p2, Paint paint) =>
      _stroke(paint, (p) => c.drawLine(p1, p2, p));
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
