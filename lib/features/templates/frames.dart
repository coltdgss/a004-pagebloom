// © 2026 G-SS CO.,LTD
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/brand.dart';
import 'themes.dart';

/// SCR-07 ITEM-03 Personal frame families (CR-008 item 1, proposed). Original art
/// drawn in code: no third-party images or fonts ship. Stored in TBL-01.frame_id.
enum FrameFamily {
  scrapbook('scrapbook', Color(0xFFFFF8EC), dark: false),
  nightJournal('night_journal', Color(0xFF0A1C2A), dark: true),
  moodboard('moodboard', Color(0xFFF3F0FF), dark: false),
  botanical('botanical', Color(0xFFEAF7F3), dark: false),
  polaroid('polaroid', Color(0xFFFFFFFF), dark: false),
  washiTape('washi_tape', Color(0xFFFFFBF4), dark: false),
  notebook('notebook', Color(0xFFFFFFFF), dark: false),
  postcard('postcard', Color(0xFFFFF6E8), dark: false),
  filmStrip('film_strip', Color(0xFFF7F4EE), dark: false),
  sunshine('sunshine', Color(0xFFFFFAE6), dark: false),
  // T-024 Dreamy pack (AD-04): unlocked by one rewarded ad or Remove ads;
  // free under 13 (RULE-11). Art from the CR-010 theme backdrops.
  neonGrid('neon_grid', Color(0xFF070B1E), dark: true, pack: dreamyPack),
  fairyGarden('fairy_garden', Color(0xFFF3E9FF), dark: false, pack: dreamyPack),
  pinkStage('pink_stage', Color(0xFF0E0B10), dark: true, pack: dreamyPack);

  const FrameFamily(this.id, this.base, {required this.dark, this.pack});
  final String id;
  final Color base;
  final bool dark;

  /// Null = built in, free for everyone.
  final String? pack;

  static const dreamyPack = 'dreamy';

  /// Where the page text may go, as fractions of the page (left, top, right, bottom).
  EdgeInsets get contentInsets => switch (this) {
    scrapbook => const EdgeInsets.fromLTRB(.10, .16, .10, .10),
    nightJournal => const EdgeInsets.fromLTRB(.10, .18, .10, .08),
    moodboard => const EdgeInsets.fromLTRB(.10, .34, .10, .08),
    botanical => const EdgeInsets.fromLTRB(.14, .24, .14, .18),
    polaroid => const EdgeInsets.fromLTRB(.10, .08, .10, .22),
    washiTape => const EdgeInsets.fromLTRB(.12, .16, .12, .14),
    notebook => const EdgeInsets.fromLTRB(.24, .10, .08, .06),
    postcard => const EdgeInsets.fromLTRB(.10, .30, .10, .10),
    filmStrip => const EdgeInsets.fromLTRB(.20, .08, .20, .08),
    sunshine => const EdgeInsets.fromLTRB(.10, .28, .10, .08),
    // The theme art sits in the top band and the bottom 22%.
    neonGrid => const EdgeInsets.fromLTRB(.10, .16, .10, .26),
    fairyGarden => const EdgeInsets.fromLTRB(.10, .16, .10, .24),
    pinkStage => const EdgeInsets.fromLTRB(.10, .18, .10, .16),
  };

  /// The CR-010 theme whose backdrop draws this frame, if any.
  PagebloomTheme? get theme => switch (this) {
    neonGrid => PagebloomTheme.futuristic,
    fairyGarden => PagebloomTheme.fairyland,
    pinkStage => PagebloomTheme.kpop,
    _ => null,
  };

  Color get onColor => dark ? Brand.paper : Brand.navy;

  /// Ruled families: the line gap at page width [w] (a 3:4 page), so text
  /// lines can sit on the rules (Android check 13/12). Null = no rules.
  double? ruleGap(double w) => this == notebook ? w * 4 / 3 * .055 : null;
}

/// Body text whose line height equals the rule gap.
TextStyle? ruledStyle(TextStyle? s, double? gap) {
  if (s == null || gap == null) return s;
  final size = s.fontSize ?? 16;
  return s.copyWith(
    height: gap / size,
    leadingDistribution: TextLeadingDistribution.even,
  );
}

/// Rules drawn from the top of the text: one under each line of [ruledStyle]
/// text, lifted by the space under the letters so they sit on the rule.
class RulesPainter extends CustomPainter {
  const RulesPainter(
    this.gap, {
    this.fontSize = 16,
    this.width,
    this.color = const Color(0xFFBFD3F2),
  });
  final double gap;
  final double fontSize;

  /// Rule colour (CR-053: quieter on Calm Night paper).
  final Color color;

  /// Stroke width; defaults to the frame's own rule weight.
  final double? width;

  @override
  void paint(Canvas canvas, Size size) {
    final lift = ((gap - fontSize * 1.2) / 2).clamp(0.0, gap / 3);
    final paint = Paint()
      ..color = color
      ..strokeWidth = width ?? size.width * .004;
    for (var y = gap - lift; y < size.height; y += gap) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(RulesPainter old) =>
      old.gap != gap ||
      old.fontSize != fontSize ||
      old.width != width ||
      old.color != color;
}

/// Paints a frame family behind the page content at any size.
class FramePainter extends CustomPainter {
  const FramePainter(this.family, {this.base, this.rules = true});
  final FrameFamily family;

  /// False when the page draws its rules from the text top (RulesPainter).
  final bool rules;

  /// Page colour chosen by the user (SCR-07 ITEM-04); null keeps the family's.
  final Color? base;
  Color get _base => base ?? family.base;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    final rr = RRect.fromRectAndCorners(
      rect,
      topLeft: Radius.circular(w * .06),
      topRight: Radius.circular(w * .06),
      bottomRight: Radius.circular(w * .06),
      bottomLeft: Radius.circular(w * .015),
    );
    canvas.save();
    canvas.clipRRect(rr);
    canvas.drawRect(rect, Paint()..color = _base);
    switch (family) {
      case FrameFamily.scrapbook:
        _scrapbook(canvas, w, h);
      case FrameFamily.nightJournal:
        _night(canvas, w, h);
      case FrameFamily.moodboard:
        _moodboard(canvas, w, h);
      case FrameFamily.botanical:
        _botanical(canvas, w, h);
      case FrameFamily.polaroid:
        _polaroid(canvas, w, h);
      case FrameFamily.washiTape:
        _washi(canvas, w, h);
      case FrameFamily.notebook:
        _notebook(canvas, w, h);
      case FrameFamily.postcard:
        _postcard(canvas, w, h);
      case FrameFamily.filmStrip:
        _film(canvas, w, h);
      case FrameFamily.sunshine:
        _sunshine(canvas, w, h);
      case FrameFamily.neonGrid:
      case FrameFamily.fairyGarden:
      case FrameFamily.pinkStage:
        ThemeBackdropPainter(family.theme!).paint(canvas, size);
    }
    canvas.restore();
    if (family == FrameFamily.scrapbook) {
      canvas.drawRRect(
        rr.deflate(1),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Brand.navy,
      );
    }
  }

  static Paint _fill(Color c) => Paint()..color = c;
  static Paint _stroke(Color c, double width) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void _tape(Canvas c, Offset center, double len, double angle, Paint p) {
    c.save();
    c.translate(center.dx, center.dy);
    c.rotate(angle);
    final r = Rect.fromCenter(
      center: Offset.zero,
      width: len,
      height: len * .3,
    );
    // zig-zag ends like torn tape
    final path = Path()..moveTo(r.left, r.top);
    path.lineTo(r.right, r.top);
    for (var i = 0; i <= 4; i++) {
      path.lineTo(
        r.right - (i.isOdd ? len * .03 : 0),
        r.top + r.height * i / 4,
      );
    }
    path.lineTo(r.left, r.bottom);
    for (var i = 4; i >= 0; i--) {
      path.lineTo(r.left + (i.isOdd ? len * .03 : 0), r.top + r.height * i / 4);
    }
    path.close();
    c.drawPath(path, p);
    c.restore();
  }

  void _scrapbook(Canvas c, double w, double h) {
    final tape = _fill(Brand.yellow.withValues(alpha: .55));
    _tape(c, Offset(w * .14, h * .05), w * .34, -.6, tape);
    _tape(c, Offset(w * .86, h * .05), w * .34, .6, tape);
    // a torn note strip at the bottom
    final strip = Path()..moveTo(0, h * .93);
    for (var x = 0.0; x <= w; x += w / 18) {
      strip.lineTo(x, (x / w * 18).round().isEven ? h * .92 : h * .94);
    }
    strip
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    c.drawPath(strip, _fill(Brand.pink.withValues(alpha: .25)));
    // paper clip
    final clip = Path()
      ..moveTo(w * .78, h * .16)
      ..lineTo(w * .78, h * .05)
      ..arcToPoint(Offset(w * .86, h * .05), radius: Radius.circular(w * .04))
      ..lineTo(w * .86, h * .19)
      ..arcToPoint(Offset(w * .80, h * .19), radius: Radius.circular(w * .03))
      ..lineTo(w * .80, h * .09);
    c.drawPath(clip, _stroke(Brand.mute, w * .012));
  }

  void _night(Canvas c, double w, double h) {
    c.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(.4, -.6),
          radius: 1.2,
          colors: const [Color(0xFF2A1C55), Brand.navy],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );
    final rnd = math.Random(7);
    final dot = _fill(Colors.white.withValues(alpha: .8));
    for (var i = 0; i < 40; i++) {
      c.drawCircle(
        Offset(rnd.nextDouble() * w, rnd.nextDouble() * h),
        w * (.003 + rnd.nextDouble() * .006),
        dot,
      );
    }
    for (final p in [Offset(w * .2, h * .08), Offset(w * .55, h * .13)]) {
      _sparkle(c, p, w * .035, _fill(Brand.yellow));
    }
    // crescent moon
    final moon = Path()
      ..addOval(
        Rect.fromCircle(center: Offset(w * .82, h * .09), radius: w * .07),
      );
    final bite = Path()
      ..addOval(
        Rect.fromCircle(center: Offset(w * .86, h * .07), radius: w * .06),
      );
    c.drawPath(
      Path.combine(PathOperation.difference, moon, bite),
      _fill(const Color(0xFFFFE9A8)),
    );
  }

  static void _sparkle(Canvas c, Offset o, double r, Paint p) {
    final s = Path()
      ..moveTo(o.dx, o.dy - r)
      ..quadraticBezierTo(o.dx, o.dy, o.dx + r, o.dy)
      ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy + r)
      ..quadraticBezierTo(o.dx, o.dy, o.dx - r, o.dy)
      ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy - r)
      ..close();
    c.drawPath(s, p);
  }

  void _moodboard(Canvas c, double w, double h) {
    final tiles = [
      (Offset(w * .22, h * .15), Brand.pink, -.12),
      (Offset(w * .50, h * .14), Brand.mint, .06),
      (Offset(w * .78, h * .16), Brand.yellow, .14),
      (Offset(w * .36, h * .27), Brand.violet, .1),
      (Offset(w * .64, h * .27), Brand.blue, -.08),
    ];
    for (final (o, color, a) in tiles) {
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(a);
      final r = Rect.fromCenter(
        center: Offset.zero,
        width: w * .26,
        height: w * .2,
      );
      c.drawRRect(
        RRect.fromRectAndRadius(
          r.shift(Offset(w * .008, w * .01)),
          Radius.circular(w * .02),
        ),
        _fill(Brand.navy.withValues(alpha: .08)),
      );
      c.drawRRect(
        RRect.fromRectAndRadius(r, Radius.circular(w * .02)),
        _fill(color.withValues(alpha: .55)),
      );
      c.drawCircle(
        Offset(0, -r.height / 2 + w * .02),
        w * .015,
        _fill(Brand.navy),
      );
      c.restore();
    }
  }

  void _leaf(Canvas c, Offset base, double len, double angle, Paint fill) {
    c.save();
    c.translate(base.dx, base.dy);
    c.rotate(angle);
    final p = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(len * .5, -len * .35, len, 0)
      ..quadraticBezierTo(len * .5, len * .35, 0, 0)
      ..close();
    c.drawPath(p, fill);
    c.drawLine(
      Offset.zero,
      Offset(len * .85, 0),
      _stroke(Colors.white.withValues(alpha: .6), len * .04),
    );
    c.restore();
  }

  void _vine(
    Canvas c,
    Offset start,
    double dir,
    double w,
    Paint stem,
    Paint leaf,
  ) {
    final path = Path()..moveTo(start.dx, start.dy);
    final pts = <(Offset, double)>[];
    for (var i = 1; i <= 5; i++) {
      final t = i / 5;
      final o =
          start +
          Offset(math.cos(dir) * w * .4 * t, math.sin(dir) * w * .4 * t) +
          Offset(
            math.sin(dir) * w * .03 * math.sin(t * 6),
            -math.cos(dir) * w * .03 * math.sin(t * 6),
          );
      path.lineTo(o.dx, o.dy);
      pts.add((o, dir + (i.isEven ? .9 : -.9)));
    }
    c.drawPath(path, stem);
    for (final (o, a) in pts) {
      _leaf(c, o, w * .1, a, leaf);
    }
  }

  void _botanical(Canvas c, double w, double h) {
    final stem = _stroke(const Color(0xFF2F7D63), w * .012);
    final leafA = _fill(const Color(0xFF3E9B7A));
    final leafB = _fill(const Color(0xFF7CC8A4));
    _vine(c, Offset(0, h * .02), .5, w, stem, leafA);
    _vine(c, Offset(w * .02, 0), 1.2, w, stem, leafB);
    _vine(c, Offset(w, h), math.pi + .5, w, stem, leafA);
    _vine(c, Offset(w * .98, h), math.pi + 1.2, w, stem, leafB);
    // small flower
    final f = Offset(w * .86, h * .08);
    for (var i = 0; i < 5; i++) {
      final a = i * 2 * math.pi / 5;
      c.drawCircle(
        f + Offset(math.cos(a), math.sin(a)) * w * .025,
        w * .022,
        _fill(Brand.pink.withValues(alpha: .8)),
      );
    }
    c.drawCircle(f, w * .016, _fill(Brand.yellow));
  }

  void _polaroid(Canvas c, double w, double h) {
    c.drawRect(Rect.fromLTWH(0, 0, w, h), _fill(const Color(0xFFF1F4F8)));
    final card = Rect.fromLTWH(w * .05, h * .03, w * .9, h * .94);
    c.drawRect(
      card.shift(Offset(0, w * .01)),
      _fill(Brand.navy.withValues(alpha: .10)),
    );
    c.drawRect(card, _fill(Colors.white));
    // inner "photo" area outline where the page text sits
    c.drawRect(
      Rect.fromLTWH(w * .1, h * .08, w * .8, h * .70),
      _stroke(Brand.line, w * .006),
    );
    // caption line under the photo area
    c.drawLine(
      Offset(w * .2, h * .88),
      Offset(w * .8, h * .88),
      _stroke(Brand.line, w * .008),
    );
  }

  void _stripes(Canvas c, Rect r, Color a, Color b) {
    c.save();
    c.clipRect(r);
    c.drawRect(r, _fill(a));
    final step = math.min(r.width, r.height) * .9;
    for (var x = r.left - r.height; x < r.right + r.height; x += step * 2) {
      final p = Path()
        ..moveTo(x, r.bottom)
        ..lineTo(x + step, r.bottom)
        ..lineTo(x + step + r.height, r.top)
        ..lineTo(x + r.height, r.top)
        ..close();
      c.drawPath(p, _fill(b));
    }
    c.restore();
  }

  void _washi(Canvas c, double w, double h) {
    final pieces = [
      (Offset(w * .18, h * .07), -.6, Brand.pink, Colors.white),
      (Offset(w * .82, h * .07), .6, Brand.mint, Colors.white),
      (Offset(w * .18, h * .93), .6, Brand.yellow, Colors.white),
      (Offset(w * .82, h * .93), -.6, Brand.blue, Colors.white),
    ];
    for (final (o, a, c1, c2) in pieces) {
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(a);
      final r = Rect.fromCenter(
        center: Offset.zero,
        width: w * .34,
        height: w * .1,
      );
      c.saveLayer(r, Paint()..color = Colors.white.withValues(alpha: .8));
      _stripes(c, r, c1.withValues(alpha: .7), c2);
      c.restore();
      c.restore();
    }
  }

  void _notebook(Canvas c, double w, double h) {
    final rule = _stroke(const Color(0xFFBFD3F2), w * .004);
    // Gap from the width (a 3:4 page), so a taller page keeps the same gap.
    final gap = FrameFamily.notebook.ruleGap(w)!;
    for (var y = w * 4 / 3 * .10; rules && y < h; y += gap) {
      c.drawLine(Offset(0, y), Offset(w, y), rule);
    }
    c.drawLine(
      Offset(w * .2, 0),
      Offset(w * .2, h),
      _stroke(Brand.pink.withValues(alpha: .7), w * .006),
    );
    for (var i = 0; i < 6; i++) {
      final y = h * (.1 + i * .16);
      c.drawCircle(
        Offset(w * .08, y),
        w * .028,
        _fill(const Color(0xFFE3E8EE)),
      );
      c.drawCircle(Offset(w * .08, y), w * .028, _stroke(Brand.line, w * .004));
    }
  }

  void _postcard(Canvas c, double w, double h) {
    // airmail border
    final band = w * .035;
    for (final r in [
      Rect.fromLTWH(0, 0, w, band),
      Rect.fromLTWH(0, h - band, w, band),
    ]) {
      _stripes(c, r, const Color(0xFFE5484D), Colors.white);
    }
    for (final r in [
      Rect.fromLTWH(0, 0, band, h),
      Rect.fromLTWH(w - band, 0, band, h),
    ]) {
      _stripes(c, r, Brand.blue, Colors.white);
    }
    // stamp with perforated edge and a heart
    final s = Rect.fromLTWH(w * .66, h * .05, w * .22, w * .26);
    c.drawRect(s, _fill(Colors.white));
    final perf = _fill(_base);
    for (var x = s.left; x <= s.right; x += w * .03) {
      c.drawCircle(Offset(x, s.top), w * .008, perf);
      c.drawCircle(Offset(x, s.bottom), w * .008, perf);
    }
    for (var y = s.top; y <= s.bottom; y += w * .03) {
      c.drawCircle(Offset(s.left, y), w * .008, perf);
      c.drawCircle(Offset(s.right, y), w * .008, perf);
    }
    final inner = s.deflate(w * .025);
    c.drawRect(inner, _fill(Brand.mint.withValues(alpha: .5)));
    StickerShapes.heart(c, inner.center, inner.width * .3, _fill(Brand.pink));
    // postmark waves
    final wave = _stroke(Brand.mute.withValues(alpha: .6), w * .006);
    for (var i = 0; i < 3; i++) {
      final p = Path()..moveTo(w * .30, h * (.09 + i * .03));
      for (var x = w * .30; x < w * .62; x += w * .04) {
        p.relativeQuadraticBezierTo(w * .01, -w * .015, w * .02, 0);
        p.relativeQuadraticBezierTo(w * .01, w * .015, w * .02, 0);
      }
      c.drawPath(p, wave);
    }
    c.drawCircle(Offset(w * .2, h * .12), w * .08, wave);
  }

  void _film(Canvas c, double w, double h) {
    final band = _fill(const Color(0xFF1E2430));
    c.drawRect(Rect.fromLTWH(0, 0, w * .14, h), band);
    c.drawRect(Rect.fromLTWH(w * .86, 0, w * .14, h), band);
    final hole = _fill(_base);
    for (var y = h * .03; y < h; y += h * .07) {
      for (final x in [w * .045, w * .895]) {
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, w * .06, h * .035),
            Radius.circular(w * .01),
          ),
          hole,
        );
      }
    }
  }

  void _sunshine(Canvas c, double w, double h) {
    c.drawRect(
      Rect.fromLTWH(0, 0, w, h * .5),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Brand.yellow.withValues(alpha: .45), _base],
        ).createShader(Rect.fromLTWH(0, 0, w, h * .5)),
    );
    final sun = Offset(w * .18, h * .11);
    final ray = _stroke(Brand.orange, w * .016);
    for (var i = 0; i < 10; i++) {
      final a = i * math.pi / 5;
      c.drawLine(
        sun + Offset(math.cos(a), math.sin(a)) * w * .11,
        sun + Offset(math.cos(a), math.sin(a)) * w * .16,
        ray,
      );
    }
    c.drawCircle(sun, w * .085, _fill(Brand.yellow));
    // little clouds
    for (final o in [Offset(w * .62, h * .10), Offset(w * .82, h * .18)]) {
      StickerShapes.cloud(c, o, w * .09, _fill(Colors.white));
    }
  }

  @override
  bool shouldRepaint(FramePainter old) =>
      old.family != family || old.base != base || old.rules != rules;
}

/// Shared shapes for frames and stickers.
abstract final class StickerShapes {
  static void heart(Canvas c, Offset o, double r, Paint p) {
    final path = Path()
      ..moveTo(o.dx, o.dy + r * .9)
      ..cubicTo(
        o.dx - r * 1.6,
        o.dy - r * .1,
        o.dx - r * .7,
        o.dy - r * 1.3,
        o.dx,
        o.dy - r * .4,
      )
      ..cubicTo(
        o.dx + r * .7,
        o.dy - r * 1.3,
        o.dx + r * 1.6,
        o.dy - r * .1,
        o.dx,
        o.dy + r * .9,
      )
      ..close();
    c.drawPath(path, p);
  }

  static void cloud(Canvas c, Offset o, double r, Paint p) {
    c.drawCircle(o + Offset(-r * .6, r * .1), r * .45, p);
    c.drawCircle(o + Offset(0, -r * .15), r * .6, p);
    c.drawCircle(o + Offset(r * .6, r * .1), r * .45, p);
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(o.dx - r * .95, o.dy, o.dx + r * .95, o.dy + r * .5),
        Radius.circular(r * .25),
      ),
      p,
    );
  }
}
