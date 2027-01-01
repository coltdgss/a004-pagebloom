// © 2026 G-SS CO.,LTD
// A004-CR-023 phase B: pure geometry for the page pen layer (no widgets),
// so erasing and lasso rules are tested without drawing.
import 'dart:math' as math;
import 'dart:ui' show Offset, Rect;

import '../../data/ink.dart';

/// Page-layer points are in page widths: x 0..1, y from the page top.
Offset inkAt(InkPoint p) => Offset(p.x, p.y);

/// Shortest distance from [c] to the segment a–b.
double _segDistance(Offset c, Offset a, Offset b) {
  final ab = b - a;
  final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
  if (len2 == 0) return (c - a).distance;
  final t = (((c - a).dx * ab.dx + (c - a).dy * ab.dy) / len2).clamp(0.0, 1.0);
  return (c - (a + ab * t)).distance;
}

/// True when the eraser circle at [c] with radius [r] touches [s].
bool strokeHit(InkStroke s, Offset c, double r) {
  final pts = s.points;
  if (pts.isEmpty) return false;
  if (pts.length == 1) return (inkAt(pts.first) - c).distance <= r;
  for (var i = 1; i < pts.length; i++) {
    if (_segDistance(c, inkAt(pts[i - 1]), inkAt(pts[i])) <= r) return true;
  }
  return false;
}

/// Stroke eraser: whole strokes the circle touches are removed.
List<InkStroke> eraseStrokes(List<InkStroke> all, Offset c, double r) {
  final out = [
    for (final s in all)
      if (!strokeHit(s, c, r)) s,
  ];
  return out.length == all.length ? all : out;
}

/// Area eraser: only the points inside the circle go; a stroke cut in the
/// middle becomes two strokes with the same pen.
List<InkStroke> eraseArea(List<InkStroke> all, Offset c, double r) {
  var changed = false;
  final out = <InkStroke>[];
  for (final s in all) {
    if (!strokeHit(s, c, r)) {
      out.add(s);
      continue;
    }
    changed = true;
    var run = <InkPoint>[];
    for (final p in s.points) {
      if ((inkAt(p) - c).distance <= r) {
        if (run.length > 1) out.add(s.withPoints(run));
        run = [];
      } else {
        run.add(p);
      }
    }
    if (run.length > 1) out.add(s.withPoints(run));
  }
  return changed ? out : all;
}

/// Even-odd point-in-polygon test.
bool insidePolygon(Offset p, List<Offset> poly) {
  var inside = false;
  for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    final a = poly[i], b = poly[j];
    if ((a.dy > p.dy) != (b.dy > p.dy) &&
        p.dx < (b.dx - a.dx) * (p.dy - a.dy) / (b.dy - a.dy) + a.dx) {
      inside = !inside;
    }
  }
  return inside;
}

/// Lasso: indexes of strokes with at least [share] of their points inside.
Set<int> lassoSelect(
  List<InkStroke> all,
  List<Offset> loop, {
  double share = .6,
}) {
  if (loop.length < 3) return const {};
  final out = <int>{};
  for (var i = 0; i < all.length; i++) {
    final pts = all[i].points;
    if (pts.isEmpty) continue;
    final n = pts.where((p) => insidePolygon(inkAt(p), loop)).length;
    if (n / pts.length >= share) out.add(i);
  }
  return out;
}

/// Bounding box of the chosen strokes (page widths), or null.
Rect? boundsOf(List<InkStroke> all, Set<int> chosen) {
  Rect? r;
  for (final i in chosen) {
    for (final p in all[i].points) {
      final pr = Rect.fromLTWH(p.x, p.y, 0, 0);
      r = r == null ? pr : r.expandToInclude(pr);
    }
  }
  return r;
}

/// Moves and scales the chosen strokes: scale about [origin], then shift by
/// [delta]. x stays on the page (0..1); y stays at or below the page top.
List<InkStroke> transformChosen(
  List<InkStroke> all,
  Set<int> chosen, {
  Offset delta = Offset.zero,
  double scale = 1,
  Offset origin = Offset.zero,
}) {
  final s = scale.clamp(.2, 5.0);
  return [
    for (var i = 0; i < all.length; i++)
      if (!chosen.contains(i))
        all[i]
      else
        all[i].withPoints([
          for (final p in all[i].points)
            InkPoint(
              (origin.dx + (p.x - origin.dx) * s + delta.dx).clamp(0.0, 1.0),
              math.max(0, origin.dy + (p.y - origin.dy) * s + delta.dy),
              p: p.p,
              t: p.t,
            ),
        ]),
  ];
}
