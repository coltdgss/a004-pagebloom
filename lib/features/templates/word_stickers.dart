// © 2026 G-SS CO.,LTD
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/brand.dart';

/// Script of a word sticker; picks the bundled subset font (CR-010).
enum StickerScript {
  korean('PagebloomKR'),
  japanese('PagebloomJP');

  const StickerScript(this.fontFamily);
  final String fontFamily;
}

/// Badge shape behind a word sticker.
enum BadgeShape { pill, burst, heart, cloud, ticket, bubble }

/// SCR-07 word stickers (CR-010, A004-DEC-11): decorative Korean and Japanese
/// words. The word is artwork drawn with a subset font (only these glyphs ship),
/// so it is not translatable UI text. The screen-reader label is the English
/// meaning from ARB (`sticker.word.<id>`); [meaning] is the proposed copy.
/// Generic K-pop style only: no band names, logos or lyrics.
enum WordSticker {
  oneul(
    'oneul',
    '오늘',
    'Today',
    StickerScript.korean,
    BadgeShape.pill,
    Brand.pink,
    Color(0xFF14101C),
  ),
  saranghae(
    'saranghae',
    '사랑해',
    'Love you',
    StickerScript.korean,
    BadgeShape.heart,
    Color(0xFFFF4FA3),
    Colors.white,
  ),
  hwaiting(
    'hwaiting',
    '화이팅',
    'You got this',
    StickerScript.korean,
    BadgeShape.burst,
    Brand.yellow,
    Brand.navy,
  ),
  daebak(
    'daebak',
    '대박',
    'Awesome',
    StickerScript.korean,
    BadgeShape.ticket,
    Color(0xFF14101C),
    Color(0xFFFF7AB8),
  ),
  haengbok(
    'haengbok',
    '행복',
    'Happy',
    StickerScript.korean,
    BadgeShape.cloud,
    Brand.mint,
    Brand.navy,
  ),
  choego(
    'choego',
    '최고',
    'The best',
    StickerScript.korean,
    BadgeShape.bubble,
    Brand.violet,
    Colors.white,
  ),
  kawaii(
    'kawaii',
    'かわいい',
    'Cute',
    StickerScript.japanese,
    BadgeShape.cloud,
    Color(0xFFFFC2DA),
    Color(0xFF8A1550),
  ),
  saikou(
    'saikou',
    '最高',
    'The best',
    StickerScript.japanese,
    BadgeShape.burst,
    Brand.orange,
    Colors.white,
  ),
  arigatou(
    'arigatou',
    'ありがとう',
    'Thank you',
    StickerScript.japanese,
    BadgeShape.pill,
    Brand.blue,
    Colors.white,
  ),
  yume(
    'yume',
    '夢',
    'Dream',
    StickerScript.japanese,
    BadgeShape.bubble,
    Color(0xFF2A1F5C),
    Color(0xFFFFE27A),
  ),
  ganbatte(
    'ganbatte',
    'がんばって',
    'Do your best',
    StickerScript.japanese,
    BadgeShape.ticket,
    Brand.magenta,
    Colors.white,
  ),
  sugoi(
    'sugoi',
    'すごい',
    'Amazing',
    StickerScript.japanese,
    BadgeShape.heart,
    Brand.yellow,
    Brand.navy,
  );

  const WordSticker(
    this.id,
    this.word,
    this.meaning,
    this.script,
    this.shape,
    this.fill,
    this.ink,
  );

  /// Stored in TBL-01.sticker_json as `word.<id>`.
  final String id;
  final String word;
  final String meaning;
  final StickerScript script;
  final BadgeShape shape;
  final Color fill;
  final Color ink;
}

/// Paints the badge (fill + navy outline) on a 100 x 60 grid.
class _BadgePainter extends CustomPainter {
  const _BadgePainter(this.shape, this.fill);
  final BadgeShape shape;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 60);
    final p = switch (shape) {
      BadgeShape.pill =>
        Path()
          ..addRRect(RRect.fromLTRBR(4, 10, 96, 50, const Radius.circular(20))),
      BadgeShape.burst => _burst(),
      BadgeShape.heart =>
        Path()
          ..moveTo(50, 57)
          ..cubicTo(-6, 34, 8, -6, 50, 14)
          ..cubicTo(92, -6, 106, 34, 50, 57)
          ..close(),
      BadgeShape.cloud =>
        Path()
          ..addOval(const Rect.fromLTWH(4, 18, 34, 34))
          ..addOval(const Rect.fromLTWH(22, 4, 40, 40))
          ..addOval(const Rect.fromLTWH(52, 10, 38, 38))
          ..addOval(const Rect.fromLTWH(62, 24, 34, 30))
          ..addRRect(
            RRect.fromLTRBR(14, 28, 88, 54, const Radius.circular(13)),
          ),
      BadgeShape.ticket => _ticket(),
      BadgeShape.bubble =>
        Path()
          ..addRRect(RRect.fromLTRBR(4, 4, 96, 46, const Radius.circular(16)))
          ..moveTo(22, 44)
          ..lineTo(18, 58)
          ..lineTo(36, 44)
          ..close(),
    };
    final merged = Path.combine(PathOperation.union, p, Path());
    canvas.drawPath(
      merged.shift(const Offset(2.5, 3)),
      Paint()..color = Brand.navy.withValues(alpha: .25),
    );
    canvas.drawPath(merged, Paint()..color = fill);
    canvas.drawPath(
      merged,
      Paint()
        ..color = Brand.navy
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );
  }

  static Path _burst() {
    final p = Path();
    const c = Offset(50, 30);
    for (var i = 0; i < 28; i++) {
      final a = -math.pi / 2 + i * math.pi / 14;
      final r = i.isEven ? 1.0 : .82;
      final pt = c + Offset(math.cos(a) * 48 * r, math.sin(a) * 29 * r);
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    return p..close();
  }

  static Path _ticket() {
    final body = Path()
      ..addRRect(RRect.fromLTRBR(4, 10, 96, 50, const Radius.circular(6)));
    final notches = Path()
      ..addOval(Rect.fromCircle(center: const Offset(4, 30), radius: 7))
      ..addOval(Rect.fromCircle(center: const Offset(96, 30), radius: 7));
    return Path.combine(PathOperation.difference, body, notches);
  }

  @override
  bool shouldRepaint(_BadgePainter old) =>
      old.shape != shape || old.fill != fill;
}

/// A word sticker; [semanticLabel] comes from ARB (`sticker.word.*`). The word
/// itself is excluded from semantics so screen readers say the English meaning.
class WordStickerView extends StatelessWidget {
  const WordStickerView(
    this.sticker, {
    super.key,
    this.width = 100,
    this.semanticLabel,
    this.angle = 0,
  });
  final WordSticker sticker;
  final double width;
  final String? semanticLabel;

  /// Small tilt in radians for a hand-placed look.
  final double angle;

  @override
  Widget build(BuildContext context) {
    final h = width * .6;
    final len = sticker.word.runes.length;
    final fontSize = width * (len <= 2 ? .27 : (len == 3 ? .22 : .16));
    return Semantics(
      image: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Transform.rotate(
        angle: angle,
        child: SizedBox(
          width: width,
          height: h,
          child: CustomPaint(
            painter: _BadgePainter(sticker.shape, sticker.fill),
            child: Padding(
              padding: EdgeInsets.only(
                bottom: sticker.shape == BadgeShape.bubble ? h * .2 : 0,
                top: sticker.shape == BadgeShape.heart ? h * .02 : 0,
              ),
              child: Center(
                child: Text(
                  sticker.word,
                  maxLines: 1,
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    fontFamily: sticker.script.fontFamily,
                    fontSize: fontSize,
                    height: 1.1,
                    color: sticker.ink,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
