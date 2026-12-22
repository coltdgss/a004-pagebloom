// © 2026 G-SS CO.,LTD
// A004-CR-050 (Owner comment 22/12): draw, then hold still, and the line
// becomes a neat shape. Twelve common shapes; anything else stays as drawn.
// Works on points in one unit for both axes (page widths), on the device,
// with no model and no data leaving the phone.
import 'dart:math' as math;
import 'dart:ui';

enum InkShape {
  line,
  arrow,
  curve,
  circle,
  ellipse,
  square,
  rectangle,
  rounded,
  triangle,
  star,
  heart,
  check,
}

typedef ShapeFit = ({InkShape shape, List<Offset> points});

/// The neat version of [raw], or null when it looks like none of the shapes.
ShapeFit? snapShape(List<Offset> raw) {
  final pts = _dedupe(raw);
  if (pts.length < 5) return null;
  final box = _bounds(pts);
  final d = math.sqrt(box.width * box.width + box.height * box.height);
  if (d <= 0) return null;
  final step = d / 48;
  final closed = (pts.first - pts.last).distance < .22 * d;
  if (!closed) return _open(pts, d, step);
  return _closed(pts, box, d, step);
}

ShapeFit? _open(List<Offset> pts, double d, double step) {
  final s = pts.first, e = pts.last;
  final chord = (e - s).distance;
  var far = 0.0;
  var farAt = s;
  for (final p in pts) {
    final dev = _distToLine(p, s, e);
    if (dev > far) {
      far = dev;
      farAt = p;
    }
  }
  if (chord > .2 * d && far < .07 * chord) {
    return (shape: InkShape.line, points: _polyline([s, e], step));
  }
  final v = _rdp(pts, .09 * d);
  // Tick: down to a low point, then a longer stroke up to the right.
  if (v.length == 3) {
    final a = v[0], b = v[1], c = v[2];
    final ab = (b - a).distance, bc = (c - b).distance;
    if (b.dy > a.dy && b.dy > c.dy && a.dx < b.dx && b.dx < c.dx) {
      if (bc > 1.2 * ab && c.dy < b.dy - .4 * bc) {
        return (shape: InkShape.check, points: _polyline([a, b, c], step));
      }
    }
  }
  // Arrow: a shaft, then both barbs drawn through the tip.
  if (v.length == 5) {
    final tail = v[0], tip = v[1];
    final shaft = (tip - tail).distance;
    final back = (v[3] - tip).distance;
    final b1 = (v[2] - tip).distance, b2 = (v[4] - tip).distance;
    if (shaft > .5 * d &&
        back < .2 * shaft &&
        b1 < .6 * shaft &&
        b2 < .6 * shaft) {
      return (shape: InkShape.arrow, points: _arrow(tail, tip, step));
    }
  }
  if (chord > .25 * d) {
    // One smooth bend through the point furthest from the chord.
    final ctrl = farAt * 2 - (s + e) / 2;
    final curve = [for (var i = 0; i <= 40; i++) _quad(s, ctrl, e, i / 40)];
    var err = 0.0;
    for (final p in pts) {
      err += _distToPath(p, curve);
    }
    if (err / pts.length < .05 * d) {
      return (shape: InkShape.curve, points: curve);
    }
  }
  return null;
}

ShapeFit? _closed(List<Offset> pts, Rect box, double d, double step) {
  final w = box.width, h = box.height;
  if (math.min(w, h) < .12 * d) return null;
  final c = box.center;
  final aspect = w / h;

  final heart = _heart(pts, box);
  if (heart != null) return (shape: InkShape.heart, points: heart);

  final corners = _turns(_rdp([...pts, pts.first], .07 * d));

  // Star: ten turns that swap between far and near the middle.
  if (corners.length >= 9 && corners.length <= 11) {
    final r = [for (final p in corners) (p - c).distance];
    final big = r.reduce(math.max), small = r.reduce(math.min);
    if (small < .65 * big) {
      final top = corners.reduce((a, b) => a.dy < b.dy ? a : b);
      final start = math.atan2(top.dy - c.dy, top.dx - c.dx);
      return (
        shape: InkShape.star,
        points: _polyline([
          for (var i = 0; i <= 10; i++)
            c +
                Offset.fromDirection(
                  start + i * math.pi / 5,
                  i.isEven ? big : big * .42,
                ),
        ], step),
      );
    }
  }

  // Box family: nearly every point near the edge of the bounds.
  var near = 0;
  var edgeSum = 0.0;
  for (final p in pts) {
    final edge = math.min(
      math.min((p.dx - box.left).abs(), (p.dx - box.right).abs()),
      math.min((p.dy - box.top).abs(), (p.dy - box.bottom).abs()),
    );
    edgeSum += edge;
    if (edge < .07 * d) near++;
  }

  // Oval: every point near the ellipse that fills the box.
  var err = 0.0;
  for (final p in pts) {
    final x = (p.dx - c.dx) / (w / 2), y = (p.dy - c.dy) / (h / 2);
    err += (math.sqrt(x * x + y * y) - 1).abs();
  }
  err /= pts.length;
  // A box drawn with soft corners can pass as an oval: the closer fit wins.
  final boxy =
      edgeSum / pts.length < .7 * err * (w + h) / 4 && near / pts.length > .85;
  if (err < .1 && corners.length != 3 && !boxy) {
    final round = aspect > .8 && aspect < 1.25;
    final rx = round ? (w + h) / 4 : w / 2;
    final ry = round ? (w + h) / 4 : h / 2;
    return (
      shape: round ? InkShape.circle : InkShape.ellipse,
      points: [
        for (var i = 0; i <= 64; i++)
          c +
              Offset(
                rx * math.cos(-math.pi / 2 + i * 2 * math.pi / 64),
                ry * math.sin(-math.pi / 2 + i * 2 * math.pi / 64),
              ),
      ],
    );
  }

  if (corners.length == 3) {
    return (
      shape: InkShape.triangle,
      points: _polyline([...corners, corners.first], step),
    );
  }

  if (near / pts.length > .85 && corners.length >= 4 && corners.length <= 8) {
    // Corners cut off by the pen mean a rounded box.
    var cut = 0.0;
    for (final k in [
      box.topLeft,
      box.topRight,
      box.bottomRight,
      box.bottomLeft,
    ]) {
      cut += pts.map((p) => (p - k).distance).reduce(math.min);
    }
    cut /= 4;
    final m = math.min(w, h);
    if (cut > .07 * m) {
      return (shape: InkShape.rounded, points: _roundedBox(box, m * .22, step));
    }
    if (aspect > .85 && aspect < 1.18) {
      final side = (w + h) / 2;
      final sq = Rect.fromCenter(center: c, width: side, height: side);
      return (
        shape: InkShape.square,
        points: _polyline([
          sq.topLeft,
          sq.topRight,
          sq.bottomRight,
          sq.bottomLeft,
          sq.topLeft,
        ], step),
      );
    }
    return (
      shape: InkShape.rectangle,
      points: _polyline([
        box.topLeft,
        box.topRight,
        box.bottomRight,
        box.bottomLeft,
        box.topLeft,
      ], step),
    );
  }
  return null;
}

/// A heart: a dip in the middle of the top edge, a point at the bottom.
List<Offset>? _heart(List<Offset> pts, Rect box) {
  final w = box.width, h = box.height;
  final cx = box.center.dx;
  final bottom = pts.reduce((a, b) => a.dy > b.dy ? a : b);
  if ((bottom.dx - cx).abs() > .18 * w) return null;
  // In the upper half, the point nearest the middle sits well below the
  // tops of the two lobes.
  final upper = [
    for (final p in pts)
      if (p.dy < box.center.dy) p,
  ];
  if (upper.isEmpty) return null;
  final dip = upper
      .reduce((a, b) => (a.dx - cx).abs() < (b.dx - cx).abs() ? a : b)
      .dy;
  if (dip - box.top < .14 * h || dip - box.top > .5 * h) return null;
  final left = [
    for (final p in pts)
      if (p.dx < cx - .2 * w) p.dy,
  ];
  final right = [
    for (final p in pts)
      if (p.dx > cx + .2 * w) p.dy,
  ];
  if (left.isEmpty || right.isEmpty) return null;
  if (left.reduce(math.min) - box.top > .2 * h) return null;
  if (right.reduce(math.min) - box.top > .2 * h) return null;
  // Classic heart curve, scaled into the box, starting at the dip.
  final raw = [
    for (var i = 0; i <= 72; i++)
      () {
        final t = math.pi + i * 2 * math.pi / 72;
        final s = math.sin(t);
        return Offset(
          16 * s * s * s,
          -(13 * math.cos(t) -
              5 * math.cos(2 * t) -
              2 * math.cos(3 * t) -
              math.cos(4 * t)),
        );
      }(),
  ];
  final rb = _bounds(raw);
  return [
    for (final p in raw)
      Offset(
        box.left + (p.dx - rb.left) / rb.width * w,
        box.top + (p.dy - rb.top) / rb.height * h,
      ),
  ];
}

List<Offset> _arrow(Offset tail, Offset tip, double step) {
  final dir = (tip - tail).direction;
  final len = (tip - tail).distance * .24;
  final b1 = tip + Offset.fromDirection(dir + math.pi - .5, len);
  final b2 = tip + Offset.fromDirection(dir + math.pi + .5, len);
  return _polyline([tail, tip, b1, tip, b2], step);
}

List<Offset> _roundedBox(Rect r, double rad, double step) {
  final out = <Offset>[];
  void arc(Offset c, double from) {
    for (var i = 0; i <= 8; i++) {
      out.add(c + Offset.fromDirection(from + i * math.pi / 16, rad));
    }
  }

  arc(Offset(r.right - rad, r.top + rad), -math.pi / 2);
  arc(Offset(r.right - rad, r.bottom - rad), 0);
  arc(Offset(r.left + rad, r.bottom - rad), math.pi / 2);
  arc(Offset(r.left + rad, r.top + rad), math.pi);
  out.add(out.first);
  return _polyline(out, step);
}

/// Points along straight segments, with each corner given twice so the
/// smoothed renderer keeps it sharp.
List<Offset> _polyline(List<Offset> corners, double step) {
  final out = <Offset>[corners.first];
  for (var i = 1; i < corners.length; i++) {
    final a = corners[i - 1], b = corners[i];
    final n = math.max(1, ((b - a).distance / step).ceil());
    for (var k = 1; k <= n; k++) {
      out.add(Offset.lerp(a, b, k / n)!);
    }
    out.add(b);
  }
  return out;
}

Offset _quad(Offset a, Offset c, Offset b, double t) {
  final u = 1 - t;
  return a * (u * u) + c * (2 * u * t) + b * (t * t);
}

double _distToLine(Offset p, Offset a, Offset b) {
  final ab = b - a;
  final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
  if (len2 == 0) return (p - a).distance;
  final t = (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / len2).clamp(0.0, 1.0);
  return (p - (a + ab * t)).distance;
}

double _distToPath(Offset p, List<Offset> path) {
  var best = double.infinity;
  for (var i = 1; i < path.length; i++) {
    best = math.min(best, _distToLine(p, path[i - 1], path[i]));
  }
  return best;
}

/// Corners of a closed outline: drop points where the line barely turns
/// (such as where the pen started, mid-edge).
List<Offset> _turns(List<Offset> ring) {
  var v = ring.sublist(0, ring.length - 1);
  var changed = true;
  while (changed && v.length > 3) {
    changed = false;
    for (var i = 0; i < v.length; i++) {
      final a = v[(i - 1 + v.length) % v.length], b = v[i];
      final c = v[(i + 1) % v.length];
      final t1 = (b - a).direction, t2 = (c - b).direction;
      var turn = (t2 - t1).abs();
      if (turn > math.pi) turn = 2 * math.pi - turn;
      if (turn < .45) {
        v = [...v]..removeAt(i);
        changed = true;
        break;
      }
    }
  }
  return v;
}

/// Ramer–Douglas–Peucker: the few points that keep the outline.
List<Offset> _rdp(List<Offset> pts, double eps) {
  if (pts.length < 3) return [...pts];
  var far = 0.0;
  var at = 0;
  for (var i = 1; i < pts.length - 1; i++) {
    final dev = _distToLine(pts[i], pts.first, pts.last);
    if (dev > far) {
      far = dev;
      at = i;
    }
  }
  if (far <= eps) return [pts.first, pts.last];
  final left = _rdp(pts.sublist(0, at + 1), eps);
  final right = _rdp(pts.sublist(at), eps);
  return [...left.sublist(0, left.length - 1), ...right];
}

List<Offset> _dedupe(List<Offset> pts) {
  final out = <Offset>[];
  for (final p in pts) {
    if (out.isEmpty || (p - out.last).distance > 1e-6) out.add(p);
  }
  return out;
}

Rect _bounds(List<Offset> pts) {
  var l = pts.first.dx, r = l, t = pts.first.dy, b = t;
  for (final p in pts) {
    l = math.min(l, p.dx);
    r = math.max(r, p.dx);
    t = math.min(t, p.dy);
    b = math.max(b, p.dy);
  }
  return Rect.fromLTRB(l, t, r, b);
}
