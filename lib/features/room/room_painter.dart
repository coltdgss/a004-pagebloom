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
class IsoRoom {
  IsoRoom(Size s) : size = s {
    k = s.width / 2 * .94;
    zk = k * .92;
    wallH = RoomLayout.wallHeight * zk;
    final total = wallH + k + base * zk;
    corner = Offset(s.width / 2, (s.height - total) / 2 + wallH);
  }

  final Size size;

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

  /// Length of one wall on screen.
  double get wallLen => k * math.sqrt(1.25);

  Offset project(double u, double v, double z) =>
      corner + Offset(k * (u - v), k / 2 * (u + v) - z * zk);

  /// Screen point and direction along the wall for a wall position [s]
  /// (0 = front end of the left wall, .5 = the corner, 1 = front end of the
  /// right wall) at height share [h] (0 = top, 1 = floor).
  (Offset, Offset) wallAt(double s, double h) {
    final top = RoomLayout.wallHeight * (1 - h);
    if (s < .5) {
      final t = s / .5;
      return (project(0, 1 - t, top), const Offset(.8944, -.4472));
    }
    final t = (s - .5) / .5;
    return (project(t, 0, top), const Offset(.8944, .4472));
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
    canvas = InkCanvas(canvas, fill: t == null ? null : roomCrayons[t]);
  }
  final sc = roomSizes[p.size.clamp(0, 2)];
  if (f.zone == RoomZone.wall) {
    final (ctr, dir) = g.wallAt(p.x, p.y);
    final w = f.width * g.wallLen * sc;
    final h = w * f.aspect;
    final local = Rect.fromCenter(center: Offset.zero, width: w, height: h);
    if (canvas != null) {
      canvas.save();
      canvas.transform(
        (Matrix4.identity()
              ..setEntry(0, 0, dir.dx)
              ..setEntry(1, 0, dir.dy)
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
      canvas.restore();
    }
    final along = dir * (w / 2);
    final half = Offset(0, h / 2);
    return Rect.fromPoints(
      ctr - along - half,
      ctr + along + half,
    ).expandToInclude(Rect.fromPoints(ctr - along + half, ctr + along - half));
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
  final pen = IsoPen(canvas, map, g.project, g.k * sc);
  f.iso!(pen);
  return pen.bounds ?? Rect.zero;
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
  final g = IsoRoom(s);
  for (final i in roomDrawOrder(l).reversed) {
    if (paintPiece(null, g, l.pieces[i]).inflate(4).contains(at)) return i;
  }
  return null;
}

Rect roomPieceRect(RoomPiece p, Size s) => paintPiece(null, IsoRoom(s), p);

/// Moves [p] by a finger [delta] on screen: floor pieces slide on the floor
/// grid, wall pieces slide along the wall (and round the corner).
RoomPiece roomDrag(RoomPiece p, Offset delta, Size s) {
  final g = IsoRoom(s);
  final f = furnitureById(p.id);
  if (f == null) return p;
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
RoomPart? roomPartAt(Size s, Offset at) {
  final g = IsoRoom(s);
  final d = at - g.corner;
  const hz = RoomLayout.wallHeight;
  bool inside(double a, double z) => a >= 0 && a <= 1 && z >= 0 && z <= hz;
  // Floor: d = (k(u - v), k/2 (u + v)).
  final a = d.dx / g.k, b = 2 * d.dy / g.k;
  final u = (a + b) / 2, v = (b - a) / 2;
  if (u >= 0 && u <= 1 && v >= 0 && v <= 1) return RoomPart.floor;
  // Left wall (u = 0): d = (-k v, k/2 v - z zk).
  final lv = -d.dx / g.k;
  if (inside(lv, (g.k / 2 * lv - d.dy) / g.zk)) return RoomPart.wallLeft;
  final ru = d.dx / g.k;
  if (inside(ru, (g.k / 2 * ru - d.dy) / g.zk)) return RoomPart.wallRight;
  return null;
}

void paintRoom(Canvas canvas, IsoRoom g, RoomLayout l) {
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
    final g = IsoRoom(s);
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
      if (lineArt) canvas = InkCanvas(canvas, line: 1);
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
    final g = IsoRoom(const Size(400, 533));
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
    final g = IsoRoom(Size(s.width, s.width * 4 / 3));
    paintRoom(canvas, g, layout);
    for (final i in roomDrawOrder(layout)) {
      paintPiece(canvas, g, layout.pieces[i], ink: layout.lineArt);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(RoomBackdropPainter old) => old.layout != layout;
}
