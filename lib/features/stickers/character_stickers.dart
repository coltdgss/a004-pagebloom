// © 2026 G-SS CO.,LTD
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'gss_micro_mark.dart';

/// CR-017 sticker packs. Original characters drawn in code (own art, no
/// third-party characters). Names and prices come with the store (T-032).
enum StickerPack { goofyBuds, grumplings }

enum Body {
  blob,
  toast,
  bean,
  ghost,
  drop,
  round,
  mushroom,
  tooth,
  carton,
  egg,
}

enum Eyes { dots, sparkle, sleepy, button, cyclops, xx, wide, angry }

enum Mouth { smile, tongue, fangs, stitched, zigzag, o, flat, drool }

enum Extra {
  blush,
  crown,
  horns,
  bandage,
  leaf,
  catEars,
  bunnyEars,
  batWings,
  legs,
  crack,
  bolt,
  sweat,
  halo,
}

class CharacterSticker {
  const CharacterSticker(
    this.id,
    this.pack,
    this.body,
    this.fill,
    this.eyes,
    this.mouth, {
    this.extras = const {},
    this.accent,
  });

  final String id;
  final StickerPack pack;
  final Body body;
  final Color fill;
  final Eyes eyes;
  final Mouth mouth;
  final Set<Extra> extras;
  final Color? accent;
}

const _ink = Color(0xFF2B1D2E);
const _gInk = Color(0xFF1B1530);

/// 12 cute-silly + 12 creepy-cute samples (2 x 12, Owner 16:07).
const characterStickers = <CharacterSticker>[
  CharacterSticker(
    'goofy.toast',
    StickerPack.goofyBuds,
    Body.toast,
    Color(0xFFF4C27A),
    Eyes.dots,
    Mouth.tongue,
    extras: {Extra.blush},
  ),
  CharacterSticker(
    'goofy.mochi',
    StickerPack.goofyBuds,
    Body.blob,
    Color(0xFFFFD6E5),
    Eyes.sleepy,
    Mouth.smile,
    extras: {Extra.blush},
  ),
  CharacterSticker(
    'goofy.bean',
    StickerPack.goofyBuds,
    Body.bean,
    Color(0xFF9BE58A),
    Eyes.wide,
    Mouth.o,
    extras: {Extra.sweat},
  ),
  CharacterSticker(
    'goofy.cloud',
    StickerPack.goofyBuds,
    Body.blob,
    Color(0xFFE6F3FF),
    Eyes.sparkle,
    Mouth.tongue,
    extras: {Extra.bolt},
    accent: Color(0xFFF8C126),
  ),
  CharacterSticker(
    'goofy.egg',
    StickerPack.goofyBuds,
    Body.egg,
    Color(0xFFFFF6E0),
    Eyes.dots,
    Mouth.zigzag,
    extras: {Extra.crack},
  ),
  CharacterSticker(
    'goofy.potato',
    StickerPack.goofyBuds,
    Body.bean,
    Color(0xFFD9A066),
    Eyes.sleepy,
    Mouth.drool,
    extras: {Extra.legs},
  ),
  CharacterSticker(
    'goofy.dumpling',
    StickerPack.goofyBuds,
    Body.mushroom,
    Color(0xFFFFF1D6),
    Eyes.sparkle,
    Mouth.smile,
    extras: {Extra.blush},
  ),
  CharacterSticker(
    'goofy.frog',
    StickerPack.goofyBuds,
    Body.round,
    Color(0xFF7BD389),
    Eyes.wide,
    Mouth.smile,
    extras: {Extra.crown},
    accent: Color(0xFFF8C126),
  ),
  CharacterSticker(
    'goofy.milk',
    StickerPack.goofyBuds,
    Body.carton,
    Color(0xFFFFB3C7),
    Eyes.dots,
    Mouth.o,
    extras: {Extra.blush},
  ),
  CharacterSticker(
    'goofy.drop',
    StickerPack.goofyBuds,
    Body.drop,
    Color(0xFF8EC9FF),
    Eyes.sparkle,
    Mouth.tongue,
    extras: {Extra.halo},
    accent: Color(0xFFF8C126),
  ),
  CharacterSticker(
    'goofy.sock',
    StickerPack.goofyBuds,
    Body.ghost,
    Color(0xFFB9A7FF),
    Eyes.button,
    Mouth.zigzag,
    extras: {Extra.legs},
  ),
  CharacterSticker(
    'goofy.sprout',
    StickerPack.goofyBuds,
    Body.round,
    Color(0xFFFFE08A),
    Eyes.sleepy,
    Mouth.smile,
    extras: {Extra.leaf},
    accent: Color(0xFF3A9A5B),
  ),
  CharacterSticker(
    'grump.sheet',
    StickerPack.grumplings,
    Body.ghost,
    Color(0xFFF2EEF8),
    Eyes.angry,
    Mouth.fangs,
  ),
  CharacterSticker(
    'grump.cyclops',
    StickerPack.grumplings,
    Body.blob,
    Color(0xFF9B7BD8),
    Eyes.cyclops,
    Mouth.stitched,
  ),
  CharacterSticker(
    'grump.bat',
    StickerPack.grumplings,
    Body.round,
    Color(0xFF4A3B6B),
    Eyes.angry,
    Mouth.fangs,
    extras: {Extra.batWings},
  ),
  CharacterSticker(
    'grump.shroom',
    StickerPack.grumplings,
    Body.mushroom,
    Color(0xFFD94A5A),
    Eyes.xx,
    Mouth.stitched,
  ),
  CharacterSticker(
    'grump.zombiecat',
    StickerPack.grumplings,
    Body.round,
    Color(0xFF9CC79A),
    Eyes.button,
    Mouth.stitched,
    extras: {Extra.catEars, Extra.bandage},
  ),
  CharacterSticker(
    'grump.pumpkin',
    StickerPack.grumplings,
    Body.round,
    Color(0xFFF08C29),
    Eyes.angry,
    Mouth.zigzag,
    extras: {Extra.leaf},
    accent: Color(0xFF3A6B3A),
  ),
  CharacterSticker(
    'grump.eyeball',
    StickerPack.grumplings,
    Body.round,
    Color(0xFFF8F4F0),
    Eyes.cyclops,
    Mouth.flat,
    extras: {Extra.legs},
  ),
  CharacterSticker(
    'grump.tooth',
    StickerPack.grumplings,
    Body.tooth,
    Color(0xFFFFFBF2),
    Eyes.angry,
    Mouth.drool,
    extras: {Extra.crack},
  ),
  CharacterSticker(
    'grump.devil',
    StickerPack.grumplings,
    Body.drop,
    Color(0xFFCF217A),
    Eyes.angry,
    Mouth.fangs,
    extras: {Extra.horns},
  ),
  CharacterSticker(
    'grump.bunny',
    StickerPack.grumplings,
    Body.bean,
    Color(0xFF3B3350),
    Eyes.wide,
    Mouth.stitched,
    extras: {Extra.bunnyEars},
    accent: Color(0xFFE5484D),
  ),
  CharacterSticker(
    'grump.slime',
    StickerPack.grumplings,
    Body.blob,
    Color(0xFF8BE36B),
    Eyes.xx,
    Mouth.drool,
    extras: {Extra.sweat},
  ),
  CharacterSticker(
    'grump.mummy',
    StickerPack.grumplings,
    Body.carton,
    Color(0xFFE9DFC8),
    Eyes.cyclops,
    Mouth.flat,
    extras: {Extra.bandage},
  ),
];

/// Draws one character sticker with its white die-cut border and the G-SS
/// micro mark (BRM-09b: one tint, <= 6% of the short edge, bottom-right on the
/// border in every sticker of every pack).
class CharacterStickerView extends StatelessWidget {
  const CharacterStickerView(this.sticker, {super.key, this.size = 96});
  final CharacterSticker sticker;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: CharacterPainter(sticker)),
  );
}

class CharacterPainter extends CustomPainter {
  CharacterPainter(this.s);
  final CharacterSticker s;

  /// Micro mark box on the 100-unit canvas: 6% of the short edge.
  static const markRect = Rect.fromLTWH(88.5, 88.5, 6, 6);

  /// Face area on the 100-unit canvas; the micro mark never touches it.
  static const faceZone = Rect.fromLTRB(27, 38, 73, 67);

  /// The same rule for every sticker: the lowest, right-most spot where the
  /// whole mark box, with a margin for the outline, sits inside the body fill
  /// and clear of the face. Cached per body shape.
  static final _markCache = <Body, Rect>{};

  Rect get markRectForBody =>
      _markCache.putIfAbsent(s.body, () => markRectIn(bodyPath()));

  static Rect markRectIn(Path body) {
    final b = body.getBounds();
    final w = markRect.width;
    const margin = 2.2;
    Rect? best;
    var bestScore = double.negativeInfinity;
    for (var y = b.top; y <= b.bottom; y += 1) {
      for (var x = b.left; x <= b.right; x += 1) {
        final r = Rect.fromLTWH(x, y, w, w);
        final m = r.inflate(margin);
        if (m.overlaps(faceZone) || m.top < faceZone.top) continue;
        if (!(body.contains(m.topLeft) &&
            body.contains(m.topRight) &&
            body.contains(m.bottomLeft) &&
            body.contains(m.bottomRight))) {
          continue;
        }
        // furthest towards the lower-right, keeping a little inside the edge
        final score = x + 1.4 * y;
        if (score > bestScore) {
          bestScore = score;
          best = r;
        }
      }
    }
    return best ?? Rect.fromCenter(center: b.center, width: w, height: w);
  }

  Color get ink => s.pack == StickerPack.grumplings ? _gInk : _ink;

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.shortestSide;
    canvas.save();
    canvas.scale(u / 100);
    final body = bodyPath();
    final extrasBack = _extrasBack();
    final silhouette = Path.combine(PathOperation.union, body, extrasBack);
    // die-cut border + soft shadow
    canvas.drawPath(
      silhouette.shift(const Offset(1.2, 2)),
      Paint()
        ..color = const Color(0x33000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 11
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.drawPath(
      silhouette,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(silhouette, Paint()..color = Colors.white);
    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    _drawExtrasBack(canvas, line);
    canvas.drawPath(body, Paint()..color = s.fill);
    // soft top highlight
    canvas.save();
    canvas.clipPath(body);
    canvas.drawCircle(
      const Offset(38, 30),
      22,
      Paint()..color = Colors.white.withValues(alpha: 0.28),
    );
    canvas.restore();
    canvas.drawPath(body, line);
    _drawFace(canvas, line);
    _drawExtrasFront(canvas, line);
    // micro mark: inside the body at its lower-right, a darker tone of the
    // body colour, 6% of the short edge (BRM-09b).
    paintGssMicroMark(
      canvas,
      markRectForBody,
      Color.lerp(s.fill, ink, 0.32)!,
    );
    canvas.restore();
  }

  Path bodyPath() {
    switch (s.body) {
      case Body.blob:
        return Path()
          ..moveTo(20, 70)
          ..cubicTo(8, 52, 20, 22, 50, 20)
          ..cubicTo(80, 18, 94, 46, 82, 70)
          ..cubicTo(76, 84, 26, 86, 20, 70)
          ..close();
      case Body.toast:
        return Path()
          ..moveTo(24, 84)
          ..lineTo(24, 42)
          ..cubicTo(10, 40, 12, 16, 34, 18)
          ..cubicTo(42, 10, 58, 10, 66, 18)
          ..cubicTo(88, 16, 90, 40, 76, 42)
          ..lineTo(76, 84)
          ..close();
      case Body.bean:
        return Path()
          ..moveTo(30, 22)
          ..cubicTo(48, 12, 74, 18, 76, 42)
          ..cubicTo(78, 56, 66, 58, 70, 72)
          ..cubicTo(72, 88, 34, 92, 26, 74)
          ..cubicTo(18, 58, 16, 30, 30, 22)
          ..close();
      case Body.ghost:
        return Path()
          ..moveTo(22, 82)
          ..lineTo(22, 46)
          ..cubicTo(22, 8, 78, 8, 78, 46)
          ..lineTo(78, 82)
          ..lineTo(69, 76)
          ..lineTo(59, 84)
          ..lineTo(50, 76)
          ..lineTo(41, 84)
          ..lineTo(31, 76)
          ..close();
      case Body.drop:
        return Path()
          ..moveTo(50, 12)
          ..cubicTo(62, 32, 80, 46, 78, 64)
          ..cubicTo(77, 88, 23, 88, 22, 64)
          ..cubicTo(20, 46, 38, 32, 50, 12)
          ..close();
      case Body.round:
        return Path()..addOval(const Rect.fromLTWH(18, 20, 64, 62));
      case Body.mushroom:
        return Path()
          ..moveTo(14, 54)
          ..cubicTo(14, 20, 86, 20, 86, 54)
          ..cubicTo(86, 60, 70, 60, 68, 60)
          ..lineTo(68, 80)
          ..cubicTo(68, 88, 32, 88, 32, 80)
          ..lineTo(32, 60)
          ..cubicTo(30, 60, 14, 60, 14, 54)
          ..close();
      case Body.tooth:
        return Path()
          ..moveTo(22, 30)
          ..cubicTo(26, 12, 44, 18, 50, 22)
          ..cubicTo(56, 18, 74, 12, 78, 30)
          ..cubicTo(82, 48, 74, 58, 72, 72)
          ..cubicTo(70, 88, 60, 88, 58, 74)
          ..cubicTo(56, 64, 44, 64, 42, 74)
          ..cubicTo(40, 88, 30, 88, 28, 72)
          ..cubicTo(26, 58, 18, 48, 22, 30)
          ..close();
      case Body.carton:
        return Path()
          ..moveTo(26, 84)
          ..lineTo(26, 34)
          ..lineTo(38, 18)
          ..lineTo(62, 18)
          ..lineTo(74, 34)
          ..lineTo(74, 84)
          ..close();
      case Body.egg:
        return Path()..addOval(const Rect.fromLTWH(24, 14, 52, 70));
    }
  }

  Path _extrasBack() {
    final p = Path();
    if (s.extras.contains(Extra.catEars)) {
      p.addPolygon(const [
        Offset(24, 36),
        Offset(26, 12),
        Offset(44, 24),
      ], true);
      p.addPolygon(const [
        Offset(76, 36),
        Offset(74, 12),
        Offset(56, 24),
      ], true);
    }
    if (s.extras.contains(Extra.bunnyEars)) {
      p.addOval(const Rect.fromLTWH(30, 0, 12, 30));
      p.addOval(const Rect.fromLTWH(54, 2, 12, 28));
    }
    if (s.extras.contains(Extra.batWings)) {
      p.addPolygon(const [
        Offset(22, 44),
        Offset(4, 30),
        Offset(8, 46),
        Offset(2, 56),
        Offset(22, 60),
      ], true);
      p.addPolygon(const [
        Offset(78, 44),
        Offset(96, 30),
        Offset(92, 46),
        Offset(98, 56),
        Offset(78, 60),
      ], true);
    }
    if (s.extras.contains(Extra.horns)) {
      p.addPolygon(const [
        Offset(36, 34),
        Offset(30, 14),
        Offset(44, 28),
      ], true);
      p.addPolygon(const [
        Offset(64, 34),
        Offset(70, 14),
        Offset(56, 28),
      ], true);
    }
    if (s.extras.contains(Extra.legs)) {
      p.addRRect(RRect.fromLTRBR(34, 78, 42, 92, const Radius.circular(4)));
      p.addRRect(RRect.fromLTRBR(58, 78, 66, 92, const Radius.circular(4)));
    }
    if (s.extras.contains(Extra.crown)) {
      p.addPolygon(const [
        Offset(36, 24),
        Offset(36, 10),
        Offset(43, 17),
        Offset(50, 8),
        Offset(57, 17),
        Offset(64, 10),
        Offset(64, 24),
      ], true);
    }
    if (s.extras.contains(Extra.halo)) {
      p.addOval(const Rect.fromLTWH(34, 2, 32, 10));
    }
    if (s.extras.contains(Extra.leaf)) {
      p.addOval(const Rect.fromLTWH(50, 6, 20, 12));
    }
    return p;
  }

  void _drawExtrasBack(Canvas c, Paint line) {
    final darker = Color.lerp(s.fill, ink, 0.25)!;
    final acc = s.accent ?? darker;
    void both(Path p, Color fill) {
      c.drawPath(p, Paint()..color = fill);
      c.drawPath(p, line);
    }

    if (s.extras.contains(Extra.catEars)) {
      both(
        Path()..addPolygon(const [
          Offset(24, 36),
          Offset(26, 12),
          Offset(44, 24),
        ], true),
        s.fill,
      );
      both(
        Path()..addPolygon(const [
          Offset(76, 36),
          Offset(74, 12),
          Offset(56, 24),
        ], true),
        s.fill,
      );
    }
    if (s.extras.contains(Extra.bunnyEars)) {
      both(Path()..addOval(const Rect.fromLTWH(30, 0, 12, 30)), s.fill);
      both(Path()..addOval(const Rect.fromLTWH(54, 2, 12, 28)), s.fill);
    }
    if (s.extras.contains(Extra.batWings)) {
      both(
        Path()..addPolygon(const [
          Offset(22, 44),
          Offset(4, 30),
          Offset(8, 46),
          Offset(2, 56),
          Offset(22, 60),
        ], true),
        darker,
      );
      both(
        Path()..addPolygon(const [
          Offset(78, 44),
          Offset(96, 30),
          Offset(92, 46),
          Offset(98, 56),
          Offset(78, 60),
        ], true),
        darker,
      );
    }
    if (s.extras.contains(Extra.horns)) {
      both(
        Path()..addPolygon(const [
          Offset(36, 34),
          Offset(30, 14),
          Offset(44, 28),
        ], true),
        const Color(0xFF2B1D2E),
      );
      both(
        Path()..addPolygon(const [
          Offset(64, 34),
          Offset(70, 14),
          Offset(56, 28),
        ], true),
        const Color(0xFF2B1D2E),
      );
    }
    if (s.extras.contains(Extra.legs)) {
      both(
        Path()
          ..addRRect(RRect.fromLTRBR(34, 78, 42, 92, const Radius.circular(4))),
        darker,
      );
      both(
        Path()
          ..addRRect(RRect.fromLTRBR(58, 78, 66, 92, const Radius.circular(4))),
        darker,
      );
    }
    if (s.extras.contains(Extra.leaf)) {
      both(Path()..addOval(const Rect.fromLTWH(50, 6, 20, 12)), acc);
    }
  }

  void _drawFace(Canvas c, Paint line) {
    final inkFill = Paint()..color = ink;
    final white = Paint()..color = Colors.white;
    const ly = 50.0, lx = 38.0, rx = 62.0;
    switch (s.eyes) {
      case Eyes.dots:
        c.drawCircle(const Offset(lx, ly), 3.6, inkFill);
        c.drawCircle(const Offset(rx, ly), 3.6, inkFill);
      case Eyes.sparkle:
        for (final x in [lx, rx]) {
          c.drawCircle(Offset(x, ly), 5.5, inkFill);
          c.drawCircle(Offset(x - 1.8, ly - 2), 2, white);
          c.drawCircle(Offset(x + 1.6, ly + 1.8), 0.9, white);
        }
      case Eyes.sleepy:
        for (final x in [lx, rx]) {
          c.drawArc(
            Rect.fromCenter(center: Offset(x, ly - 1), width: 10, height: 7),
            0.2,
            math.pi - 0.4,
            false,
            line,
          );
        }
      case Eyes.button:
        for (final x in [lx, rx]) {
          c.drawCircle(Offset(x, ly), 5, inkFill);
          c.drawCircle(Offset(x - 1.5, ly - 1.5), 0.9, white);
          c.drawCircle(Offset(x + 1.5, ly + 1.5), 0.9, white);
        }
      case Eyes.cyclops:
        c.drawCircle(const Offset(50, 46), 11, white);
        c.drawCircle(const Offset(50, 46), 11, line);
        c.drawCircle(
          const Offset(51, 47),
          5.5,
          Paint()..color = s.accent ?? const Color(0xFF8944F8),
        );
        c.drawCircle(const Offset(51, 47), 2.6, inkFill);
        c.drawCircle(const Offset(48.5, 44), 1.3, white);
      case Eyes.xx:
        for (final x in [lx, rx]) {
          c.drawLine(Offset(x - 4, ly - 4), Offset(x + 4, ly + 4), line);
          c.drawLine(Offset(x + 4, ly - 4), Offset(x - 4, ly + 4), line);
        }
      case Eyes.wide:
        for (final x in [lx, rx]) {
          c.drawCircle(Offset(x, ly), 6.5, white);
          c.drawCircle(Offset(x, ly), 6.5, line..strokeWidth = 2.4);
          c.drawCircle(
            Offset(x + 1, ly + 1),
            2.8,
            Paint()..color = s.accent ?? ink,
          );
        }
        line.strokeWidth = 3.2;
      case Eyes.angry:
        for (final (x, d) in [(lx, 1.0), (rx, -1.0)]) {
          c.drawCircle(Offset(x, ly + 1), 4, inkFill);
          c.drawLine(
            Offset(x - 6 * d, ly - 7),
            Offset(x + 5 * d, ly - 3),
            line,
          );
        }
    }
    const my = 64.0;
    switch (s.mouth) {
      case Mouth.smile:
        c.drawArc(
          Rect.fromCenter(
            center: const Offset(50, my - 3),
            width: 12,
            height: 9,
          ),
          0.3,
          math.pi - 0.6,
          false,
          line,
        );
      case Mouth.tongue:
        final m = Path()
          ..moveTo(43, my - 2)
          ..quadraticBezierTo(50, my + 6, 57, my - 2)
          ..close();
        c.drawPath(m, inkFill);
        c.drawOval(
          Rect.fromCenter(
            center: const Offset(52, my + 3),
            width: 6,
            height: 6,
          ),
          Paint()..color = const Color(0xFFF0517E),
        );
        c.drawOval(
          Rect.fromCenter(
            center: const Offset(52, my + 3),
            width: 6,
            height: 6,
          ),
          line..strokeWidth = 2,
        );
        line.strokeWidth = 3.2;
      case Mouth.fangs:
        c.drawLine(const Offset(41, my - 2), const Offset(59, my - 2), line);
        for (final x in [44.0, 56.0]) {
          final f = Path()
            ..moveTo(x - 2.5, my - 2)
            ..lineTo(x, my + 4)
            ..lineTo(x + 2.5, my - 2)
            ..close();
          c.drawPath(f, white);
          c.drawPath(f, line..strokeWidth = 1.6);
        }
        line.strokeWidth = 3.2;
      case Mouth.stitched:
        c.drawLine(const Offset(40, my), const Offset(60, my), line);
        for (var x = 42.0; x <= 58; x += 5) {
          c.drawLine(
            Offset(x, my - 3.5),
            Offset(x, my + 3.5),
            line..strokeWidth = 2,
          );
        }
        line.strokeWidth = 3.2;
      case Mouth.zigzag:
        final z = Path()..moveTo(40, my);
        for (var i = 1; i <= 6; i++) {
          z.lineTo(40 + i * 3.4, i.isOdd ? my - 3 : my + 2);
        }
        c.drawPath(z, line);
      case Mouth.o:
        c.drawOval(
          Rect.fromCenter(
            center: const Offset(50, my - 1),
            width: 6,
            height: 7,
          ),
          inkFill,
        );
      case Mouth.flat:
        c.drawLine(const Offset(44, my), const Offset(56, my - 1), line);
      case Mouth.drool:
        c.drawArc(
          Rect.fromCenter(
            center: const Offset(50, my - 3),
            width: 12,
            height: 9,
          ),
          0.3,
          math.pi - 0.6,
          false,
          line,
        );
        final d = Path()
          ..moveTo(53, my + 1)
          ..quadraticBezierTo(56, my + 8, 54, my + 9)
          ..quadraticBezierTo(51, my + 8, 53, my + 1);
        c.drawPath(d, Paint()..color = const Color(0xFF8EC9FF));
        c.drawPath(d, line..strokeWidth = 1.6);
        line.strokeWidth = 3.2;
    }
  }

  void _drawExtrasFront(Canvas c, Paint line) {
    final acc = s.accent ?? const Color(0xFFF8C126);
    if (s.extras.contains(Extra.blush)) {
      final b = Paint()..color = const Color(0x66F0517E);
      c.drawOval(
        Rect.fromCenter(center: const Offset(30, 58), width: 9, height: 5),
        b,
      );
      c.drawOval(
        Rect.fromCenter(center: const Offset(70, 58), width: 9, height: 5),
        b,
      );
    }
    if (s.extras.contains(Extra.crown)) {
      final p = Path()
        ..addPolygon(const [
          Offset(36, 24),
          Offset(36, 10),
          Offset(43, 17),
          Offset(50, 8),
          Offset(57, 17),
          Offset(64, 10),
          Offset(64, 24),
        ], true);
      c.drawPath(p, Paint()..color = acc);
      c.drawPath(p, line);
    }
    if (s.extras.contains(Extra.halo)) {
      final r = const Rect.fromLTWH(34, 2, 32, 10);
      c.drawOval(
        r,
        line
          ..color = acc
          ..strokeWidth = 4,
      );
      line
        ..color = ink
        ..strokeWidth = 3.2;
    }
    if (s.extras.contains(Extra.bandage)) {
      final r = RRect.fromRectAndCorners(
        const Rect.fromLTWH(58, 26, 20, 8),
        topLeft: const Radius.circular(3),
        bottomRight: const Radius.circular(3),
      );
      c.save();
      c.translate(68, 30);
      c.rotate(0.5);
      c.translate(-68, -30);
      c.drawRRect(r, Paint()..color = const Color(0xFFF6E3C8));
      c.drawRRect(r, line..strokeWidth = 2);
      c.restore();
      line.strokeWidth = 3.2;
    }
    if (s.extras.contains(Extra.crack)) {
      final p = Path()
        ..moveTo(30, 30)
        ..lineTo(36, 34)
        ..lineTo(33, 39)
        ..lineTo(39, 42);
      c.drawPath(p, line..strokeWidth = 2);
      line.strokeWidth = 3.2;
    }
    if (s.extras.contains(Extra.bolt)) {
      final p = Path()
        ..addPolygon(const [
          Offset(74, 70),
          Offset(68, 82),
          Offset(73, 82),
          Offset(69, 94),
          Offset(80, 78),
          Offset(75, 78),
          Offset(78, 70),
        ], true);
      c.drawPath(p, Paint()..color = acc);
      c.drawPath(p, line..strokeWidth = 2);
      line.strokeWidth = 3.2;
    }
    if (s.extras.contains(Extra.sweat)) {
      final p = Path()
        ..moveTo(74, 30)
        ..quadraticBezierTo(80, 40, 76, 42)
        ..quadraticBezierTo(70, 42, 74, 30);
      c.drawPath(p, Paint()..color = const Color(0xFF8EC9FF));
      c.drawPath(p, line..strokeWidth = 2);
      line.strokeWidth = 3.2;
    }
  }

  @override
  bool shouldRepaint(CharacterPainter old) => old.s != s;
}
