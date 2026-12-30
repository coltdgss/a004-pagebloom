// © 2026 G-SS CO.,LTD
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'room_furniture.dart';
import 'room_model.dart';

/// Size steps of a piece: small, normal, big.
const roomSizes = [.78, 1.0, 1.28];

/// Where [p] is drawn in a room of [s]. Floor pieces farther back are a
/// little smaller, so the floor reads as depth (front view with depth).
Rect roomPieceRect(RoomPiece p, Size s) {
  final f = furnitureById(p.id);
  if (f == null) return Rect.zero;
  var scale = roomSizes[p.size.clamp(0, 2)];
  if (f.zone == RoomZone.floor) {
    final t = ((p.y - RoomLayout.horizon) / (1 - RoomLayout.horizon)).clamp(
      0.0,
      1.0,
    );
    scale *= .78 + .22 * t;
  }
  final w = s.width * f.width * scale;
  final h = w * f.aspect;
  final c = Offset(p.x * s.width, p.y * s.height);
  // Floor pieces stand on their feet: y is where they touch the floor.
  return f.zone == RoomZone.floor
      ? Rect.fromLTWH(c.dx - w / 2, c.dy - h, w, h)
      : Rect.fromCenter(center: c, width: w, height: h);
}

/// Index of the topmost piece under [at], or null.
int? roomHit(RoomLayout l, Size s, Offset at) {
  for (var i = l.pieces.length - 1; i >= 0; i--) {
    if (roomPieceRect(l.pieces[i], s).inflate(6).contains(at)) return i;
  }
  return null;
}

/// The room: back wall, side walls, floor with boards, then every piece
/// with a contact shadow. A still picture (motion level 0).
class RoomPainter extends CustomPainter {
  RoomPainter(this.layout, {this.selected, this.selectColor});

  final RoomLayout layout;
  final int? selected;
  final Color? selectColor;

  @override
  void paint(Canvas canvas, Size s) {
    paintRoom(canvas, s, layout);
    for (var i = 0; i < layout.pieces.length; i++) {
      paintPiece(canvas, s, layout.pieces[i]);
    }
    final sel = selected;
    if (sel != null && sel < layout.pieces.length) {
      final r = roomPieceRect(layout.pieces[sel], s).inflate(5);
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(8)),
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

void paintRoom(Canvas c, Size s, RoomLayout l) {
  final hz = s.height * RoomLayout.horizon;
  final inset = s.width * .08;
  final side = s.height * .08;
  final wall = l.wallColor;
  final shade = Color.lerp(wall, const Color(0xFF000000), .12)!;
  // Back wall with a soft light from the top left.
  final back = Rect.fromLTRB(inset, 0, s.width - inset, hz);
  c.drawRect(back, Paint()..color = wall);
  c.drawRect(
    back,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-.6, -1),
        radius: 1.2,
        colors: [const Color(0x1FFFFFFF), const Color(0x00FFFFFF)],
      ).createShader(back),
  );
  // Side walls.
  final left = Path()
    ..moveTo(0, 0)
    ..lineTo(inset, 0)
    ..lineTo(inset, hz)
    ..lineTo(0, hz + side)
    ..close();
  final right = Path()
    ..moveTo(s.width, 0)
    ..lineTo(s.width - inset, 0)
    ..lineTo(s.width - inset, hz)
    ..lineTo(s.width, hz + side)
    ..close();
  c.drawPath(left, Paint()..color = shade);
  c.drawPath(right, Paint()..color = shade);
  // Floor and boards that run toward the middle.
  final floor = Path()
    ..moveTo(inset, hz)
    ..lineTo(s.width - inset, hz)
    ..lineTo(s.width, hz + side)
    ..lineTo(s.width, s.height)
    ..lineTo(0, s.height)
    ..lineTo(0, hz + side)
    ..close();
  final fl = l.floorColor;
  c.drawPath(
    floor,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color.lerp(fl, const Color(0xFF000000), .14)!, fl],
      ).createShader(Rect.fromLTRB(0, hz, s.width, s.height)),
  );
  c.save();
  c.clipPath(floor);
  final board = Paint()
    ..color = const Color(0x1F000000)
    ..strokeWidth = 1;
  final vp = Offset(s.width / 2, hz - s.height * .5);
  for (var i = -6; i <= 6; i++) {
    final x = s.width / 2 + i * s.width * .14;
    final top = Offset.lerp(vp, Offset(x, s.height), .62)!;
    c.drawLine(top, Offset(x, s.height), board);
  }
  c.restore();
  // Skirting board where wall meets floor.
  c.drawRect(
    Rect.fromLTRB(inset, hz - s.height * .012, s.width - inset, hz),
    Paint()..color = Color.lerp(wall, const Color(0xFFFFFFFF), .4)!,
  );
  c.drawLine(
    Offset(inset, hz),
    Offset(s.width - inset, hz),
    Paint()
      ..color = const Color(0x24000000)
      ..strokeWidth = 1,
  );
}

void paintPiece(Canvas c, Size s, RoomPiece p) {
  final f = furnitureById(p.id);
  if (f == null) return;
  final r = roomPieceRect(p, s);
  if (f.zone == RoomZone.floor) {
    // Contact shadow on the floor.
    c.drawOval(
      Rect.fromCenter(
        center: Offset(r.center.dx, r.bottom),
        width: r.width * 1.02,
        height: math.max(4, r.width * .1),
      ),
      Paint()
        ..color = const Color(0x33000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
  } else {
    c.drawRRect(
      RRect.fromRectAndRadius(
        r.shift(const Offset(2, 3)),
        const Radius.circular(4),
      ),
      Paint()
        ..color = const Color(0x24000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
  }
  c.save();
  if (p.flipped) {
    c.translate(r.center.dx, 0);
    c.scale(-1, 1);
    c.translate(-r.center.dx, 0);
  }
  f.paint(c, r);
  c.restore();
}

/// One piece alone, for the tray.
class PiecePreviewPainter extends CustomPainter {
  PiecePreviewPainter(this.furniture);
  final Furniture furniture;

  @override
  void paint(Canvas canvas, Size s) {
    final a = furniture.aspect;
    final w = math.min(s.width, s.height / a) * .86;
    final h = w * a;
    furniture.paint(
      canvas,
      Rect.fromCenter(center: s.center(Offset.zero), width: w, height: h),
    );
  }

  @override
  bool shouldRepaint(PiecePreviewPainter old) => old.furniture != furniture;
}

/// The room behind a page: drawn across the page width at 3:4 from the top;
/// a long page continues with the floor colour below the room.
class RoomBackdropPainter extends CustomPainter {
  RoomBackdropPainter(this.layout);
  final RoomLayout layout;

  @override
  void paint(Canvas canvas, Size s) {
    if (s.isEmpty) return;
    final h = s.width * 4 / 3;
    canvas.drawRect(Offset.zero & s, Paint()..color = layout.floorColor);
    canvas.save();
    canvas.clipRect(Offset.zero & s);
    final room = Size(s.width, h);
    paintRoom(canvas, room, layout);
    for (final p in layout.pieces) {
      paintPiece(canvas, room, p);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(RoomBackdropPainter old) => old.layout != layout;
}
