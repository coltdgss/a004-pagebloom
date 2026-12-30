// © 2026 G-SS CO.,LTD
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';

/// A004-CR-056: the furniture of My room. Every piece is drawn in code (no
/// stock art), flat paper-cut shapes with a light edge on top and a darker
/// edge below, like the CR-051 depth language.
enum RoomZone { wall, floor }

enum RoomShelf { home, classroom, work, decor }

typedef PiecePainter = void Function(Canvas c, Rect r);

class Furniture {
  const Furniture(
    this.id,
    this.shelf,
    this.zone, {
    required this.width,
    required this.aspect,
    required this.paint,
  });

  final String id;
  final RoomShelf shelf;
  final RoomZone zone;

  /// Width as a share of the room's width at normal size.
  final double width;

  /// Height / width.
  final double aspect;
  final PiecePainter paint;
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

void _legs(Canvas c, Rect r, double top, Color col, {double inset = .08}) {
  final w = math.max(2.0, r.width * .05);
  for (final x in [r.left + r.width * inset, r.right - r.width * inset - w]) {
    c.drawRect(
      Rect.fromLTRB(x, r.top + r.height * top, x + w, r.bottom),
      _p(col),
    );
  }
}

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

// ---- pieces ----------------------------------------------------------------
void _bed(Canvas c, Rect r) {
  _block(c, _f(r, 0, 0, .14, 1), _walnut); // headboard
  _block(c, _f(r, .04, .42, .96, .38), _oak);
  _block(c, _f(r, .08, .3, .9, .26), _cream, radius: 8); // mattress
  _block(c, _f(r, .14, .2, .26, .16), Colors.white, radius: 8); // pillow
  _block(c, _f(r, .38, .28, .6, .3), _sage, radius: 8); // blanket
  _legs(c, r, .78, _walnut, inset: .06);
}

void _sofa(Canvas c, Rect r) {
  _block(c, _f(r, .06, .05, .88, .5), _clay, radius: 10); // back
  _block(c, _f(r, 0, .3, .16, .52), _clay.withValues(alpha: 1), radius: 8);
  _block(c, _f(r, .84, .3, .16, .52), _clay, radius: 8);
  _block(c, _f(r, .14, .44, .35, .3), const Color(0xFFD98C6E), radius: 6);
  _block(c, _f(r, .51, .44, .35, .3), const Color(0xFFD98C6E), radius: 6);
  _block(c, _f(r, .2, .2, .2, .22), _mustard, radius: 6); // cushion
  _legs(c, r, .82, _walnut, inset: .08);
}

void _armchair(Canvas c, Rect r) {
  _block(c, _f(r, .12, 0, .76, .58), _sage, radius: 12);
  _block(c, _f(r, 0, .32, .22, .5), _sage, radius: 8);
  _block(c, _f(r, .78, .32, .22, .5), _sage, radius: 8);
  _block(c, _f(r, .2, .46, .6, .3), const Color(0xFFA7C2A2), radius: 6);
  _legs(c, r, .8, _walnut, inset: .12);
}

void _coffeeTable(Canvas c, Rect r) {
  _block(c, _f(r, 0, 0, 1, .28), _oak, radius: 6);
  _legs(c, r, .2, _oakDark, inset: .1);
  _block(c, _f(r, .18, -.34, .14, .36), _cream, radius: 2); // mug
  c.drawCircle(
    _f(r, .62, -.2, .1, .1).center,
    r.height * .14,
    _p(_mustard),
  ); // fruit
}

void _rug(Canvas c, Rect r) {
  final o = Rect.fromLTRB(r.left, r.top, r.right, r.bottom);
  c.drawOval(o, _p(const Color(0xFFB65E52)));
  c.drawOval(o.deflate(r.height * .14), _p(const Color(0xFFE8C9A0)));
  c.drawOval(o.deflate(r.height * .3), _p(const Color(0xFFB65E52)));
}

void _floorLamp(Canvas c, Rect r) {
  c.drawRect(_f(r, .47, .22, .06, .74), _p(_ink));
  _block(c, _f(r, .25, .94, .5, .06), _ink, radius: 3);
  final shade = Path()
    ..moveTo(r.left + r.width * .2, r.top + r.height * .24)
    ..lineTo(r.left + r.width * .8, r.top + r.height * .24)
    ..lineTo(r.left + r.width * .66, r.top)
    ..lineTo(r.left + r.width * .34, r.top)
    ..close();
  c.drawPath(shade, _p(const Color(0xFFF3D9A4)));
  c.drawRect(_f(r, .2, .22, .6, .03), _p(const Color(0x33000000)));
}

void _bookshelf(Canvas c, Rect r) {
  _block(c, r, _walnut);
  final colours = [_clay, _navy, _mustard, _sage, _cream, _leaf];
  for (var row = 0; row < 3; row++) {
    final top = .08 + row * .3;
    c.drawRect(_f(r, .06, top, .88, .24), _p(const Color(0xFF4E3421)));
    var x = .09;
    var i = row;
    while (x < .86) {
      final w = .07 + (i % 3) * .025;
      final h = .16 + (i % 2) * .05;
      c.drawRect(
        _f(r, x, top + .24 - h, w, h),
        _p(colours[i % colours.length]),
      );
      x += w + .015;
      i++;
    }
  }
}

void _tv(Canvas c, Rect r) {
  _block(c, _f(r, 0, .6, 1, .3), _oak, radius: 4);
  _legs(c, r, .88, _oakDark, inset: .08);
  _block(c, _f(r, .1, 0, .8, .54), _ink, radius: 4);
  c.drawRect(_f(r, .14, .05, .72, .44), _p(const Color(0xFF3E4A66)));
  c.drawRect(_f(r, .14, .05, .3, .44), _p(const Color(0x14FFFFFF)));
}

void _wardrobe(Canvas c, Rect r) {
  _block(c, _f(r, 0, 0, 1, .96), _oak);
  c.drawRect(_f(r, .495, .04, .01, .88), _p(_oakDark));
  c.drawCircle(_f(r, .42, .5, .04, .03).center, r.width * .025, _p(_ink));
  c.drawCircle(_f(r, .54, .5, .04, .03).center, r.width * .025, _p(_ink));
  _legs(c, r, .94, _oakDark, inset: .06);
}

void _diningTable(Canvas c, Rect r) {
  _block(c, _f(r, 0, .35, 1, .14), _oak, radius: 4);
  _legs(c, r, .45, _oakDark, inset: .08);
  _block(c, _f(r, .38, .12, .24, .24), _cream, radius: 6); // vase
  c.drawCircle(_f(r, .5, .02, .01, .01).center, r.height * .1, _p(_clay));
}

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

void _schoolDesk(Canvas c, Rect r) {
  _block(c, _f(r, 0, .3, 1, .16), _oak, radius: 3);
  c.drawRect(_f(r, .08, .46, .84, .14), _p(_steel));
  _legs(c, r, .44, _steelDark, inset: .1);
  _block(c, _f(r, .2, .1, .3, .2), _navy, radius: 2); // book
  c.drawRect(_f(r, .6, .2, .22, .04), _p(_mustard)); // pencil
}

void _teacherDesk(Canvas c, Rect r) {
  _block(c, _f(r, 0, .26, 1, .12), _walnut, radius: 3);
  _block(c, _f(r, .04, .38, .34, .6), _oak);
  _block(c, _f(r, .62, .38, .34, .6), _oak);
  for (final t in [.48, .66, .84]) {
    c.drawRect(_f(r, .14, t, .14, .03), _p(_oakDark));
  }
  c.drawCircle(
    _f(r, .78, .12, 0, 0).topLeft,
    r.height * .1,
    _p(const Color(0xFFD9534F)),
  ); // apple
  _block(c, _f(r, .3, .1, .3, .16), _cream, radius: 2);
}

void _globe(Canvas c, Rect r) {
  final ctr = _f(r, .5, .36, 0, 0).topLeft;
  final rad = r.width * .36;
  c.drawCircle(ctr, rad, _p(const Color(0xFF7DB3D8)));
  final land = _p(const Color(0xFF8DBF7A));
  c.drawOval(
    Rect.fromCenter(
      center: ctr + Offset(-rad * .3, -rad * .2),
      width: rad * .8,
      height: rad * .6,
    ),
    land,
  );
  c.drawOval(
    Rect.fromCenter(
      center: ctr + Offset(rad * .35, rad * .3),
      width: rad * .6,
      height: rad * .5,
    ),
    land,
  );
  c.drawArc(
    Rect.fromCircle(center: ctr, radius: rad * 1.12),
    math.pi * .6,
    math.pi * 1.4,
    false,
    Paint()
      ..color = _oakDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.5, rad * .1),
  );
  c.drawRect(_f(r, .47, .76, .06, .14), _p(_oakDark));
  _block(c, _f(r, .22, .9, .56, .1), _walnut, radius: 3);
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

void _lockers(Canvas c, Rect r) {
  for (var i = 0; i < 3; i++) {
    final d = _f(r, i / 3 + .01, 0, 1 / 3 - .02, 1);
    _block(
      c,
      d,
      i.isEven ? const Color(0xFF5D86B5) : const Color(0xFF6A93C2),
      radius: 2,
    );
    for (final t in [.1, .14, .18]) {
      c.drawRect(
        Rect.fromLTWH(
          d.left + d.width * .25,
          d.top + d.height * t,
          d.width * .5,
          d.height * .015,
        ),
        _p(const Color(0x40000000)),
      );
    }
    c.drawRect(
      Rect.fromLTWH(
        d.left + d.width * .7,
        d.top + d.height * .45,
        d.width * .1,
        d.height * .08,
      ),
      _p(_ink),
    );
  }
}

void _workDesk(Canvas c, Rect r) {
  _block(c, _f(r, 0, .46, 1, .1), _linen, radius: 3);
  _legs(c, r, .54, _steelDark, inset: .06);
  _block(c, _f(r, .66, .54, .26, .3), _linen); // drawers
  _block(c, _f(r, .26, 0, .44, .32), _ink, radius: 3); // monitor
  c.drawRect(_f(r, .29, .03, .38, .25), _p(const Color(0xFF6E8FB8)));
  c.drawRect(_f(r, .46, .32, .04, .1), _p(_steelDark));
  _block(c, _f(r, .38, .41, .2, .05), _steelDark, radius: 2);
  _block(c, _f(r, .08, .28, .1, .18), _clay, radius: 3); // mug
  _block(c, _f(r, .78, .36, .14, .1), _cream, radius: 1); // notebook
}

void _officeChair(Canvas c, Rect r) {
  _block(c, _f(r, .18, 0, .64, .5), _ink, radius: 10);
  _block(c, _f(r, .1, .5, .8, .14), const Color(0xFF3C3B46), radius: 6);
  c.drawRect(_f(r, .46, .64, .08, .2), _p(_steelDark));
  c.drawRect(_f(r, .1, .84, .8, .05), _p(_steelDark));
  for (final x in [.1, .48, .86]) {
    c.drawCircle(_f(r, x, .93, 0, 0).topLeft, r.width * .05, _p(_ink));
  }
}

void _filingCabinet(Canvas c, Rect r) {
  _block(c, r, _steel, radius: 3);
  for (var i = 0; i < 3; i++) {
    final d = _f(r, .06, .05 + i * .32, .88, .28);
    _block(c, d, const Color(0xFFB3BAC6), radius: 2);
    c.drawRect(
      Rect.fromLTWH(
        d.left + d.width * .36,
        d.top + d.height * .3,
        d.width * .28,
        d.height * .12,
      ),
      _p(_steelDark),
    );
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

void _printer(Canvas c, Rect r) {
  _block(c, _f(r, 0, .52, 1, .14), _linen, radius: 2);
  _legs(c, r, .64, _steelDark, inset: .08);
  _block(c, _f(r, .14, .14, .72, .38), const Color(0xFFDADDE3), radius: 6);
  c.drawRect(_f(r, .26, 0, .48, .2), _p(Colors.white));
  c.drawRect(_f(r, .24, .3, .52, .05), _p(_steelDark));
  c.drawCircle(
    _f(r, .76, .22, 0, 0).topLeft,
    r.width * .025,
    _p(const Color(0xFF59A36A)),
  );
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

void _plant(Canvas c, Rect r) {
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

void _bigPlant(Canvas c, Rect r) {
  final rad = r.width * .2;
  final stem = Paint()
    ..color = _leafDark
    ..strokeWidth = math.max(1.5, r.width * .04);
  c.drawLine(_f(r, .5, .76, 0, 0).topLeft, _f(r, .5, .15, 0, 0).topLeft, stem);
  for (var i = 0; i < 7; i++) {
    final y = .12 + i * .09;
    final left = i.isEven;
    _leafBlob(
      c,
      _f(r, left ? .32 : .68, y, 0, 0).topLeft,
      rad,
      i % 3 == 0 ? _leafDark : _leaf,
      left ? -.9 : .9,
    );
  }
  _block(c, _f(r, .26, .76, .48, .24), _cream, radius: 4);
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
  _plant(c, _f(r, .56, 0, .34, .78));
}

final furniture = <Furniture>[
  const Furniture(
    'bed',
    RoomShelf.home,
    RoomZone.floor,
    width: .5,
    aspect: .5,
    paint: _bed,
  ),
  const Furniture(
    'sofa',
    RoomShelf.home,
    RoomZone.floor,
    width: .46,
    aspect: .5,
    paint: _sofa,
  ),
  const Furniture(
    'armchair',
    RoomShelf.home,
    RoomZone.floor,
    width: .22,
    aspect: .9,
    paint: _armchair,
  ),
  const Furniture(
    'coffeeTable',
    RoomShelf.home,
    RoomZone.floor,
    width: .26,
    aspect: .3,
    paint: _coffeeTable,
  ),
  const Furniture(
    'rug',
    RoomShelf.home,
    RoomZone.floor,
    width: .6,
    aspect: .2,
    paint: _rug,
  ),
  const Furniture(
    'floorLamp',
    RoomShelf.home,
    RoomZone.floor,
    width: .12,
    aspect: 3.2,
    paint: _floorLamp,
  ),
  const Furniture(
    'bookshelf',
    RoomShelf.home,
    RoomZone.floor,
    width: .26,
    aspect: 1.5,
    paint: _bookshelf,
  ),
  const Furniture(
    'tv',
    RoomShelf.home,
    RoomZone.floor,
    width: .34,
    aspect: .78,
    paint: _tv,
  ),
  const Furniture(
    'wardrobe',
    RoomShelf.home,
    RoomZone.floor,
    width: .26,
    aspect: 1.8,
    paint: _wardrobe,
  ),
  const Furniture(
    'diningTable',
    RoomShelf.home,
    RoomZone.floor,
    width: .36,
    aspect: .6,
    paint: _diningTable,
  ),
  const Furniture(
    'blackboard',
    RoomShelf.classroom,
    RoomZone.wall,
    width: .5,
    aspect: .5,
    paint: _blackboard,
  ),
  const Furniture(
    'schoolDesk',
    RoomShelf.classroom,
    RoomZone.floor,
    width: .24,
    aspect: .6,
    paint: _schoolDesk,
  ),
  const Furniture(
    'teacherDesk',
    RoomShelf.classroom,
    RoomZone.floor,
    width: .34,
    aspect: .6,
    paint: _teacherDesk,
  ),
  const Furniture(
    'globe',
    RoomShelf.classroom,
    RoomZone.floor,
    width: .14,
    aspect: 1.3,
    paint: _globe,
  ),
  const Furniture(
    'worldMap',
    RoomShelf.classroom,
    RoomZone.wall,
    width: .26,
    aspect: .62,
    paint: _worldMap,
  ),
  const Furniture(
    'lockers',
    RoomShelf.classroom,
    RoomZone.floor,
    width: .3,
    aspect: 1.6,
    paint: _lockers,
  ),
  const Furniture(
    'workDesk',
    RoomShelf.work,
    RoomZone.floor,
    width: .44,
    aspect: .62,
    paint: _workDesk,
  ),
  const Furniture(
    'officeChair',
    RoomShelf.work,
    RoomZone.floor,
    width: .17,
    aspect: 1.25,
    paint: _officeChair,
  ),
  const Furniture(
    'filingCabinet',
    RoomShelf.work,
    RoomZone.floor,
    width: .16,
    aspect: 1.6,
    paint: _filingCabinet,
  ),
  const Furniture(
    'whiteboard',
    RoomShelf.work,
    RoomZone.wall,
    width: .44,
    aspect: .55,
    paint: _whiteboard,
  ),
  const Furniture(
    'corkBoard',
    RoomShelf.work,
    RoomZone.wall,
    width: .3,
    aspect: .62,
    paint: _corkBoard,
  ),
  const Furniture(
    'printer',
    RoomShelf.work,
    RoomZone.floor,
    width: .2,
    aspect: .95,
    paint: _printer,
  ),
  const Furniture(
    'window',
    RoomShelf.decor,
    RoomZone.wall,
    width: .28,
    aspect: 1.05,
    paint: _window,
  ),
  const Furniture(
    'picture',
    RoomShelf.decor,
    RoomZone.wall,
    width: .14,
    aspect: 1.2,
    paint: _picture,
  ),
  const Furniture(
    'clock',
    RoomShelf.decor,
    RoomZone.wall,
    width: .1,
    aspect: 1,
    paint: _clock,
  ),
  const Furniture(
    'plant',
    RoomShelf.decor,
    RoomZone.floor,
    width: .14,
    aspect: 1.3,
    paint: _plant,
  ),
  const Furniture(
    'bigPlant',
    RoomShelf.decor,
    RoomZone.floor,
    width: .18,
    aspect: 2,
    paint: _bigPlant,
  ),
  const Furniture(
    'pendantLamp',
    RoomShelf.decor,
    RoomZone.wall,
    width: .14,
    aspect: 1,
    paint: _pendantLamp,
  ),
  const Furniture(
    'wallShelf',
    RoomShelf.decor,
    RoomZone.wall,
    width: .26,
    aspect: .5,
    paint: _wallShelf,
  ),
];

final _byId = {for (final f in furniture) f.id: f};
