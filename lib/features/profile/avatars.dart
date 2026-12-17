// © 2026 G-SS CO.,LTD
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../theme/brand.dart';

/// System avatars: 6 families x 4 colours = 24 (Q-P4-05). Ref format `sys:<family>-<1..4>`.
/// Interim art is drawn in code from the brand palette (GSS own work, ASSETS.md); the
/// Canva-made set can replace [SystemAvatarArt] later without changing stored refs.
abstract final class SystemAvatars {
  static const families = ['bloom', 'leaf', 'star', 'wave', 'moon', 'spark'];
  static const colours = [Brand.violet, Brand.blue, Brand.mint, Brand.orange];

  static final List<String> all = [
    for (final f in families)
      for (var i = 1; i <= 4; i++) 'sys:$f-$i',
  ];

  /// The 6 shown in the Welcome row (SCR-04 ITEM-03): variant 1 of each family.
  static final List<String> welcomeRow = [for (final f in families) 'sys:$f-1'];

  static bool isValid(String ref) => all.contains(ref);
}

/// Shows a profile avatar: a system avatar, or own photo bytes (already decrypted).
class AvatarView extends StatelessWidget {
  const AvatarView({
    super.key,
    required this.avatarRef,
    this.photo,
    this.size = 56,
  });

  final String avatarRef;
  final Uint8List? photo;
  final double size;

  @override
  Widget build(BuildContext context) {
    final radius = Brand.signature(size * 0.32);
    if (photo != null) {
      return ClipRRect(
        borderRadius: radius,
        child: Image.memory(
          photo!,
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      );
    }
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: SystemAvatarArt(avatarRef)),
    );
  }
}

class SystemAvatarArt extends CustomPainter {
  SystemAvatarArt(String ref)
    : family = _family(ref),
      colour = SystemAvatars.colours[_variant(ref) - 1];

  final String family;
  final Color colour;

  static String _family(String ref) {
    final f = ref.replaceFirst('sys:', '').split('-').first;
    return SystemAvatars.families.contains(f) ? f : 'bloom';
  }

  static int _variant(String ref) =>
      (int.tryParse(ref.split('-').last) ?? 1).clamp(1, 4);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final bg = RRect.fromRectAndCorners(
      Offset.zero & size,
      topLeft: Radius.circular(s * .32),
      topRight: Radius.circular(s * .32),
      bottomRight: Radius.circular(s * .32),
      bottomLeft: Radius.circular(s * .08),
    );
    canvas.drawRRect(bg, Paint()..color = colour.withValues(alpha: .22));
    final ink = Paint()..color = colour;
    final navy = Paint()..color = Brand.navy;
    final c = Offset(s / 2, s / 2);
    switch (family) {
      case 'bloom':
        for (var i = 0; i < 5; i++) {
          final a = i * 2 * math.pi / 5;
          canvas.drawCircle(
            c + Offset(math.cos(a), math.sin(a)) * s * .17,
            s * .13,
            ink,
          );
        }
        canvas.drawCircle(c, s * .09, navy);
      case 'leaf':
        final p = Path()
          ..moveTo(s * .25, s * .75)
          ..quadraticBezierTo(s * .2, s * .2, s * .75, s * .25)
          ..quadraticBezierTo(s * .8, s * .8, s * .25, s * .75);
        canvas.drawPath(p, ink);
        canvas.drawLine(
          Offset(s * .3, s * .7),
          Offset(s * .62, s * .38),
          navy..strokeWidth = s * .04,
        );
      case 'star':
        final p = Path();
        for (var i = 0; i < 10; i++) {
          final r = i.isEven ? s * .3 : s * .13;
          final a = -math.pi / 2 + i * math.pi / 5;
          final pt = c + Offset(math.cos(a), math.sin(a)) * r;
          i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
        }
        canvas.drawPath(p..close(), ink);
      case 'wave':
        final w = Paint()
          ..color = colour
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * .09
          ..strokeCap = StrokeCap.round;
        for (final y in [.38, .62]) {
          final p = Path()..moveTo(s * .22, s * y);
          p.cubicTo(
            s * .38,
            s * (y - .12),
            s * .52,
            s * (y + .12),
            s * .78,
            s * y,
          );
          canvas.drawPath(p, w);
        }
      case 'moon':
        canvas.drawCircle(c, s * .27, ink);
        canvas.drawCircle(
          c + Offset(s * .12, -s * .08),
          s * .22,
          Paint()
            ..color = Color.alphaBlend(
              colour.withValues(alpha: .22),
              Colors.white,
            ),
        );
      case 'spark':
        final r = RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: s * .16, height: s * .56),
          Radius.circular(s * .08),
        );
        canvas.drawRRect(r, ink);
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(math.pi / 2);
        canvas.translate(-c.dx, -c.dy);
        canvas.drawRRect(r, ink);
        canvas.restore();
        canvas.drawCircle(c, s * .07, navy);
    }
  }

  @override
  bool shouldRepaint(SystemAvatarArt old) =>
      old.family != family || old.colour != colour;
}
