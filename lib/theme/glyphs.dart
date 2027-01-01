// © 2026 G-SS CO.,LTD
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// GSS Glyphs used by Pagebloom so far (UI-1.1: own icon set on a 24 grid, 1.75 stroke,
/// signature corner). Drawn in code, so no third-party icon font ships.
enum GssGlyph {
  today,
  history,
  stats,
  settings,
  add,
  pointDownRight,
  close,
  back,
  chevronLeft,
  chevronRight,
  chevronDown,
  mic,
  play,
  stop,
  sticker,
  lock,
  layout,
  crop,
  share,
  trash,
  edit,
  branch,
  more,
  focus,
  focusExit,
  marker,
  eraser,
  lasso,
  undo,
  redo,
  photo,
  scan,
  calendar,
  speak,
}

class GlyphIcon extends StatelessWidget {
  const GlyphIcon(this.glyph, {super.key, this.size = 24, this.filled = false});

  final GssGlyph glyph;
  final double size;

  /// Selected state: the main shape gets a soft fill.
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final color =
        IconTheme.of(context).color ??
        DefaultTextStyle.of(context).style.color!;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _GlyphPainter(glyph, color, filled)),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.glyph, this.color, this.filled);

  final GssGlyph glyph;
  final Color color;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color.withValues(alpha: 0.18);

    RRect sig(Rect r, double rad) => RRect.fromRectAndCorners(
      r,
      topLeft: Radius.circular(rad),
      topRight: Radius.circular(rad),
      bottomRight: Radius.circular(rad),
      bottomLeft: Radius.circular(rad / 3),
    );

    switch (glyph) {
      // CR-048 rev 4 (Owner 22/12 "menu icons neater"): the four tab glyphs
      // are one set: same 3..21 box, 1.75 stroke, round caps, one soft fill
      // when chosen, and one small accent each.
      case GssGlyph.today: // a page with a small bloom in its corner
        final page = sig(const Rect.fromLTWH(4.5, 3, 15, 18), 4.5);
        if (filled) canvas.drawRRect(page, fill);
        canvas.drawRRect(page, stroke);
        canvas.drawLine(const Offset(8, 8.5), const Offset(13, 8.5), stroke);
        canvas.drawLine(const Offset(8, 12.5), const Offset(16, 12.5), stroke);
        final dot = Paint()..color = color;
        for (final o in const [
          Offset(14.8, 16.2),
          Offset(16.6, 17.4),
          Offset(14.8, 18.6),
          Offset(13, 17.4),
        ]) {
          canvas.drawCircle(o, filled ? 1.05 : .9, dot);
        }
      case GssGlyph.history: // two pages fanned, the front one with lines
        final back = sig(const Rect.fromLTWH(8, 3, 12, 15), 4);
        final front = sig(const Rect.fromLTWH(4, 6, 12, 15), 4);
        // The back page shows only where the front one does not cover it.
        canvas.save();
        canvas.clipPath(
          Path.combine(
            PathOperation.difference,
            Path()..addRect(const Rect.fromLTWH(0, 0, 24, 24)),
            Path()..addRRect(front.inflate(1.6)),
          ),
        );
        canvas.drawRRect(back, stroke);
        canvas.restore();
        if (filled) canvas.drawRRect(front, fill);
        canvas.drawRRect(front, stroke);
        canvas.drawLine(const Offset(7.5, 11), const Offset(12.5, 11), stroke);
        canvas.drawLine(const Offset(7.5, 15), const Offset(11, 15), stroke);
      case GssGlyph.stats: // three rounded bars rising, no box
        final bars = Paint()
          ..color = color
          ..strokeWidth = 3.4
          ..strokeCap = StrokeCap.round;
        for (final (x, top) in [(6.5, 13.5), (12.0, 6.0), (17.5, 10.0)]) {
          if (filled) {
            canvas.drawLine(Offset(x, top), Offset(x, 19), bars);
          } else {
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTRB(x - 1.7, top - 1.7, x + 1.7, 20.7),
                const Radius.circular(1.7),
              ),
              stroke,
            );
          }
        }
      case GssGlyph.settings: // two sliders with round knobs
        for (final c in [const Offset(9, 8), const Offset(15, 16)]) {
          canvas.drawLine(Offset(4, c.dy), Offset(c.dx - 4.4, c.dy), stroke);
          canvas.drawLine(Offset(c.dx + 4.4, c.dy), Offset(20, c.dy), stroke);
          canvas.drawCircle(
            c,
            2.8,
            Paint()..color = filled ? color : const Color(0x00000000),
          );
          canvas.drawCircle(c, 2.8, stroke);
        }
      case GssGlyph.add: // plus with round caps
        canvas.drawLine(const Offset(12, 5), const Offset(12, 19), stroke);
        canvas.drawLine(const Offset(5, 12), const Offset(19, 12), stroke);
      case GssGlyph.close: // X with round caps
        canvas.drawLine(const Offset(6, 6), const Offset(18, 18), stroke);
        canvas.drawLine(const Offset(18, 6), const Offset(6, 18), stroke);
      case GssGlyph.back: // arrow left
        canvas.drawLine(const Offset(19, 12), const Offset(5, 12), stroke);
        canvas.drawLine(const Offset(11, 6), const Offset(5, 12), stroke);
        canvas.drawLine(const Offset(11, 18), const Offset(5, 12), stroke);
      case GssGlyph.chevronLeft:
        canvas.drawLine(const Offset(15, 6), const Offset(9, 12), stroke);
        canvas.drawLine(const Offset(9, 12), const Offset(15, 18), stroke);
      case GssGlyph.chevronRight:
        canvas.drawLine(const Offset(9, 6), const Offset(15, 12), stroke);
        canvas.drawLine(const Offset(15, 12), const Offset(9, 18), stroke);
      case GssGlyph.pointDownRight: // arrow towards the New page button
        canvas.drawLine(const Offset(6, 6), const Offset(18, 18), stroke);
        canvas.drawLine(const Offset(18, 10), const Offset(18, 18), stroke);
        canvas.drawLine(const Offset(10, 18), const Offset(18, 18), stroke);
      case GssGlyph.chevronDown: // collapse the panel
        canvas.drawLine(const Offset(6, 9), const Offset(12, 15), stroke);
        canvas.drawLine(const Offset(12, 15), const Offset(18, 9), stroke);
      case GssGlyph.mic: // capsule on a stand
        final body = sig(const Rect.fromLTWH(9, 3, 6, 11), 3);
        if (filled) canvas.drawRRect(body, fill);
        canvas.drawRRect(body, stroke);
        canvas.drawArc(
          const Rect.fromLTWH(5.5, 5, 13, 12.5),
          0.15,
          2.84,
          false,
          stroke,
        );
        canvas.drawLine(const Offset(12, 17.5), const Offset(12, 21), stroke);
      case GssGlyph.speak: // a small mic beside written lines (speak to write)
        final body = sig(const Rect.fromLTWH(3.5, 4, 5.5, 9.5), 2.75);
        if (filled) canvas.drawRRect(body, fill);
        canvas.drawRRect(body, stroke);
        canvas.drawArc(
          const Rect.fromLTWH(1, 6, 10.5, 10.5),
          0.2,
          2.74,
          false,
          stroke,
        );
        canvas.drawLine(
          const Offset(6.25, 16.5),
          const Offset(6.25, 20),
          stroke,
        );
        canvas.drawLine(const Offset(14, 7), const Offset(21, 7), stroke);
        canvas.drawLine(const Offset(14, 12), const Offset(21, 12), stroke);
        canvas.drawLine(const Offset(14, 17), const Offset(18.5, 17), stroke);
      case GssGlyph.play: // rounded triangle
        final tri = Path()
          ..moveTo(8, 5.5)
          ..lineTo(18.5, 12)
          ..lineTo(8, 18.5)
          ..close();
        canvas.drawPath(tri, fill);
        canvas.drawPath(tri, stroke);
      case GssGlyph.sticker: // a sticker with a peeled corner and a smile
        final peel = Path()
          ..moveTo(4, 8)
          ..quadraticBezierTo(4, 4, 8, 4)
          ..lineTo(20, 4)
          ..lineTo(20, 14)
          ..lineTo(14, 20)
          ..lineTo(8, 20)
          ..quadraticBezierTo(4, 20, 4, 16)
          ..close();
        if (filled) canvas.drawPath(peel, fill);
        canvas.drawPath(peel, stroke);
        canvas.drawLine(const Offset(20, 14), const Offset(14, 14), stroke);
        canvas.drawLine(const Offset(14, 14), const Offset(14, 20), stroke);
        canvas.drawArc(
          const Rect.fromLTWH(8, 7.5, 6, 5),
          0.3,
          2.5,
          false,
          stroke,
        );
      case GssGlyph.layout: // a page split into a header and two panes
        final page = sig(const Rect.fromLTWH(4, 4, 16, 16), 4);
        if (filled) canvas.drawRRect(page, fill);
        canvas.drawRRect(page, stroke);
        canvas.drawLine(const Offset(4, 9.5), const Offset(20, 9.5), stroke);
        canvas.drawLine(const Offset(12, 9.5), const Offset(12, 20), stroke);
      case GssGlyph.crop: // two crossing corner brackets (CR-047)
        canvas.drawPath(
          Path()
            ..moveTo(7, 3)
            ..lineTo(7, 17)
            ..lineTo(21, 17),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(3, 7)
            ..lineTo(17, 7)
            ..lineTo(17, 21),
          stroke,
        );
      case GssGlyph.share: // arrow up out of an open tray
        final tray = Path()
          ..moveTo(6, 11)
          ..lineTo(5, 11)
          ..lineTo(5, 20)
          ..lineTo(19, 20)
          ..lineTo(19, 11)
          ..lineTo(18, 11);
        canvas.drawPath(tray, stroke);
        canvas.drawLine(const Offset(12, 4), const Offset(12, 15), stroke);
        canvas.drawLine(const Offset(8, 8), const Offset(12, 4), stroke);
        canvas.drawLine(const Offset(16, 8), const Offset(12, 4), stroke);
      case GssGlyph.trash: // bin with lid and two lines
        final bin = sig(const Rect.fromLTWH(6, 7, 12, 14), 3);
        if (filled) canvas.drawRRect(bin, fill);
        canvas.drawRRect(bin, stroke);
        canvas.drawLine(const Offset(4, 7), const Offset(20, 7), stroke);
        canvas.drawLine(const Offset(10, 4), const Offset(14, 4), stroke);
        canvas.drawLine(const Offset(10, 11), const Offset(10, 17), stroke);
        canvas.drawLine(const Offset(14, 11), const Offset(14, 17), stroke);
      case GssGlyph.photo: // picture frame with a hill and a sun
        final frame = sig(const Rect.fromLTWH(3, 5, 18, 14), 3);
        if (filled) canvas.drawRRect(frame, fill);
        canvas.drawRRect(frame, stroke);
        final hill = Path()
          ..moveTo(5, 17)
          ..lineTo(10, 11)
          ..lineTo(14, 15)
          ..lineTo(16, 13)
          ..lineTo(19, 17);
        canvas.drawPath(hill, stroke);
        canvas.drawCircle(const Offset(16, 9), 1.6, stroke);
      case GssGlyph.calendar: // a month page with two rings and dated dots
        final page = sig(const Rect.fromLTWH(3.5, 5, 17, 15.5), 4);
        if (filled) canvas.drawRRect(page, fill);
        canvas.drawRRect(page, stroke);
        canvas.drawLine(const Offset(3.5, 10), const Offset(20.5, 10), stroke);
        canvas.drawLine(const Offset(8, 3), const Offset(8, 7), stroke);
        canvas.drawLine(const Offset(16, 3), const Offset(16, 7), stroke);
        final dot = Paint()..color = color;
        for (final (x, y) in const [
          (8.0, 14.0),
          (12.0, 14.0),
          (16.0, 14.0),
          (8.0, 17.5),
        ]) {
          canvas.drawCircle(Offset(x, y), 1.1, dot);
        }
      case GssGlyph.scan: // a page inside four scan corners
        for (final (cx, cy, sx, sy) in const [
          (3.0, 3.0, 1.0, 1.0),
          (21.0, 3.0, -1.0, 1.0),
          (3.0, 21.0, 1.0, -1.0),
          (21.0, 21.0, -1.0, -1.0),
        ]) {
          canvas.drawLine(Offset(cx, cy), Offset(cx + 4 * sx, cy), stroke);
          canvas.drawLine(Offset(cx, cy), Offset(cx, cy + 4 * sy), stroke);
        }
        final page = sig(const Rect.fromLTWH(7, 6, 10, 12), 2);
        if (filled) canvas.drawRRect(page, fill);
        canvas.drawRRect(page, stroke);
        canvas.drawLine(const Offset(9.5, 10), const Offset(14.5, 10), stroke);
        canvas.drawLine(
          const Offset(9.5, 13.5),
          const Offset(14.5, 13.5),
          stroke,
        );
      case GssGlyph.marker: // chisel highlighter over a soft band
        canvas.drawRect(
          const Rect.fromLTWH(3, 17, 18, 4),
          Paint()..color = color.withValues(alpha: .3),
        );
        final body = Path()
          ..moveTo(8, 15)
          ..lineTo(15, 4)
          ..lineTo(19, 7)
          ..lineTo(12, 18)
          ..close();
        if (filled) canvas.drawPath(body, fill);
        canvas.drawPath(body, stroke);
        canvas.drawLine(const Offset(8, 15), const Offset(7, 19), stroke);
      case GssGlyph.eraser: // tilted block with a clean edge line
        final block = Path()
          ..moveTo(4, 14)
          ..lineTo(12, 5)
          ..lineTo(19, 11)
          ..lineTo(12, 19)
          ..lineTo(8, 19)
          ..close();
        if (filled) canvas.drawPath(block, fill);
        canvas.drawPath(block, stroke);
        canvas.drawLine(const Offset(8, 10), const Offset(15, 16), stroke);
        canvas.drawLine(const Offset(12, 19), const Offset(20, 19), stroke);
      case GssGlyph.lasso: // dashed loop with a tail
        for (var a = 0.0; a < 2 * math.pi; a += math.pi / 5) {
          canvas.drawArc(
            const Rect.fromLTWH(4, 4, 16, 12),
            a,
            math.pi / 9,
            false,
            stroke,
          );
        }
        canvas.drawLine(const Offset(9, 15), const Offset(8, 20), stroke);
      case GssGlyph.undo: // curved arrow back
      case GssGlyph.redo: // curved arrow forward
        canvas.save();
        if (glyph == GssGlyph.redo) {
          canvas.translate(24, 0);
          canvas.scale(-1, 1);
        }
        final arc = Path()
          ..moveTo(6, 10)
          ..lineTo(14, 10)
          ..quadraticBezierTo(20, 10, 20, 15)
          ..quadraticBezierTo(20, 20, 14, 20)
          ..lineTo(10, 20);
        canvas.drawPath(arc, stroke);
        canvas.drawLine(const Offset(6, 10), const Offset(10, 6), stroke);
        canvas.drawLine(const Offset(6, 10), const Offset(10, 14), stroke);
        canvas.restore();
      case GssGlyph.focus: // four corners pointing out: open the page wide
      case GssGlyph.focusExit: // four corners pointing in: bring tools back
        final out = glyph == GssGlyph.focus;
        for (final (cx, cy, sx, sy) in const [
          (4.0, 4.0, 1.0, 1.0),
          (20.0, 4.0, -1.0, 1.0),
          (4.0, 20.0, 1.0, -1.0),
          (20.0, 20.0, -1.0, -1.0),
        ]) {
          // Corner point: on the edge (out) or 5 units in (in).
          final px = out ? cx : cx + 5 * sx;
          final py = out ? cy : cy + 5 * sy;
          final dx = out ? 5 * sx : -5 * sx;
          final dy = out ? 5 * sy : -5 * sy;
          final corner = Path()
            ..moveTo(px + dx, py)
            ..lineTo(px, py)
            ..lineTo(px, py + dy);
          canvas.drawPath(corner, stroke);
        }
      case GssGlyph.more: // three dots in a row: more actions
        for (final x in const [6.0, 12.0, 18.0]) {
          canvas.drawCircle(Offset(x, 12), 1.8, Paint()..color = color);
        }
      case GssGlyph.branch: // a line tree: trunk with one branch and leaves
        canvas.drawLine(const Offset(7, 7), const Offset(7, 20), stroke);
        final arm = Path()
          ..moveTo(7, 11)
          ..quadraticBezierTo(7, 14, 11, 14)
          ..lineTo(14, 14);
        canvas.drawPath(arm, stroke);
        for (final c in const [Offset(7, 5), Offset(17, 14)]) {
          if (filled) canvas.drawCircle(c, 2.5, fill);
          canvas.drawCircle(c, 2.5, stroke);
        }
      case GssGlyph.edit: // pencil on a line
        final pen = Path()
          ..moveTo(5, 19)
          ..lineTo(6, 15)
          ..lineTo(16, 5)
          ..lineTo(19, 8)
          ..lineTo(9, 18)
          ..close();
        if (filled) canvas.drawPath(pen, fill);
        canvas.drawPath(pen, stroke);
        canvas.drawLine(const Offset(14, 7), const Offset(17, 10), stroke);
      case GssGlyph.lock: // padlock with the signature corner
        final body = sig(const Rect.fromLTWH(5, 10, 14, 11), 3);
        if (filled) canvas.drawRRect(body, fill);
        canvas.drawRRect(body, stroke);
        canvas.drawArc(
          const Rect.fromLTWH(8, 3.5, 8, 11),
          math.pi,
          math.pi,
          false,
          stroke,
        );
        canvas.drawLine(const Offset(8, 9), const Offset(8, 10), stroke);
        canvas.drawLine(const Offset(16, 9), const Offset(16, 10), stroke);
        canvas.drawLine(const Offset(12, 14.5), const Offset(12, 16.5), stroke);
      case GssGlyph.stop: // square with the signature corner
        final sq = sig(const Rect.fromLTWH(6.5, 6.5, 11, 11), 3);
        canvas.drawRRect(sq, fill);
        canvas.drawRRect(sq, stroke);
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.glyph != glyph || old.color != color || old.filled != filled;
}
