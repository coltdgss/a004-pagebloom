// © 2026 G-SS CO.,LTD
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/brand.dart';

/// SCR-07 sticker set (CR-008 item 4, proposed): 24 original stickers drawn in code,
/// no words, no third-party art. Stored in TBL-01.sticker_json by [id].
enum StickerKind {
  star,
  heart,
  sparkle,
  daisy,
  tulip,
  leaf,
  clover,
  sun,
  cloud,
  rain,
  rainbow,
  moon,
  snowflake,
  bolt,
  coffee,
  cupcake,
  balloon,
  gift,
  music,
  smile,
  crown,
  check,
  flame,
  butterfly;

  String get id => name;
}

/// Paints one sticker in a square of any size (drawn on a 100-unit grid).
class StickerPainter extends CustomPainter {
  const StickerPainter(this.kind);
  final StickerKind kind;

  static const _outline = Brand.navy;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    final line = Paint()
      ..color = _outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Paint f(Color c) => Paint()..color = c;
    void both(Path p, Color c) {
      canvas.drawPath(p, f(c));
      canvas.drawPath(p, line);
    }

    Path star(Offset o, double r, int points, double inner) {
      final p = Path();
      for (var i = 0; i < points * 2; i++) {
        final rad = i.isEven ? r : r * inner;
        final a = -math.pi / 2 + i * math.pi / points;
        final pt = o + Offset(math.cos(a), math.sin(a)) * rad;
        i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
      }
      return p..close();
    }

    Path circle(Offset o, double r) =>
        Path()..addOval(Rect.fromCircle(center: o, radius: r));

    switch (kind) {
      case StickerKind.star:
        both(star(const Offset(50, 54), 42, 5, .48), Brand.yellow);
      case StickerKind.heart:
        final p = Path()
          ..moveTo(50, 86)
          ..cubicTo(6, 58, 14, 14, 50, 32)
          ..cubicTo(86, 14, 94, 58, 50, 86)
          ..close();
        both(p, Brand.pink);
      case StickerKind.sparkle:
        final p = Path()
          ..moveTo(50, 8)
          ..quadraticBezierTo(54, 46, 92, 50)
          ..quadraticBezierTo(54, 54, 50, 92)
          ..quadraticBezierTo(46, 54, 8, 50)
          ..quadraticBezierTo(46, 46, 50, 8)
          ..close();
        both(p, Brand.mint);
      case StickerKind.daisy:
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          final o =
              const Offset(50, 50) + Offset(math.cos(a), math.sin(a)) * 24;
          both(circle(o, 15), Colors.white);
        }
        both(circle(const Offset(50, 50), 15), Brand.yellow);
      case StickerKind.tulip:
        canvas.drawLine(const Offset(50, 60), const Offset(50, 94), line);
        both(
          Path()
            ..moveTo(50, 84)
            ..quadraticBezierTo(30, 80, 26, 64)
            ..quadraticBezierTo(44, 66, 50, 84),
          const Color(0xFF3E9B7A),
        );
        both(
          Path()
            ..moveTo(28, 22)
            ..lineTo(39, 34)
            ..lineTo(50, 16)
            ..lineTo(61, 34)
            ..lineTo(72, 22)
            ..quadraticBezierTo(76, 62, 50, 64)
            ..quadraticBezierTo(24, 62, 28, 22)
            ..close(),
          Brand.magenta,
        );
      case StickerKind.leaf:
        both(
          Path()
            ..moveTo(14, 86)
            ..quadraticBezierTo(10, 20, 86, 14)
            ..quadraticBezierTo(84, 84, 14, 86)
            ..close(),
          const Color(0xFF7CC8A4),
        );
        canvas.drawLine(const Offset(14, 86), const Offset(64, 36), line);
      case StickerKind.clover:
        for (final o in const [
          Offset(50, 30),
          Offset(30, 50),
          Offset(70, 50),
          Offset(50, 70),
        ]) {
          both(circle(o, 17), const Color(0xFF3E9B7A));
        }
        canvas.drawLine(const Offset(56, 70), const Offset(70, 94), line);
      case StickerKind.sun:
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          canvas.drawLine(
            const Offset(50, 50) + Offset(math.cos(a), math.sin(a)) * 34,
            const Offset(50, 50) + Offset(math.cos(a), math.sin(a)) * 46,
            line,
          );
        }
        both(circle(const Offset(50, 50), 24), Brand.yellow);
      case StickerKind.cloud:
        final p = Path()
          ..addOval(Rect.fromCircle(center: const Offset(32, 58), radius: 18))
          ..addOval(Rect.fromCircle(center: const Offset(52, 44), radius: 24))
          ..addOval(Rect.fromCircle(center: const Offset(72, 58), radius: 18))
          ..addRRect(
            RRect.fromLTRBR(14, 56, 90, 76, const Radius.circular(10)),
          );
        final merged = Path.combine(
          PathOperation.union,
          p,
          Path()..addRect(const Rect.fromLTRB(30, 56, 72, 76)),
        );
        both(merged, Colors.white);
      case StickerKind.rain:
        final p = Path()
          ..addOval(Rect.fromCircle(center: const Offset(32, 44), radius: 16))
          ..addOval(Rect.fromCircle(center: const Offset(52, 32), radius: 22))
          ..addOval(Rect.fromCircle(center: const Offset(70, 44), radius: 16))
          ..addRRect(RRect.fromLTRBR(16, 42, 86, 60, const Radius.circular(9)));
        both(
          Path.combine(PathOperation.union, p, Path()),
          const Color(0xFFDCE6F2),
        );
        for (final x in [30.0, 50.0, 70.0]) {
          both(
            Path()
              ..moveTo(x, 68)
              ..quadraticBezierTo(x + 7, 80, x, 86)
              ..quadraticBezierTo(x - 7, 80, x, 68),
            Brand.blue,
          );
        }
      case StickerKind.rainbow:
        final colors = [
          Brand.pink,
          Brand.orange,
          Brand.yellow,
          Brand.mint,
          Brand.blue,
        ];
        for (var i = 0; i < colors.length; i++) {
          final r = 42.0 - i * 7;
          canvas.drawArc(
            Rect.fromCircle(center: const Offset(50, 72), radius: r),
            math.pi,
            math.pi,
            false,
            Paint()
              ..color = colors[i]
              ..style = PaintingStyle.stroke
              ..strokeWidth = 7,
          );
        }
        canvas.drawArc(
          Rect.fromCircle(center: const Offset(50, 72), radius: 45.5),
          math.pi,
          math.pi,
          false,
          line,
        );
        canvas.drawArc(
          Rect.fromCircle(center: const Offset(50, 72), radius: 11.5),
          math.pi,
          math.pi,
          false,
          line,
        );
      case StickerKind.moon:
        both(
          Path.combine(
            PathOperation.difference,
            circle(const Offset(48, 52), 36),
            circle(const Offset(66, 40), 30),
          ),
          const Color(0xFFFFE9A8),
        );
      case StickerKind.snowflake:
        for (var i = 0; i < 6; i++) {
          final a = i * math.pi / 3;
          final d = Offset(math.cos(a), math.sin(a));
          final n = Offset(-d.dy, d.dx);
          canvas.drawLine(
            const Offset(50, 50),
            const Offset(50, 50) + d * 40,
            line..color = Brand.blue,
          );
          final m = const Offset(50, 50) + d * 26;
          canvas.drawLine(m, m + (d + n) * 9, line);
          canvas.drawLine(m, m + (d - n) * 9, line);
        }
        line.color = _outline;
      case StickerKind.bolt:
        both(
          Path()
            ..moveTo(58, 6)
            ..lineTo(22, 56)
            ..lineTo(46, 56)
            ..lineTo(38, 94)
            ..lineTo(78, 40)
            ..lineTo(54, 40)
            ..close(),
          Brand.yellow,
        );
      case StickerKind.coffee:
        both(
          Path()
            ..moveTo(20, 40)
            ..lineTo(72, 40)
            ..lineTo(66, 84)
            ..quadraticBezierTo(46, 90, 26, 84)
            ..close(),
          Brand.orange,
        );
        canvas.drawArc(
          const Rect.fromLTRB(62, 48, 86, 70),
          -math.pi / 2,
          math.pi,
          false,
          line,
        );
        for (final x in [36.0, 54.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(x, 30)
              ..quadraticBezierTo(x - 6, 22, x, 14),
            line,
          );
        }
      case StickerKind.cupcake:
        both(
          Path()
            ..moveTo(24, 54)
            ..lineTo(76, 54)
            ..lineTo(68, 90)
            ..lineTo(32, 90)
            ..close(),
          Brand.mint,
        );
        both(
          Path()
            ..moveTo(20, 56)
            ..quadraticBezierTo(16, 32, 40, 32)
            ..quadraticBezierTo(50, 14, 62, 30)
            ..quadraticBezierTo(86, 30, 80, 56)
            ..close(),
          Brand.pink,
        );
        both(circle(const Offset(52, 18), 7), const Color(0xFFE5484D));
      case StickerKind.balloon:
        canvas.drawPath(
          Path()
            ..moveTo(50, 70)
            ..quadraticBezierTo(42, 82, 52, 94),
          line,
        );
        both(Path()..addOval(const Rect.fromLTRB(22, 8, 78, 70)), Brand.violet);
        canvas.drawArc(
          const Rect.fromLTRB(32, 18, 52, 40),
          math.pi,
          .9,
          false,
          Paint()
            ..color = Colors.white.withValues(alpha: .8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round,
        );
      case StickerKind.gift:
        both(Path()..addRect(const Rect.fromLTRB(16, 44, 84, 90)), Brand.blue);
        both(Path()..addRect(const Rect.fromLTRB(12, 32, 88, 46)), Brand.blue);
        both(
          Path()..addRect(const Rect.fromLTRB(44, 32, 56, 90)),
          Brand.yellow,
        );
        canvas.drawPath(
          Path()
            ..moveTo(50, 32)
            ..quadraticBezierTo(30, 6, 26, 26)
            ..quadraticBezierTo(30, 34, 50, 32)
            ..quadraticBezierTo(70, 6, 74, 26)
            ..quadraticBezierTo(70, 34, 50, 32),
          line,
        );
      case StickerKind.music:
        both(
          Path()..addOval(const Rect.fromLTRB(16, 66, 40, 86)),
          Brand.violet,
        );
        both(
          Path()..addOval(const Rect.fromLTRB(56, 58, 80, 78)),
          Brand.violet,
        );
        canvas.drawLine(const Offset(38, 76), const Offset(38, 22), line);
        canvas.drawLine(const Offset(78, 68), const Offset(78, 14), line);
        canvas.drawPath(
          Path()
            ..moveTo(38, 22)
            ..lineTo(78, 14)
            ..lineTo(78, 26)
            ..lineTo(38, 34)
            ..close(),
          Paint()..color = _outline,
        );
      case StickerKind.smile:
        both(circle(const Offset(50, 50), 40), Brand.yellow);
        canvas.drawCircle(const Offset(36, 42), 5, Paint()..color = _outline);
        canvas.drawCircle(const Offset(64, 42), 5, Paint()..color = _outline);
        canvas.drawArc(
          const Rect.fromLTRB(30, 40, 70, 72),
          .3,
          math.pi - .6,
          false,
          line,
        );
      case StickerKind.crown:
        both(
          Path()
            ..moveTo(14, 76)
            ..lineTo(10, 30)
            ..lineTo(32, 50)
            ..lineTo(50, 22)
            ..lineTo(68, 50)
            ..lineTo(90, 30)
            ..lineTo(86, 76)
            ..close(),
          Brand.yellow,
        );
        both(circle(const Offset(50, 60), 6), Brand.pink);
      case StickerKind.check:
        both(star(const Offset(50, 50), 44, 12, .86), Brand.mint);
        canvas.drawPath(
          Path()
            ..moveTo(32, 52)
            ..lineTo(45, 64)
            ..lineTo(70, 38),
          line..strokeWidth = 7,
        );
        line.strokeWidth = 4;
      case StickerKind.flame:
        both(
          Path()
            ..moveTo(50, 8)
            ..quadraticBezierTo(84, 44, 76, 66)
            ..quadraticBezierTo(70, 92, 50, 92)
            ..quadraticBezierTo(24, 92, 24, 64)
            ..quadraticBezierTo(26, 46, 40, 36)
            ..quadraticBezierTo(42, 52, 50, 54)
            ..quadraticBezierTo(44, 30, 50, 8)
            ..close(),
          Brand.orange,
        );
        both(
          Path()
            ..moveTo(50, 58)
            ..quadraticBezierTo(64, 70, 58, 82)
            ..quadraticBezierTo(50, 88, 42, 82)
            ..quadraticBezierTo(38, 70, 50, 58)
            ..close(),
          Brand.yellow,
        );
      case StickerKind.butterfly:
        for (final dir in [-1.0, 1.0]) {
          both(
            Path()
              ..moveTo(50, 46)
              ..quadraticBezierTo(50 + dir * 48, 4, 50 + dir * 42, 44)
              ..quadraticBezierTo(50 + dir * 36, 56, 50, 50)
              ..close(),
            Brand.violet,
          );
          both(
            Path()
              ..moveTo(50, 52)
              ..quadraticBezierTo(50 + dir * 40, 58, 50 + dir * 30, 84)
              ..quadraticBezierTo(50 + dir * 12, 88, 50, 56)
              ..close(),
            Brand.pink,
          );
        }
        both(
          Path()..addRRect(
            RRect.fromLTRBR(46, 30, 54, 80, const Radius.circular(4)),
          ),
          _outline,
        );
    }
  }

  @override
  bool shouldRepaint(StickerPainter old) => old.kind != kind;
}

/// A sticker widget; [semanticLabel] comes from ARB (`sticker.*`).
class StickerView extends StatelessWidget {
  const StickerView(this.kind, {super.key, this.size = 48, this.semanticLabel});
  final StickerKind kind;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: semanticLabel,
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: StickerPainter(kind)),
    ),
  );
}
