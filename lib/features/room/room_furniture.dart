// © 2026 G-SS CO.,LTD
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';

/// A004-CR-056: the furniture of My room, drawn in code (no stock art).
/// Isometric (Owner pick 2026-12-31): floor pieces are built from lit boxes,
/// cylinders and balls; wall pieces are flat art laid on the wall plane.
enum RoomZone { wall, floor }

enum RoomShelf { home, classroom, work, decor }

typedef PiecePainter = void Function(Canvas c, Rect r);
typedef IsoPainter = void Function(IsoPen p);

class Furniture {
  const Furniture.wall(
    this.id,
    this.shelf, {
    required this.width,
    required this.aspect,
    required PiecePainter this.paint,
  }) : zone = RoomZone.wall,
       depth = 0,
       iso = null,
       flat = false;

  const Furniture.floor(
    this.id,
    this.shelf, {
    required this.width,
    required this.depth,
    required IsoPainter this.iso,
    this.flat = false,
  }) : zone = RoomZone.floor,
       aspect = 0,
       paint = null;

  final String id;
  final RoomShelf shelf;
  final RoomZone zone;

  /// Wall: width as a share of one wall's length. Floor: size along the
  /// floor's u axis (the right wall), as a share of the floor's side.
  final double width;

  /// Floor: size along the v axis (the left wall).
  final double depth;

  /// Wall: height / width.
  final double aspect;

  /// Lies flat on the floor (a rug): drawn under everything else.
  final bool flat;

  final PiecePainter? paint;
  final IsoPainter? iso;
}

/// Draws isometric shapes in a piece's own floor units: u along the right
/// wall, v along the left wall, z up. [map] turns a local point into room
/// units; the pen also keeps the screen bounds of what it drew (hit tests,
/// tray previews), and draws nothing when [canvas] is null.
class IsoPen {
  IsoPen(
    this.canvas,
    this.map,
    this.project,
    this.unit, {
    this.unitAt,
    this.eye = double.infinity,
  });

  /// Perspective room (CR-058): screen pixels per local unit at a room
  /// point; null in the isometric room, where [unit] holds everywhere.
  final double Function(double u, double v, double z)? unitAt;

  /// Height of the eye in room units: tops above it are not seen.
  final double eye;

  /// Pixels per local unit at local point (u, v, z).
  double unitOf(double u, double v, double z) {
    final f = unitAt;
    if (f == null) return unit;
    final (a, b, c) = map(u, v, z);
    return f(a, b, c);
  }

  final Canvas? canvas;

  /// Local (u, v, z) → room (u, v, z), with size and flip applied.
  final (double, double, double) Function(double u, double v, double z) map;

  /// Room (u, v, z) → screen.
  final Offset Function(double u, double v, double z) project;

  /// Screen pixels per local unit along u (for radii).
  final double unit;

  Rect? bounds;

  Offset at(double u, double v, double z) {
    final (a, b, c) = map(u, v, z);
    return project(a, b, c);
  }

  void _grow(Iterable<Offset> pts) {
    for (final o in pts) {
      final r = Rect.fromCenter(center: o, width: 0, height: 0);
      bounds = bounds?.expandToInclude(r) ?? r;
    }
  }

  void _poly(List<Offset> pts, Color col) {
    _grow(pts);
    final c = canvas;
    if (c == null) return;
    final path = Path()..addPolygon(pts, true);
    c.drawPath(path, Paint()..color = col);
    c.drawPath(
      path,
      Paint()
        ..color = const Color(0x14000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .6,
    );
  }

  static Color _lit(Color c, double t) => t >= 0
      ? Color.lerp(c, const Color(0xFFFFFFFF), t)!
      : Color.lerp(c, const Color(0xFF000000), -t)!;

  /// A box: the top, the front-left face (v = v + b) and the front-right
  /// face (u = u + a) show. Light from the top left.
  void box(
    double u,
    double v,
    double z,
    double a,
    double b,
    double h,
    Color col,
  ) {
    // Corners in local units, then mapped: a flip swaps u and v, so pick the
    // faces after mapping.
    final pts = [
      for (final (du, dv) in [(0.0, 0.0), (a, 0.0), (a, b), (0.0, b)])
        map(u + du, v + dv, z),
    ];
    var u0 = double.infinity,
        v0 = double.infinity,
        u1 = -double.infinity,
        v1 = -double.infinity;
    for (final (pu, pv, _) in pts) {
      u0 = math.min(u0, pu);
      u1 = math.max(u1, pu);
      v0 = math.min(v0, pv);
      v1 = math.max(v1, pv);
    }
    final z0 = map(u, v, z).$3, z1 = map(u, v, z + h).$3;
    Offset p(double a, double b, double c) => project(a, b, c);
    if (z1 > z0) {
      _poly([p(u0, v1, z0), p(u1, v1, z0), p(u1, v1, z1), p(u0, v1, z1)], col);
      _poly([
        p(u1, v0, z0),
        p(u1, v1, z0),
        p(u1, v1, z1),
        p(u1, v0, z1),
      ], _lit(col, -.16));
    }
    if (z1 >= eye) return;
    _poly([
      p(u0, v0, z1),
      p(u1, v0, z1),
      p(u1, v1, z1),
      p(u0, v1, z1),
    ], _lit(col, .1));
  }

  /// A flat shape on the plane v = [v] (front-left face), from u0 to u1.
  void faceV(double u0, double u1, double v, double z0, double z1, Color col) =>
      _face([at(u0, v, z0), at(u1, v, z0), at(u1, v, z1), at(u0, v, z1)], col);

  /// A flat shape on the plane u = [u] (front-right face), from v0 to v1.
  void faceU(double u, double v0, double v1, double z0, double z1, Color col) =>
      _face([at(u, v0, z0), at(u, v1, z0), at(u, v1, z1), at(u, v0, z1)], col);

  void _face(List<Offset> pts, Color col) {
    _grow(pts);
    canvas?.drawPath(Path()..addPolygon(pts, true), Paint()..color = col);
  }

  /// A flat shape lying on the floor or a top (rugs).
  void tile(double u, double v, double z, double a, double b, Color col) =>
      _face([
        at(u, v, z),
        at(u + a, v, z),
        at(u + a, v + b, z),
        at(u, v + b, z),
      ], col);

  /// An upright cylinder (or a cone when [r2] differs from [r]).
  void cyl(
    double u,
    double v,
    double z,
    double r,
    double h,
    Color col, {
    double? r2,
  }) {
    final b = at(u, v, z), t = at(u, v, z + h);
    final ub = unitOf(u, v, z), ut = unitOf(u, v, z + h);
    final rx = r * ub * math.sqrt2, rx2 = (r2 ?? r) * ut * math.sqrt2;
    final bottom = Rect.fromCenter(center: b, width: rx * 2, height: rx);
    final top = Rect.fromCenter(center: t, width: rx2 * 2, height: rx2);
    _grow([bottom.topLeft, bottom.bottomRight, top.topLeft, top.bottomRight]);
    final c = canvas;
    if (c == null) return;
    final body = Path()
      ..moveTo(b.dx - rx, b.dy)
      ..lineTo(t.dx - rx2, t.dy)
      ..lineTo(t.dx + rx2, t.dy)
      ..lineTo(b.dx + rx, b.dy)
      ..close();
    final side = Rect.fromLTRB(b.dx - rx, t.dy, b.dx + rx, b.dy);
    c.drawOval(bottom, Paint()..color = _lit(col, -.16));
    c.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(colors: [col, _lit(col, -.2)])
            .createShader(side.isEmpty ? bottom : side),
    );
    c.drawOval(top, Paint()..color = _lit(col, .12));
  }

  /// A ball resting at z.
  void ball(double u, double v, double z, double r, Color col) {
    final rad = r * unitOf(u, v, z) * 1.05;
    final ctr = at(u, v, z) - Offset(0, rad);
    final rect = Rect.fromCircle(center: ctr, radius: rad);
    _grow([rect.topLeft, rect.bottomRight]);
    canvas?.drawCircle(
      ctr,
      rad,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.4, -.5),
          colors: [_lit(col, .22), col, _lit(col, -.22)],
          stops: const [0, .55, 1],
        ).createShader(rect),
    );
  }
}

Furniture? furnitureById(String id) => _byId[id];

List<Furniture> furnitureOn(RoomShelf s) => [
  for (final f in furniture)
    if (f.shelf == s) f,
];

String furnitureName(AppLocalizations l, String id) => switch (id) {
  'bed' => l.roomPieceBed,
  'sofa' => l.roomPieceSofa,
  'armchair' => l.roomPieceArmchair,
  'coffeeTable' => l.roomPieceCoffeeTable,
  'rug' => l.roomPieceRug,
  'floorLamp' => l.roomPieceFloorLamp,
  'bookshelf' => l.roomPieceBookshelf,
  'tv' => l.roomPieceTv,
  'wardrobe' => l.roomPieceWardrobe,
  'diningTable' => l.roomPieceDiningTable,
  'blackboard' => l.roomPieceBlackboard,
  'schoolDesk' => l.roomPieceSchoolDesk,
  'teacherDesk' => l.roomPieceTeacherDesk,
  'globe' => l.roomPieceGlobe,
  'worldMap' => l.roomPieceWorldMap,
  'lockers' => l.roomPieceLockers,
  'workDesk' => l.roomPieceWorkDesk,
  'officeChair' => l.roomPieceOfficeChair,
  'filingCabinet' => l.roomPieceFilingCabinet,
  'whiteboard' => l.roomPieceWhiteboard,
  'corkBoard' => l.roomPieceCorkBoard,
  'printer' => l.roomPiecePrinter,
  'window' => l.roomPieceWindow,
  'picture' => l.roomPiecePicture,
  'clock' => l.roomPieceClock,
  'plant' => l.roomPiecePlant,
  'bigPlant' => l.roomPieceBigPlant,
  'pendantLamp' => l.roomPiecePendantLamp,
  'wallShelf' => l.roomPieceWallShelf,
  _ => id,
};

// ---- palette ---------------------------------------------------------------
const _oak = Color(0xFFC08A55);
const _oakDark = Color(0xFF8E5F35);
const _walnut = Color(0xFF6E4A2F);
const _linen = Color(0xFFE9DFCF);
const _sage = Color(0xFF8FAF8A);
const _leaf = Color(0xFF5E8F5A);
const _leafDark = Color(0xFF3F6B42);
const _clay = Color(0xFFC9785B);
const _navy = Color(0xFF34486B);
const _steel = Color(0xFF9AA3B2);
const _steelDark = Color(0xFF6B7484);
const _cream = Color(0xFFF7F0E2);
const _ink = Color(0xFF2B2A33);
const _mustard = Color(0xFFE2B24E);

Paint _p(Color c) => Paint()..color = c;

/// A block with a soft top light and a darker bottom lip.
void _block(Canvas c, Rect r, Color col, {double radius = 4}) {
  final rr = RRect.fromRectAndRadius(r, Radius.circular(radius));
  c.drawRRect(rr, _p(col));
  c.save();
  c.clipRRect(rr);
  c.drawRect(
    Rect.fromLTWH(r.left, r.top, r.width, math.min(3, r.height * .2)),
    _p(const Color(0x33FFFFFF)),
  );
  c.drawRect(
    Rect.fromLTWH(
      r.left,
      r.bottom - math.min(4, r.height * .2),
      r.width,
      math.min(4, r.height * .2),
    ),
    _p(const Color(0x26000000)),
  );
  c.restore();
}

Rect _f(Rect r, double l, double t, double w, double h) => Rect.fromLTWH(
  r.left + r.width * l,
  r.top + r.height * t,
  r.width * w,
  r.height * h,
);

void _leafBlob(Canvas c, Offset o, double rad, Color col, double turn) {
  c.save();
  c.translate(o.dx, o.dy);
  c.rotate(turn);
  c.drawOval(
    Rect.fromCenter(center: Offset.zero, width: rad * .9, height: rad * 2),
    _p(col),
  );
  c.drawLine(
    Offset(0, -rad * .9),
    Offset(0, rad * .9),
    Paint()
      ..color = const Color(0x33000000)
      ..strokeWidth = math.max(.6, rad * .08),
  );
  c.restore();
}

// ---- wall pieces (flat art, laid on the wall plane) ----------------------
void _blackboard(Canvas c, Rect r) {
  _block(c, r, _oak, radius: 3);
  c.drawRect(r.deflate(r.height * .07), _p(const Color(0xFF2F4A3C)));
  final chalk = Paint()
    ..color = const Color(0xCCF5F2E8)
    ..strokeWidth = math.max(1, r.height * .025)
    ..strokeCap = StrokeCap.round;
  c.drawLine(_f(r, .14, .3, 0, 0).topLeft, _f(r, .4, .3, 0, 0).topLeft, chalk);
  c.drawLine(
    _f(r, .14, .46, 0, 0).topLeft,
    _f(r, .55, .46, 0, 0).topLeft,
    chalk,
  );
  c.drawCircle(
    _f(r, .74, .42, 0, 0).topLeft,
    r.height * .14,
    Paint()
      ..color = chalk.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = chalk.strokeWidth,
  );
  c.drawRect(_f(r, .2, .9, .6, .06), _p(_oakDark));
}

void _worldMap(Canvas c, Rect r) {
  _block(c, r, _cream, radius: 2);
  c.drawRect(r.deflate(r.height * .08), _p(const Color(0xFFBFDCEB)));
  final land = _p(const Color(0xFFA9C98F));
  for (final (x, y, w, h) in [
    (.14, .2, .22, .3),
    (.26, .52, .12, .3),
    (.46, .18, .2, .24),
    (.5, .46, .14, .3),
    (.7, .22, .2, .3),
  ]) {
    c.drawOval(_f(r, x, y, w, h), land);
  }
}

void _whiteboard(Canvas c, Rect r) {
  _block(c, r, _steel, radius: 3);
  c.drawRect(r.deflate(r.height * .06), _p(Colors.white));
  final pen = Paint()
    ..color = const Color(0xFF3D6FB6)
    ..strokeWidth = math.max(1, r.height * .025)
    ..strokeCap = StrokeCap.round;
  c.drawLine(_f(r, .12, .3, 0, 0).topLeft, _f(r, .45, .3, 0, 0).topLeft, pen);
  c.drawLine(
    _f(r, .12, .48, 0, 0).topLeft,
    _f(r, .36, .48, 0, 0).topLeft,
    pen..color = const Color(0xFFD0533F),
  );
  // A small bar chart.
  for (final (x, h) in [(.6, .26), (.7, .4), (.8, .18)]) {
    c.drawRect(_f(r, x, .78 - h, .06, h), _p(const Color(0xFF59A36A)));
  }
}

void _corkBoard(Canvas c, Rect r) {
  _block(c, r, _oak, radius: 3);
  c.drawRect(r.deflate(r.height * .07), _p(const Color(0xFFCFA06B)));
  for (final (x, y, col) in [
    (.14, .2, _mustard),
    (.46, .3, const Color(0xFFF2B5C4)),
    (.7, .18, const Color(0xFFBFE3C0)),
  ]) {
    c.drawRect(_f(r, x, y, .2, .42), _p(col));
    c.drawCircle(
      _f(r, x + .1, y + .04, 0, 0).topLeft,
      r.height * .04,
      _p(const Color(0xFFD0533F)),
    );
  }
}

void _window(Canvas c, Rect r) {
  _block(c, r, Colors.white, radius: 3);
  final glass = r.deflate(r.width * .07);
  c.drawRect(
    glass,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFA9D2EE), Color(0xFFE5F1F8)],
      ).createShader(glass),
  );
  // Far hills and a soft sun, seen through the glass only.
  c.save();
  c.clipRect(glass);
  c.drawCircle(
    _f(glass, .72, .3, 0, 0).topLeft,
    glass.width * .1,
    _p(const Color(0xCCFFF4D6)),
  );
  c.drawOval(_f(glass, -.2, .7, .8, .6), _p(const Color(0xFF9CC79A)));
  c.drawOval(_f(glass, .35, .76, .9, .5), _p(const Color(0xFF86B585)));
  c.restore();
  c.drawRect(_f(r, .48, .05, .04, .9), _p(Colors.white));
  c.drawRect(_f(r, .05, .48, .9, .04), _p(Colors.white));
  _block(c, _f(r, -.06, .94, 1.12, .07), _linen, radius: 2); // sill
}

void _picture(Canvas c, Rect r) {
  _block(c, r, _walnut, radius: 2);
  final art = r.deflate(r.width * .1);
  c.drawRect(art, _p(_cream));
  c.drawCircle(_f(art, .7, .3, 0, 0).topLeft, art.width * .12, _p(_clay));
  final hill = Path()
    ..moveTo(art.left, art.bottom)
    ..lineTo(art.left + art.width * .38, art.top + art.height * .45)
    ..lineTo(art.left + art.width * .62, art.top + art.height * .7)
    ..lineTo(art.left + art.width * .8, art.top + art.height * .55)
    ..lineTo(art.right, art.bottom)
    ..close();
  c.drawPath(hill, _p(_sage));
}

void _clock(Canvas c, Rect r) {
  final ctr = r.center;
  final rad = r.width / 2;
  c.drawCircle(ctr, rad, _p(_walnut));
  c.drawCircle(ctr, rad * .84, _p(_cream));
  final hand = Paint()
    ..color = _ink
    ..strokeWidth = math.max(1, rad * .1)
    ..strokeCap = StrokeCap.round;
  c.drawLine(ctr, ctr + Offset(0, -rad * .55), hand);
  c.drawLine(ctr, ctr + Offset(rad * .4, rad * .1), hand);
  for (var i = 0; i < 12; i++) {
    final a = i * math.pi / 6;
    c.drawCircle(
      ctr + Offset(math.cos(a), math.sin(a)) * rad * .7,
      rad * .04,
      _p(_ink),
    );
  }
}

void _plantFlat(Canvas c, Rect r) {
  final pot = Path()
    ..moveTo(r.left + r.width * .22, r.top + r.height * .62)
    ..lineTo(r.left + r.width * .78, r.top + r.height * .62)
    ..lineTo(r.left + r.width * .68, r.bottom)
    ..lineTo(r.left + r.width * .32, r.bottom)
    ..close();
  final rad = r.width * .2;
  for (final (x, y, t, col) in [
    (.3, .36, -.6, _leaf),
    (.7, .36, .6, _leaf),
    (.5, .26, 0.0, _leafDark),
    (.38, .5, -1.1, _leafDark),
    (.62, .5, 1.1, _leaf),
  ]) {
    _leafBlob(c, _f(r, x, y, 0, 0).topLeft, rad, col, t);
  }
  c.drawPath(pot, _p(_clay));
  c.drawRect(_f(r, .2, .6, .6, .06), _p(const Color(0xFFB0644A)));
}

void _pendantLamp(Canvas c, Rect r) {
  c.drawRect(_f(r, .48, 0, .04, .5), _p(_ink));
  final shade = Path()
    ..moveTo(r.left + r.width * .1, r.bottom)
    ..quadraticBezierTo(
      r.left + r.width * .5,
      r.top + r.height * .3,
      r.right - r.width * .1,
      r.bottom,
    )
    ..close();
  c.drawPath(shade, _p(_mustard));
  c.drawOval(_f(r, .36, .9, .28, .12), _p(const Color(0xFFFFF4D6)));
}

void _wallShelf(Canvas c, Rect r) {
  _block(c, _f(r, 0, .78, 1, .14), _oak, radius: 2);
  c.drawRect(_f(r, .12, .92, .05, .08), _p(_oakDark));
  c.drawRect(_f(r, .83, .92, .05, .08), _p(_oakDark));
  c.drawRect(_f(r, .08, .32, .1, .46), _p(_navy));
  c.drawRect(_f(r, .19, .4, .08, .38), _p(_clay));
  c.drawRect(_f(r, .28, .28, .1, .5), _p(_mustard));
  _plantFlat(c, _f(r, .56, 0, .34, .78));
}

// ---- floor pieces (isometric, local floor units) ---------------------------
void _legs4(
  IsoPen p,
  double a,
  double b,
  double h,
  Color col, {
  double t = .012,
  double i = .01,
}) {
  for (final (u, v) in [
    (i, i),
    (a - i - t, i),
    (i, b - i - t),
    (a - i - t, b - i - t),
  ]) {
    p.box(u, v, 0, t, t, h, col);
  }
}

void _bed(IsoPen p) {
  p.box(0, 0, 0, .5, .38, .07, _oak);
  p.box(0, 0, 0, .035, .38, .22, _walnut); // headboard against the wall
  p.box(.035, .015, .07, .455, .35, .05, _cream);
  p.box(.05, .04, .12, .08, .14, .03, Colors.white);
  p.box(.05, .2, .12, .08, .14, .03, Colors.white);
  p.box(.2, .01, .12, .29, .36, .018, _sage);
}

void _sofa(IsoPen p) {
  p.box(0, 0, 0, .5, .22, .09, _clay);
  p.box(0, 0, .09, .5, .06, .1, _clay); // back
  p.box(.06, .06, .09, .19, .15, .03, const Color(0xFFD98C6E));
  p.box(.25, .06, .09, .19, .15, .03, const Color(0xFFD98C6E));
  p.box(0, 0, 0, .06, .22, .15, _clay);
  p.box(.44, 0, 0, .06, .22, .15, _clay);
  p.box(.1, .05, .12, .07, .03, .07, _mustard); // cushion
}

void _armchair(IsoPen p) {
  p.box(0, 0, 0, .22, .22, .09, _sage);
  p.box(0, 0, .09, .22, .055, .1, _sage);
  p.box(.045, .055, .09, .13, .16, .03, const Color(0xFFA7C2A2));
  p.box(0, 0, 0, .045, .22, .14, _sage);
  p.box(.175, 0, 0, .045, .22, .14, _sage);
}

void _coffeeTable(IsoPen p) {
  _legs4(p, .26, .16, .07, _oakDark);
  p.box(0, 0, .07, .26, .16, .018, _oak);
  p.cyl(.07, .06, .088, .014, .03, _cream);
  p.ball(.18, .09, .088, .02, _mustard);
}

void _rug(IsoPen p) {
  p.tile(0, 0, 0, .6, .4, const Color(0xFFB65E52));
  p.tile(.04, .04, 0, .52, .32, const Color(0xFFE8C9A0));
  p.tile(.09, .09, 0, .42, .22, const Color(0xFFB65E52));
  p.tile(.13, .13, 0, .34, .14, const Color(0xFFF2DCC0));
}

void _floorLamp(IsoPen p) {
  p.cyl(.04, .04, 0, .035, .012, _ink);
  p.cyl(.04, .04, .012, .006, .36, _ink);
  p.cyl(.04, .04, .34, .055, .09, const Color(0xFFF3D9A4), r2: .035);
}

void _bookshelf(IsoPen p) {
  p.box(0, 0, 0, .3, .1, .45, _walnut);
  final colours = [_clay, _navy, _mustard, _sage, _cream, _leaf];
  for (var row = 0; row < 3; row++) {
    final z = .02 + row * .145;
    p.faceV(.015, .285, .1, z, z + .125, const Color(0xFF4E3421));
    var u = .02;
    var i = row;
    while (u < .26) {
      final w = .022 + (i % 3) * .008;
      final h = .08 + (i % 2) * .03;
      p.faceV(u, u + w, .1, z, z + h, colours[i % colours.length]);
      u += w + .005;
      i++;
    }
  }
}

void _tv(IsoPen p) {
  p.box(0, 0, 0, .34, .11, .12, _oak);
  p.faceV(.02, .16, .11, .02, .1, _oakDark);
  p.faceV(.18, .32, .11, .02, .1, _oakDark);
  p.box(.15, .03, .12, .04, .03, .02, _ink);
  p.box(.02, .035, .14, .3, .02, .17, _ink);
  p.faceV(.035, .305, .055, .15, .3, const Color(0xFF3E4A66));
}

void _wardrobe(IsoPen p) {
  p.box(0, 0, 0, .26, .14, .5, _oak);
  p.faceV(.128, .132, .14, .02, .48, _oakDark);
  p.faceV(.1, .115, .14, .24, .27, _ink);
  p.faceV(.145, .16, .14, .24, .27, _ink);
  p.faceV(.005, .255, .14, 0, .02, _oakDark);
}

void _diningTable(IsoPen p) {
  _legs4(p, .36, .22, .16, _oakDark, t: .016);
  p.box(0, 0, .16, .36, .22, .02, _oak);
  p.cyl(.18, .11, .18, .022, .06, _cream);
  p.ball(.18, .11, .24, .025, _clay);
}

void _schoolDesk(IsoPen p) {
  _legs4(p, .2, .12, .14, _steelDark);
  p.box(.01, .01, .09, .18, .1, .02, _steel);
  p.box(0, 0, .14, .2, .12, .014, _oak);
  p.box(.03, .03, .154, .07, .05, .012, _navy);
  p.box(.12, .06, .154, .05, .008, .006, _mustard);
}

void _teacherDesk(IsoPen p) {
  p.box(0, 0, 0, .11, .16, .17, _oak);
  p.box(.23, 0, 0, .11, .16, .17, _oak);
  for (final z in [.03, .08, .13]) {
    p.faceV(.02, .09, .16, z, z + .008, _oakDark);
  }
  p.box(0, 0, .17, .34, .16, .018, _walnut);
  p.box(.12, .04, .188, .09, .06, .012, _cream);
  p.ball(.27, .08, .188, .02, const Color(0xFFD9534F));
}

void _globe(IsoPen p) {
  p.cyl(.05, .05, 0, .04, .015, _walnut);
  p.cyl(.05, .05, .015, .006, .08, _oakDark);
  p.ball(.05, .05, .09, .05, const Color(0xFF7DB3D8));
  final c = p.canvas;
  if (c != null) {
    final un = p.unitOf(.05, .05, .09);
    final ctr = p.at(.05, .05, .09) - Offset(0, .05 * un * 1.05);
    final r = .05 * un;
    c.drawOval(
      Rect.fromCenter(
        center: ctr + Offset(-r * .3, -r * .25),
        width: r * .8,
        height: r * .55,
      ),
      Paint()..color = const Color(0xCC8DBF7A),
    );
    c.drawOval(
      Rect.fromCenter(
        center: ctr + Offset(r * .35, r * .3),
        width: r * .6,
        height: r * .45,
      ),
      Paint()..color = const Color(0xCC8DBF7A),
    );
  }
}

void _lockers(IsoPen p) {
  for (var i = 0; i < 3; i++) {
    final u = i * .1;
    p.box(
      u,
      0,
      0,
      .1,
      .1,
      .46,
      i.isEven ? const Color(0xFF5D86B5) : const Color(0xFF6A93C2),
    );
    for (final z in [.4, .38, .36]) {
      p.faceV(u + .025, u + .075, .1, z, z + .006, const Color(0x40000000));
    }
    p.faceV(u + .07, u + .08, .1, .2, .24, _ink);
  }
}

void _workDesk(IsoPen p) {
  p.box(.01, .01, 0, .012, .012, .18, _steelDark);
  p.box(.01, .158, 0, .012, .012, .18, _steelDark);
  p.box(.27, 0, 0, .12, .18, .18, _linen);
  for (final z in [.03, .09, .14]) {
    p.faceV(.29, .37, .18, z, z + .008, _steel);
  }
  p.box(0, 0, .18, .4, .18, .018, _linen);
  p.cyl(.2, .05, .198, .025, .006, _steelDark);
  p.box(.195, .045, .204, .01, .01, .05, _steelDark);
  p.box(.11, .045, .24, .18, .015, .11, _ink);
  p.faceV(.12, .28, .06, .25, .34, const Color(0xFF6E8FB8));
  p.box(.14, .1, .198, .12, .04, .006, _steelDark); // keyboard
  p.cyl(.05, .12, .198, .015, .035, _clay); // mug
}

void _officeChair(IsoPen p) {
  p.cyl(.07, .07, 0, .065, .012, _ink);
  p.cyl(.07, .07, .012, .009, .09, _steelDark);
  p.box(.02, .02, .1, .1, .1, .03, const Color(0xFF3C3B46));
  p.box(.02, .1, .13, .1, .025, .13, _ink); // back, away from the desk
}

void _filingCabinet(IsoPen p) {
  p.box(0, 0, 0, .14, .14, .3, _steel);
  for (var i = 0; i < 3; i++) {
    final z = .015 + i * .095;
    p.faceV(.01, .13, .14, z, z + .085, const Color(0xFFB3BAC6));
    p.faceV(.05, .09, .14, z + .055, z + .065, _steelDark);
  }
}

void _printer(IsoPen p) {
  _legs4(p, .2, .14, .14, _steelDark);
  p.box(0, 0, .14, .2, .14, .015, _linen);
  p.box(.03, .02, .155, .14, .1, .06, const Color(0xFFDADDE3));
  p.box(.05, .03, .215, .1, .07, .004, Colors.white);
  p.faceV(.05, .15, .12, .17, .18, _steelDark);
}

void _plant(IsoPen p) {
  p.cyl(.05, .05, 0, .03, .06, _clay, r2: .04);
  for (final (u, v, z, r) in [
    (.03, .05, .07, .03),
    (.07, .05, .07, .03),
    (.05, .03, .1, .028),
    (.05, .07, .1, .028),
    (.05, .05, .13, .03),
  ]) {
    p.ball(u, v, z, r, z > .09 ? _leaf : _leafDark);
  }
}

void _bigPlant(IsoPen p) {
  p.cyl(.06, .06, 0, .045, .08, _cream);
  p.cyl(.06, .06, .08, .006, .24, _leafDark);
  for (var i = 0; i < 7; i++) {
    final z = .1 + i * .035;
    final side = i.isEven ? -.025 : .025;
    p.ball(.06 + side, .06 - side, z, .032, i % 3 == 0 ? _leafDark : _leaf);
  }
  p.ball(.06, .06, .33, .03, _leaf);
}

final furniture = <Furniture>[
  const Furniture.floor(
    'bed',
    RoomShelf.home,
    width: .5,
    depth: .38,
    iso: _bed,
  ),
  const Furniture.floor(
    'sofa',
    RoomShelf.home,
    width: .5,
    depth: .22,
    iso: _sofa,
  ),
  const Furniture.floor(
    'armchair',
    RoomShelf.home,
    width: .22,
    depth: .22,
    iso: _armchair,
  ),
  const Furniture.floor(
    'coffeeTable',
    RoomShelf.home,
    width: .26,
    depth: .16,
    iso: _coffeeTable,
  ),
  const Furniture.floor(
    'rug',
    RoomShelf.home,
    width: .6,
    depth: .4,
    iso: _rug,
    flat: true,
  ),
  const Furniture.floor(
    'floorLamp',
    RoomShelf.home,
    width: .08,
    depth: .08,
    iso: _floorLamp,
  ),
  const Furniture.floor(
    'bookshelf',
    RoomShelf.home,
    width: .3,
    depth: .1,
    iso: _bookshelf,
  ),
  const Furniture.floor('tv', RoomShelf.home, width: .34, depth: .11, iso: _tv),
  const Furniture.floor(
    'wardrobe',
    RoomShelf.home,
    width: .26,
    depth: .14,
    iso: _wardrobe,
  ),
  const Furniture.floor(
    'diningTable',
    RoomShelf.home,
    width: .36,
    depth: .22,
    iso: _diningTable,
  ),
  const Furniture.wall(
    'blackboard',
    RoomShelf.classroom,
    width: .5,
    aspect: .5,
    paint: _blackboard,
  ),
  const Furniture.floor(
    'schoolDesk',
    RoomShelf.classroom,
    width: .2,
    depth: .12,
    iso: _schoolDesk,
  ),
  const Furniture.floor(
    'teacherDesk',
    RoomShelf.classroom,
    width: .34,
    depth: .16,
    iso: _teacherDesk,
  ),
  const Furniture.floor(
    'globe',
    RoomShelf.classroom,
    width: .1,
    depth: .1,
    iso: _globe,
  ),
  const Furniture.wall(
    'worldMap',
    RoomShelf.classroom,
    width: .26,
    aspect: .62,
    paint: _worldMap,
  ),
  const Furniture.floor(
    'lockers',
    RoomShelf.classroom,
    width: .3,
    depth: .1,
    iso: _lockers,
  ),
  const Furniture.floor(
    'workDesk',
    RoomShelf.work,
    width: .4,
    depth: .18,
    iso: _workDesk,
  ),
  const Furniture.floor(
    'officeChair',
    RoomShelf.work,
    width: .14,
    depth: .14,
    iso: _officeChair,
  ),
  const Furniture.floor(
    'filingCabinet',
    RoomShelf.work,
    width: .14,
    depth: .14,
    iso: _filingCabinet,
  ),
  const Furniture.wall(
    'whiteboard',
    RoomShelf.work,
    width: .44,
    aspect: .55,
    paint: _whiteboard,
  ),
  const Furniture.wall(
    'corkBoard',
    RoomShelf.work,
    width: .3,
    aspect: .62,
    paint: _corkBoard,
  ),
  const Furniture.floor(
    'printer',
    RoomShelf.work,
    width: .2,
    depth: .14,
    iso: _printer,
  ),
  const Furniture.wall(
    'window',
    RoomShelf.decor,
    width: .3,
    aspect: 1.05,
    paint: _window,
  ),
  const Furniture.wall(
    'picture',
    RoomShelf.decor,
    width: .14,
    aspect: 1.2,
    paint: _picture,
  ),
  const Furniture.wall(
    'clock',
    RoomShelf.decor,
    width: .1,
    aspect: 1,
    paint: _clock,
  ),
  const Furniture.floor(
    'plant',
    RoomShelf.decor,
    width: .1,
    depth: .1,
    iso: _plant,
  ),
  const Furniture.floor(
    'bigPlant',
    RoomShelf.decor,
    width: .12,
    depth: .12,
    iso: _bigPlant,
  ),
  const Furniture.wall(
    'pendantLamp',
    RoomShelf.decor,
    width: .14,
    aspect: 1,
    paint: _pendantLamp,
  ),
  const Furniture.wall(
    'wallShelf',
    RoomShelf.decor,
    width: .26,
    aspect: .5,
    paint: _wallShelf,
  ),
];

final _byId = {for (final f in furniture) f.id: f};
