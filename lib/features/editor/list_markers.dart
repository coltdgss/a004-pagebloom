// © 2026 G-SS CO.,LTD
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../data/repos/settings_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';

/// CR-036 bullet icons. Drawn in code (no icon font, no stock art); each has
/// its own soft colour so a list reads like a sticker sheet, not a form.
enum ListMarker {
  dot,
  heart,
  star,
  flower,
  cloud,
  sparkle,
  check,
  arrow;

  static ListMarker fromId(String? id) =>
      values.firstWhere((m) => m.name == id, orElse: () => ListMarker.dot);

  Color get color => switch (this) {
    ListMarker.dot => const Color(0xFF5B6475),
    ListMarker.heart => const Color(0xFFE5677F),
    ListMarker.star => const Color(0xFFF2B33D),
    ListMarker.flower => const Color(0xFFE88FB4),
    ListMarker.cloud => const Color(0xFF7FA8D9),
    ListMarker.sparkle => const Color(0xFFB08AE0),
    ListMarker.check => Brand.mint,
    ListMarker.arrow => const Color(0xFF4FA39A),
  };
}

String listMarkerName(AppLocalizations l, ListMarker m) => switch (m) {
  ListMarker.dot => l.markerDot,
  ListMarker.heart => l.markerHeart,
  ListMarker.star => l.markerStar,
  ListMarker.flower => l.markerFlower,
  ListMarker.cloud => l.markerCloud,
  ListMarker.sparkle => l.markerSparkle,
  ListMarker.check => l.markerCheck,
  ListMarker.arrow => l.markerArrow,
};

/// TBL-07 `editor.bullet`: the bullet icon new lists start with.
class BulletMarkerSetting extends ValueNotifier<ListMarker> {
  BulletMarkerSetting([super.value = ListMarker.dot]);

  static const key = 'editor.bullet';

  Future<void> load(SettingsRepository settings) async =>
      value = ListMarker.fromId(await settings.read(key));

  Future<void> choose(SettingsRepository settings, ListMarker m) async {
    value = m;
    await settings.write(key, m.name);
  }
}

/// One bullet icon, [size] square.
class MarkerIcon extends StatelessWidget {
  const MarkerIcon(this.marker, {super.key, this.size = 18, this.color});

  final ListMarker marker;
  final double size;

  /// Overrides the icon's own colour (ink on dark desks).
  final Color? color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _MarkerPainter(marker, color ?? marker.color),
    ),
  );
}

class _MarkerPainter extends CustomPainter {
  _MarkerPainter(this.marker, this.color);

  final ListMarker marker;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final c = Offset(s / 2, s / 2);
    final fill = Paint()..color = color;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * .13
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    switch (marker) {
      case ListMarker.dot:
        canvas.drawCircle(c, s * .17, fill);
      case ListMarker.heart:
        final p = Path()
          ..moveTo(s * .5, s * .86)
          ..cubicTo(s * .1, s * .6, s * .05, s * .32, s * .26, s * .2)
          ..cubicTo(s * .4, s * .13, s * .48, s * .24, s * .5, s * .32)
          ..cubicTo(s * .52, s * .24, s * .6, s * .13, s * .74, s * .2)
          ..cubicTo(s * .95, s * .32, s * .9, s * .6, s * .5, s * .86)
          ..close();
        canvas.drawPath(p, fill);
        canvas.drawCircle(
          Offset(s * .32, s * .33),
          s * .06,
          Paint()..color = const Color(0x99FFFFFF),
        );
      case ListMarker.star:
        final p = Path();
        for (var k = 0; k < 10; k++) {
          final r = k.isEven ? s * .44 : s * .2;
          final a = -math.pi / 2 + k * math.pi / 5;
          final o = c + Offset(math.cos(a) * r, math.sin(a) * r + s * .03);
          k == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
        }
        p.close();
        canvas.drawPath(
          p,
          Paint()
            ..color = color
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = s * .08
            ..style = PaintingStyle.fill,
        );
      case ListMarker.flower:
        for (var k = 0; k < 5; k++) {
          final a = -math.pi / 2 + k * 2 * math.pi / 5;
          canvas.drawCircle(
            c + Offset(math.cos(a), math.sin(a)) * s * .22,
            s * .17,
            fill,
          );
        }
        canvas.drawCircle(c, s * .12, Paint()..color = const Color(0xFFFFE08A));
      case ListMarker.cloud:
        canvas.drawCircle(Offset(s * .34, s * .58), s * .18, fill);
        canvas.drawCircle(Offset(s * .54, s * .44), s * .22, fill);
        canvas.drawCircle(Offset(s * .72, s * .6), s * .15, fill);
        canvas.drawRRect(
          RRect.fromLTRBR(
            s * .2,
            s * .56,
            s * .86,
            s * .76,
            Radius.circular(s * .1),
          ),
          fill,
        );
      case ListMarker.sparkle:
        Path spark(Offset o, double r) => Path()
          ..moveTo(o.dx, o.dy - r)
          ..quadraticBezierTo(o.dx + r * .18, o.dy - r * .18, o.dx + r, o.dy)
          ..quadraticBezierTo(o.dx + r * .18, o.dy + r * .18, o.dx, o.dy + r)
          ..quadraticBezierTo(o.dx - r * .18, o.dy + r * .18, o.dx - r, o.dy)
          ..quadraticBezierTo(o.dx - r * .18, o.dy - r * .18, o.dx, o.dy - r)
          ..close();
        canvas.drawPath(spark(Offset(s * .44, s * .54), s * .36), fill);
        canvas.drawPath(spark(Offset(s * .8, s * .2), s * .14), fill);
      case ListMarker.check:
        canvas.drawPath(
          Path()
            ..moveTo(s * .2, s * .52)
            ..lineTo(s * .42, s * .72)
            ..lineTo(s * .8, s * .28),
          line..strokeWidth = s * .16,
        );
      case ListMarker.arrow:
        canvas.drawPath(
          Path()
            ..moveTo(s * .22, s * .5)
            ..lineTo(s * .76, s * .5)
            ..moveTo(s * .54, s * .28)
            ..lineTo(s * .78, s * .5)
            ..lineTo(s * .54, s * .72),
          line,
        );
    }
  }

  @override
  bool shouldRepaint(_MarkerPainter old) =>
      old.marker != marker || old.color != color;
}
