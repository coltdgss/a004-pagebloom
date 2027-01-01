// © 2026 G-SS CO.,LTD
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'room_furniture.dart';
import 'room_ink.dart';
import 'room_model.dart';

/// Size steps of a piece: small, normal, big.
const roomSizes = [.78, 1.0, 1.28];

/// A004-CR-056 isometric room (Owner pick 2026-12-31): a diamond floor on a
/// thin base, a left wall (plane u = 0) and a right wall (plane v = 0) that
/// meet at the back corner. Floor units: the floor side is 1.
///
/// With [inside] (CR-058, the colour-it-in room) the same room is seen in
/// perspective from a low eye in front of the open corner, like a hand-drawn
/// colouring page: floor, two walls and the ceiling; nearer is bigger.
class IsoRoom {
  IsoRoom(Size s, {this.inside = false}) : size = s {
    k = s.width / 2 * .94;
    zk = k * .92;
    wallH = RoomLayout.wallHeight * zk;
    final total = wallH + k + base * zk;
    corner = Offset(s.width / 2, (s.height - total) / 2 + wallH);
    if (inside) _fit();
  }

  final Size size;
  final bool inside;

  /// Screen pixels per floor unit, horizontally (half the diamond's width).
  late final double k;

  /// Screen pixels per height unit.
  late final double zk;

  /// The back corner of the floor.
  late final Offset corner;
  late final double wallH;

  /// Thickness of the floor base and of the walls, in floor units.
  static const base = .045;
  static const wallT = .035;

  // ---- perspective (inside) ---------------------------------------------
  static const _cam = (1.62, 1.62, .5);
  static const eyeZ = .5;
  late final double _scale;
  late final Offset _shift;

  /// Camera axes: right, up, forward (looking at the back corner).
  static final _axes = () {
    const t = (.1, .1, .36);
    var f = (t.$1 - _cam.$1, t.$2 - _cam.$2, t.$3 - _cam.$3);
    final fl = math.sqrt(f.$1 * f.$1 + f.$2 * f.$2 + f.$3 * f.$3);
    f = (f.$1 / fl, f.$2 / fl, f.$3 / fl);
    var r = (-f.$2, f.$1, 0.0);
    final rl = math.sqrt(r.$1 * r.$1 + r.$2 * r.$2);
    r = (r.$1 / rl, r.$2 / rl, 0.0);
    final up = (
      r.$2 * f.$3 - r.$3 * f.$2,
      r.$3 * f.$1 - r.$1 * f.$3,
      r.$1 * f.$2 - r.$2 * f.$1,
    );
    return (r, up, f);
  }();

  static Offset _raw(double u, double v, double z) {
    final d = (u - _cam.$1, v - _cam.$2, z - _cam.$3);
    final (r, up, f) = _axes;
    double dot((double, double, double) a) =>
        d.$1 * a.$1 + d.$2 * a.$2 + d.$3 * a.$3;
    final depth = math.max(dot(f), .05);
    return Offset(dot(r) / depth, dot(up) / depth);
  }

  void _fit() {
    const hz = RoomLayout.wallHeight;
    final pts = [
      for (final (u, v, z) in const [
        (0.0, 0.0, 0.0),
        (1.0, 0.0, 0.0),
        (0.0, 1.0, 0.0),
        (1.0, 1.0, 0.0),
        (0.0, 0.0, hz),
        (1.0, 0.0, hz),
        (0.0, 1.0, hz),
      ])
        _raw(u, v, z),
    ];
    var box = Rect.fromPoints(pts.first, pts.first);
    for (final p in pts) {
      box = box.expandToInclude(Rect.fromPoints(p, p));
    }
    _scale = math.min(
      size.width * .97 / box.width,
      size.height * .97 / box.height,
    );
    _shift = size.center(Offset.zero) - box.center * _scale;
  }

  /// Length of one wall on screen (isometric).
  double get wallLen => k * math.sqrt(1.25);

  Offset project(double u, double v, double z) => inside
      ? _raw(u, v, z) * _scale + _shift
      : corner + Offset(k * (u - v), k / 2 * (u + v) - z * zk);

  /// Screen pixels per floor unit near a point (k in the isometric room).
  double unitAt(double u, double v, double z) {
    if (!inside) return k;
    const e = .02;
    return (project(u + e, v, z) - project(u - e, v, z)).distance /
        (2 * e) /
        1.118;
  }

  /// A wall position [s] (0 = front end of the left wall, .5 = the corner,
  /// 1 = front end of the right wall) at height share [h] (0 = top,
  /// 1 = floor), in room units, with the direction along the wall.
  ((double, double, double), (double, double)) wall3(double s, double h) {
    final top = RoomLayout.wallHeight * (1 - h);
    if (s < .5) return ((0.0, 1 - s / .5, top), (0.0, -1.0));
    return (((s - .5) / .5, 0.0, top), (1.0, 0.0));
  }

  /// Floor units → screen, and back near a point: for drags.
  (double, double) floorDelta(double u, double v, Offset d) {
    const e = .01;
    final o = project(u, v, 0);
    final a = (project(u + e, v, 0) - o) / e;
    final b = (project(u, v + e, 0) - o) / e;
    final det = a.dx * b.dy - a.dy * b.dx;
    if (det.abs() < 1e-9) return (0, 0);
    return (
      (d.dx * b.dy - d.dy * b.dx) / det,
      (a.dx * d.dy - a.dy * d.dx) / det,
    );
  }
}

/// Paints one piece; returns its screen bounds. With [canvas] null it only
/// measures (hit tests). With [ink] the piece is line art (CR-057), in white
/// or in its crayon.
Rect paintPiece(Canvas? canvas, IsoRoom g, RoomPiece p, {bool ink = false}) {
  final f = furnitureById(p.id);
  if (f == null) return Rect.zero;
  if (ink && canvas != null) {
    final t = p.tint;
    canvas = InkCanvas(
      canvas,
      fill: t == null ? null : roomCrayons[t],
      sketch: g.inside,
    );
  }
  final sc = roomSizes[p.size.clamp(0, 2)];
  if (f.zone == RoomZone.wall) {
    // The art lies on the wall plane: an affine map at its centre (exact in
    // the isometric room, close enough in perspective for a small piece).
    final w = f.width * g.wallLen * sc;
    final h = w * f.aspect;
    final w3 = f.width * sc, h3 = w3 * f.aspect * 1.118 / .92;
    final ((cu, cv, cz), (du, dv)) = g.wall3(p.x, p.y);
    final ctr = g.project(cu, cv, cz);
    final ax =
        (g.project(cu + du * w3 / 2, cv + dv * w3 / 2, cz) -
            g.project(cu - du * w3 / 2, cv - dv * w3 / 2, cz)) /
        w;
    final ay =
        (g.project(cu, cv, cz - h3 / 2) - g.project(cu, cv, cz + h3 / 2)) / h;
    final local = Rect.fromCenter(center: Offset.zero, width: w, height: h);
    if (canvas != null) {
      canvas.save();
      canvas.transform(
        (Matrix4.identity()
              ..setEntry(0, 0, ax.dx)
              ..setEntry(1, 0, ax.dy)
              ..setEntry(0, 1, ay.dx)
              ..setEntry(1, 1, ay.dy)
              ..setEntry(0, 3, ctr.dx)
              ..setEntry(1, 3, ctr.dy))
            .storage,
      );
      // Soft shadow on the wall.
      canvas.drawRect(
        local.shift(const Offset(2, 3)),
        Paint()
          ..color = const Color(0x22000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      if (p.flipped) canvas.scale(-1, 1);
      f.paint!(canvas, local);
      // The colouring page's softer touches: curtains on a rod.
      if (g.inside && f.id == 'window') _curtains(canvas, local);
      canvas.restore();
    }
    Offset t(double x, double y) => ctr + ax * x + ay * y;
    final cs = [
      t(-w / 2, -h / 2),
      t(w / 2, -h / 2),
      t(w / 2, h / 2),
      t(-w / 2, h / 2),
    ];
    var r = Rect.fromPoints(cs[0], cs[1]);
    for (final c in cs) {
      r = r.expandToInclude(Rect.fromPoints(c, c));
    }
    return r;
  }
  final (fu, fv) = p.flipped ? (f.depth, f.width) : (f.width, f.depth);
  final u0 = p.x - fu * sc / 2, v0 = p.y - fv * sc / 2;
  (double, double, double) map(double u, double v, double z) => p.flipped
      ? (u0 + v * sc, v0 + u * sc, z * sc)
      : (u0 + u * sc, v0 + v * sc, z * sc);
  if (canvas != null && !f.flat) {
    // Contact shadow: the footprint, soft, on the floor.
    canvas.drawPath(
      (Path()..addPolygon([
            g.project(u0, v0, 0),
            g.project(u0 + fu * sc, v0, 0),
            g.project(u0 + fu * sc, v0 + fv * sc, 0),
            g.project(u0, v0 + fv * sc, 0),
          ], true))
          .shift(const Offset(2, 2)),
      Paint()
        ..color = const Color(0x2E000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
  }
  final pen = g.inside
      ? IsoPen(
          canvas,
          map,
          g.project,
          g.k * sc,
          unitAt: (a, b, c) => g.unitAt(a, b, c) * sc,
          eye: IsoRoom.eyeZ,
          soft: true,
        )
      : IsoPen(canvas, map, g.project, g.k * sc);
  f.iso!(pen);
  return pen.bounds ?? Rect.zero;
}

/// Curtains drawn round a window in the colour-it-in room: a rod with round
/// ends, two gathered panels with folds and tie-backs, a ruffled valance.
void _curtains(Canvas c, Rect r) {
  const cloth = Color(0xFFE9DFCF);
  final ink = Paint()
    ..color = const Color(0xFF000000)
    ..style = PaintingStyle.stroke
    ..strokeWidth = .8;
  final w = r.width, h = r.height;
  final rodY = r.top - h * .06;
  // Rod.
  c.drawRRect(
    RRect.fromLTRBR(
      r.left - w * .2,
      rodY - 1.6,
      r.right + w * .2,
      rodY + 1.6,
      const Radius.circular(2),
    ),
    Paint()..color = const Color(0xFF8E5F35),
  );
  for (final x in [r.left - w * .22, r.right + w * .22]) {
    c.drawCircle(
      Offset(x, rodY),
      2.8,
      Paint()..color = const Color(0xFF8E5F35),
    );
  }
  // Panels: wide at the rod, pinched at the tie-back, flaring below.
  for (final side in [-1.0, 1.0]) {
    final outer = side < 0 ? r.left - w * .17 : r.right + w * .17;
    final inner = side < 0 ? r.left + w * .2 : r.right - w * .2;
    final tieX = side < 0 ? r.left - w * .02 : r.right + w * .02;
    final tieY = r.top + h * .62;
    final hem = r.bottom + h * .12;
    final path = Path()
      ..moveTo(outer, rodY)
      ..lineTo(inner, rodY)
      ..quadraticBezierTo(inner - side * w * .02, tieY - h * .2, tieX, tieY)
      ..quadraticBezierTo(
        tieX + side * w * .06,
        hem - h * .1,
        inner - side * w * .06,
        hem,
      )
      ..lineTo(outer + side * w * .02, hem)
      ..quadraticBezierTo(outer - side * w * .04, tieY, outer, rodY)
      ..close();
    c.drawPath(path, Paint()..color = cloth);
    // Folds.
    for (final t in [.3, .6]) {
      final x0 = outer + (inner - outer) * t;
      c.drawPath(
        Path()
          ..moveTo(x0, rodY + 2)
          ..quadraticBezierTo(
            x0 + (tieX - x0) * .5,
            tieY - h * .15,
            tieX + side * w * .02 * t,
            tieY - 2,
          ),
        ink,
      );
      c.drawPath(
        Path()
          ..moveTo(tieX + side * w * .02, tieY + 3)
          ..quadraticBezierTo(x0, hem - h * .15, x0 - side * w * .01, hem - 1),
        ink,
      );
    }
    // Tie-back.
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(tieX - side * w * .03, tieY),
          width: w * .16,
          height: 3.2,
        ),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFC9785B),
    );
  }
  // Valance: a soft ruffled band.
  final v = Path()..moveTo(r.left - w * .17, rodY);
  final n = 6;
  final step = (w * 1.34) / n;
  v.lineTo(r.right + w * .17, rodY);
  v.lineTo(r.right + w * .17, rodY + h * .1);
  for (var i = n; i > 0; i--) {
    final x1 = r.left - w * .17 + step * (i - 1);
    v.quadraticBezierTo(x1 + step / 2, rodY + h * .16, x1, rodY + h * .1);
  }
  v.close();
  c.drawPath(v, Paint()..color = cloth);
}

/// The order pieces are drawn in: wall pieces, flat floor pieces, then
/// floor pieces from back to front (isometric depth).
List<int> roomDrawOrder(RoomLayout l) {
  final idx = List.generate(l.pieces.length, (i) => i);
  int rank(int i) {
    final f = furnitureById(l.pieces[i].id);
    if (f == null || f.zone == RoomZone.wall) return 0;
    return f.flat ? 1 : 2;
  }

  idx.sort((a, b) {
    final r = rank(a).compareTo(rank(b));
    if (r != 0) return r;
    if (rank(a) == 2) {
      final pa = l.pieces[a], pb = l.pieces[b];
      final d = (pa.x + pa.y).compareTo(pb.x + pb.y);
      if (d != 0) return d;
    }
    return a.compareTo(b);
  });
  return idx;
}

/// Index of the topmost piece under [at], or null.
int? roomHit(RoomLayout l, Size s, Offset at) {
  final g = IsoRoom(s, inside: l.lineArt);
  for (final i in roomDrawOrder(l).reversed) {
    if (paintPiece(null, g, l.pieces[i]).inflate(4).contains(at)) return i;
  }
  return null;
}

Rect roomPieceRect(RoomPiece p, Size s, {bool inside = false}) =>
    paintPiece(null, IsoRoom(s, inside: inside), p);

/// Moves [p] by a finger [delta] on screen: floor pieces slide on the floor
/// grid, wall pieces slide along the wall (and round the corner).
RoomPiece roomDrag(RoomPiece p, Offset delta, Size s, {bool inside = false}) {
  final g = IsoRoom(s, inside: inside);
  final f = furnitureById(p.id);
  if (f == null) return p;
  if (inside) return _dragInside(g, f, p, delta);
  if (f.zone == RoomZone.floor) {
    final a = delta.dx / g.k, b = 2 * delta.dy / g.k;
    return RoomLayout.place(
      p.copyWith(x: p.x + (a + b) / 2, y: p.y + (b - a) / 2),
    );
  }
  final left = p.x < .5;
  final dyLocal = delta.dy + (left ? .5 : -.5) * delta.dx;
  return RoomLayout.place(
    p.copyWith(x: p.x + delta.dx / (2 * g.k), y: p.y + dyLocal / g.wallH),
  );
}

/// The part of the room (a wall or the floor) under [at], or null.
RoomPart? roomPartAt(Size s, Offset at, {bool inside = false}) {
  final g = IsoRoom(s, inside: inside);
  if (inside) return _partInside(g, at);
  final d = at - g.corner;
  const hz = RoomLayout.wallHeight;
  bool onWall(double a, double z) => a >= 0 && a <= 1 && z >= 0 && z <= hz;
  // Floor: d = (k(u - v), k/2 (u + v)).
  final a = d.dx / g.k, b = 2 * d.dy / g.k;
  final u = (a + b) / 2, v = (b - a) / 2;
  if (u >= 0 && u <= 1 && v >= 0 && v <= 1) return RoomPart.floor;
  // Left wall (u = 0): d = (-k v, k/2 v - z zk).
  final lv = -d.dx / g.k;
  if (onWall(lv, (g.k / 2 * lv - d.dy) / g.zk)) return RoomPart.wallLeft;
  final ru = d.dx / g.k;
  if (onWall(ru, (g.k / 2 * ru - d.dy) / g.zk)) return RoomPart.wallRight;
  return null;
}

RoomPiece _dragInside(IsoRoom g, Furniture f, RoomPiece p, Offset delta) {
  if (f.zone == RoomZone.floor) {
    final (du, dv) = g.floorDelta(p.x, p.y, delta);
    return RoomLayout.place(p.copyWith(x: p.x + du, y: p.y + dv));
  }
  // Along the wall and up/down, from the local screen axes of the wall.
  const e = .01;
  final ((u, v, z), (wu, wv)) = g.wall3(p.x, p.y);
  final o = g.project(u, v, z);
  // One step of s is half a wall (2 floor units per s).
  final a = (g.project(u + wu * 2 * e, v + wv * 2 * e, z) - o) / e;
  final b = (g.project(u, v, z - RoomLayout.wallHeight * e) - o) / e;
  final det = a.dx * b.dy - a.dy * b.dx;
  if (det.abs() < 1e-9) return p;
  final ds = (delta.dx * b.dy - delta.dy * b.dx) / det;
  final dh = (a.dx * delta.dy - a.dy * delta.dx) / det;
  return RoomLayout.place(p.copyWith(x: p.x + ds, y: p.y + dh));
}

/// Solves project(a, b) = [at] on one plane, from the middle (perspective).
(double, double)? _solve(Offset Function(double a, double b) f, Offset at) {
  var a = .5, b = .5;
  const e = .005;
  for (var i = 0; i < 12; i++) {
    final o = f(a, b);
    final r = at - o;
    if (r.distance < .2) break;
    final ja = (f(a + e, b) - o) / e, jb = (f(a, b + e) - o) / e;
    final det = ja.dx * jb.dy - ja.dy * jb.dx;
    if (det.abs() < 1e-9) return null;
    a += ((r.dx * jb.dy - r.dy * jb.dx) / det).clamp(-.5, .5);
    b += ((ja.dx * r.dy - ja.dy * r.dx) / det).clamp(-.5, .5);
  }
  return (a, b);
}

RoomPart? _partInside(IsoRoom g, Offset at) {
  const hz = RoomLayout.wallHeight;
  bool unit(double x) => x >= 0 && x <= 1;
  final fl = _solve((u, v) => g.project(u, v, 0), at);
  if (fl != null && unit(fl.$1) && unit(fl.$2)) return RoomPart.floor;
  final lw = _solve((v, z) => g.project(0, v, z * hz), at);
  if (lw != null && unit(lw.$1) && unit(lw.$2)) return RoomPart.wallLeft;
  final rw = _solve((u, z) => g.project(u, 0, z * hz), at);
  if (rw != null && unit(rw.$1) && unit(rw.$2)) return RoomPart.wallRight;
  final ce = _solve((u, v) => g.project(u, v, hz), at);
  if (ce != null && ce.$1 >= 0 && ce.$2 >= 0 && math.min(ce.$1, ce.$2) <= .24) {
    return RoomPart.ceiling;
  }
  return null;
}

/// The colour-it-in room seen from inside (CR-058): floor boards running
/// to the back, two walls with a skirting and a cornice, a strip of ceiling
/// with a round light. Lines are hand-drawn by [InkCanvas].
void _paintInside(Canvas canvas, IsoRoom g, RoomLayout l) {
  const hz = RoomLayout.wallHeight;
  Offset p(double u, double v, double z) => g.project(u, v, z);
  Path poly(List<Offset> pts) => Path()..addPolygon(pts, true);
  final ink = l.lineArt ? InkCanvas(canvas, sketch: true) : null;
  final Canvas c = ink ?? canvas;
  void part(RoomPart? r) => ink?.fill = r == null ? null : l.tintOf(r);
  Paint fill(Color col) => Paint()..color = col;
  final wall = ink != null ? const Color(0xFFE4E4E4) : l.wallColor;
  final fl = ink != null ? const Color(0xFFD2D2D2) : l.floorColor;
  Color dim(Color col, double d) =>
      Color.lerp(col, const Color(0xFF000000), d)!;
  final line = Paint()
    ..color = const Color(0xFF000000)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1;
  final thin = Paint()
    ..color = const Color(0xFF000000)
    ..style = PaintingStyle.stroke
    ..strokeWidth = .7;

  // Floor and its boards (spacing a little uneven, as drawn by hand).
  part(RoomPart.floor);
  final floor = poly([p(0, 0, 0), p(1, 0, 0), p(1, 1, 0), p(0, 1, 0)]);
  c.drawPath(floor, fill(fl));
  c.save();
  c.clipPath(floor);
  const boards = [.11, .23, .33, .46, .57, .69, .8, .9];
  for (final u in boards) {
    c.drawLine(p(u, 0, 0), p(u, 1, 0), thin);
  }
  // A few board ends.
  for (final (u, v) in const [
    (.11, .3),
    (.46, .62),
    (.69, .18),
    (.23, .8),
    (.8, .55),
  ]) {
    c.drawLine(p(u, v, 0), p(u + .11, v, 0), thin);
  }
  c.restore();
  // Walls.
  part(RoomPart.wallLeft);
  c.drawPath(
    poly([p(0, 1, 0), p(0, 0, 0), p(0, 0, hz), p(0, 1, hz)]),
    fill(dim(wall, .06)),
  );
  c.drawPath(
    poly([p(0, 1, 0), p(0, 0, 0), p(0, 0, .03), p(0, 1, .03)]),
    fill(wall),
  );
  part(RoomPart.wallRight);
  c.drawPath(
    poly([p(0, 0, 0), p(1, 0, 0), p(1, 0, hz), p(0, 0, hz)]),
    fill(wall),
  );
  c.drawPath(
    poly([p(0, 0, 0), p(1, 0, 0), p(1, 0, .03), p(0, 0, .03)]),
    fill(wall),
  );
  // Ceiling strip with a cornice and a round light.
  part(RoomPart.ceiling);
  c.drawPath(
    poly([
      p(0, 0, hz),
      p(1.2, 0, hz),
      p(1.2, .24, hz),
      p(.24, .24, hz),
      p(.24, 1.2, hz),
      p(0, 1.2, hz),
    ]),
    fill(const Color(0xFFF2F2F2)),
  );
  for (final d in const [.035, .06]) {
    c.drawLine(p(d, d, hz), p(1.2, d, hz), line);
    c.drawLine(p(d, d, hz), p(d, 1.2, hz), line);
  }
  final lc = p(.13, .13, hz);
  final lr = g.unitAt(.13, .13, hz) * .05;
  c.drawOval(
    Rect.fromCenter(
      center: lc + Offset(0, lr * .1),
      width: lr * 2.4,
      height: lr * .9,
    ),
    fill(const Color(0xFFFFFFFF)),
  );
  c.drawOval(
    Rect.fromCenter(
      center: lc + Offset(0, lr * .1),
      width: lr * 1.4,
      height: lr * .5,
    ),
    line,
  );
  // The corner and the cut ends of the walls.
  part(null);
  c.drawLine(p(0, 0, 0), p(0, 0, hz), line);
  c.drawLine(p(0, 1, 0), p(0, 1, hz), line);
  c.drawLine(p(1, 0, 0), p(1, 0, hz), line);
}

void paintRoom(Canvas canvas, IsoRoom g, RoomLayout l) {
  if (g.inside) return _paintInside(canvas, g, l);
  const hz = RoomLayout.wallHeight;
  const t = IsoRoom.wallT, b = IsoRoom.base;
  Offset p(double u, double v, double z) => g.project(u, v, z);
  Path poly(List<Offset> pts) => Path()..addPolygon(pts, true);
  // Line art (CR-057): neutral greys give the shading, crayons the colour.
  final ink = l.lineArt ? InkCanvas(canvas) : null;
  final Canvas c = ink ?? canvas;
  void part(RoomPart? r) => ink?.fill = r == null ? null : l.tintOf(r);
  final wall = ink != null ? const Color(0xFFE4E4E4) : l.wallColor;
  final fl = ink != null ? const Color(0xFFD2D2D2) : l.floorColor;
  Color dim(Color col, double d) =>
      Color.lerp(col, const Color(0xFF000000), d)!;
  Color lift(Color col, double d) =>
      Color.lerp(col, const Color(0xFFFFFFFF), d)!;
  Paint fill(Color col) => Paint()..color = col;

  // Ground shadow under the whole room.
  c.drawOval(
    Rect.fromCenter(
      center: p(.5, .5, -b) + Offset(0, g.k * .22),
      width: g.k * 2.05,
      height: g.k * .9,
    ),
    Paint()
      ..color = const Color(0x22000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
  );
  // Floor base: the two front faces.
  part(RoomPart.floor);
  c.drawPath(
    poly([p(-t, 1, 0), p(1, 1, 0), p(1, 1, -b), p(-t, 1, -b)]),
    fill(dim(fl, .3)),
  );
  c.drawPath(
    poly([p(1, -t, 0), p(1, 1, 0), p(1, 1, -b), p(1, -t, -b)]),
    fill(dim(fl, .42)),
  );
  // Floor top.
  final floor = poly([p(0, 0, 0), p(1, 0, 0), p(1, 1, 0), p(0, 1, 0)]);
  c.drawPath(
    floor,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [dim(fl, .1), fl],
      ).createShader(floor.getBounds()),
  );
  c.save();
  c.clipPath(floor);
  final board = Paint()
    ..color = const Color(0x1F000000)
    ..strokeWidth = 1;
  // Line art: the boards are thin ink lines to colour between.
  final boards = ink == null ? c : canvas;
  if (ink != null) {
    board
      ..color = roomInkColor.withValues(alpha: .55)
      ..strokeWidth = .9;
  }
  for (var i = 1; i < 8; i++) {
    boards.drawLine(p(i / 8, 0, 0), p(i / 8, 1, 0), board);
  }
  if (l.floor == 2 && ink == null) {
    // Pale tile: a grid both ways.
    for (var i = 1; i < 8; i++) {
      c.drawLine(p(0, i / 8, 0), p(1, i / 8, 0), board);
    }
  }
  c.restore();
  // Walls.
  part(RoomPart.wallLeft);
  c.drawPath(
    poly([p(0, 1, 0), p(0, 0, 0), p(0, 0, hz), p(0, 1, hz)]),
    fill(dim(wall, .07)),
  );
  final right = poly([p(0, 0, 0), p(1, 0, 0), p(1, 0, hz), p(0, 0, hz)]);
  part(RoomPart.wallRight);
  c.drawPath(
    right,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [lift(wall, .1), wall],
      ).createShader(right.getBounds()),
  );
  // Skirting and the corner line.
  final skirt = lift(wall, .45);
  part(RoomPart.wallLeft);
  c.drawPath(
    poly([p(.002, 1, 0), p(.002, 0, 0), p(.002, 0, .03), p(.002, 1, .03)]),
    fill(dim(skirt, .06)),
  );
  part(RoomPart.wallRight);
  c.drawPath(
    poly([p(0, .002, 0), p(1, .002, 0), p(1, .002, .03), p(0, .002, .03)]),
    fill(skirt),
  );
  c.drawLine(
    p(0, 0, 0),
    p(0, 0, hz),
    Paint()
      ..color = const Color(0x1A000000)
      ..strokeWidth = 1,
  );
  // Wall caps and the cut ends of the walls.
  final cap = lift(wall, .55);
  part(RoomPart.wallLeft);
  c.drawPath(
    poly([p(-t, 1, hz), p(-t, -t, hz), p(0, 0, hz), p(0, 1, hz)]),
    fill(cap),
  );
  part(RoomPart.wallRight);
  c.drawPath(
    poly([p(-t, -t, hz), p(1, -t, hz), p(1, 0, hz), p(0, 0, hz)]),
    fill(cap),
  );
  part(RoomPart.wallLeft);
  c.drawPath(
    poly([p(-t, 1, -b), p(0, 1, -b), p(0, 1, hz), p(-t, 1, hz)]),
    fill(dim(wall, .25)),
  );
  part(RoomPart.wallRight);
  c.drawPath(
    poly([p(1, -t, -b), p(1, 0, -b), p(1, 0, hz), p(1, -t, hz)]),
    fill(dim(wall, .32)),
  );
}

/// The room and its pieces, with an outline on the selected piece.
class RoomPainter extends CustomPainter {
  RoomPainter(this.layout, {this.selected, this.selectColor});

  final RoomLayout layout;
  final int? selected;
  final Color? selectColor;

  @override
  void paint(Canvas canvas, Size s) {
    final g = IsoRoom(s, inside: layout.lineArt);
    paintRoom(canvas, g, layout);
    Rect? sel;
    for (final i in roomDrawOrder(layout)) {
      final r = paintPiece(canvas, g, layout.pieces[i], ink: layout.lineArt);
      if (i == selected) sel = r;
    }
    if (sel != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(sel.inflate(5), const Radius.circular(8)),
        Paint()
          ..color = selectColor ?? const Color(0xFF3D6FB6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(RoomPainter old) =>
      old.layout != layout ||
      old.selected != selected ||
      old.selectColor != selectColor;
}

/// One piece alone, for the tray: wall art flat, floor pieces in 3D.
class PiecePreviewPainter extends CustomPainter {
  PiecePreviewPainter(this.furniture, {this.lineArt = false});
  final Furniture furniture;
  final bool lineArt;

  @override
  void paint(Canvas canvas, Size s) {
    final f = furniture;
    if (f.zone == RoomZone.wall) {
      if (lineArt) canvas = InkCanvas(canvas, line: 1, sketch: true);
      final w = math.min(s.width, s.height / f.aspect) * .86;
      f.paint!(
        canvas,
        Rect.fromCenter(
          center: s.center(Offset.zero),
          width: w,
          height: w * f.aspect,
        ),
      );
      return;
    }
    final g = IsoRoom(const Size(400, 533), inside: lineArt);
    final piece = RoomPiece(f.id, x: .5, y: .5);
    final b = paintPiece(null, g, piece);
    if (b.isEmpty) return;
    final scale = math.min(s.width / b.width, s.height / b.height) * .9;
    canvas.save();
    canvas.translate(s.width / 2, s.height / 2);
    canvas.scale(scale);
    canvas.translate(-b.center.dx, -b.center.dy);
    paintPiece(canvas, g, piece, ink: lineArt);
    canvas.restore();
  }

  @override
  bool shouldRepaint(PiecePreviewPainter old) =>
      old.furniture != furniture || old.lineArt != lineArt;
}

/// The room behind a page: a 3:4 room from the top, on a pale wash of the
/// wall colour that runs down the rest of a long page.
class RoomBackdropPainter extends CustomPainter {
  RoomBackdropPainter(this.layout);
  final RoomLayout layout;

  @override
  void paint(Canvas canvas, Size s) {
    if (s.isEmpty) return;
    canvas.drawRect(
      Offset.zero & s,
      Paint()
        ..color = layout.lineArt
            ? const Color(0xFFFBFAF6)
            : Color.lerp(layout.wallColor, const Color(0xFFFFFFFF), .5)!,
    );
    canvas.save();
    canvas.clipRect(Offset.zero & s);
    final g = IsoRoom(Size(s.width, s.width * 4 / 3), inside: layout.lineArt);
    paintRoom(canvas, g, layout);
    for (final i in roomDrawOrder(layout)) {
      paintPiece(canvas, g, layout.pieces[i], ink: layout.lineArt);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(RoomBackdropPainter old) => old.layout != layout;
}
