// © 2026 G-SS CO.,LTD
// A004-CR-035 wave 2: the paper under a page by diary style and writing desk.
// UI/UX KB diary3d patterns (mobile-offline-ads, rebuilt for touch where the
// gallery used a mouse): viet-nhat-ky-bang-but-may (Notebook ruled paper and
// fountain pen), trang-hoa-ep-duoi-giay-can (Keepsake vellum corner),
// trang-tuan-kieu-bullet-journal (Bullet dot grid), go-nhat-ky-bang-may-danh-chu
// (Typewriter), viet-len-kinh-mo-ngay-mua (Rainy window),
// den-ban-roi-trang-viet-dem (Night lamp). Motion level 1–2; the writing page
// has no ads; rain holds still while the person types (CR-029 calm page).
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../theme/motion.dart';
import '../spaces/space_scene.dart';
import '../room/room_model.dart';
import '../room/room_painter.dart';
import 'diary_style.dart';
import 'paper_stickers.dart';

/// What the desk changes on a page with no frame and no page colour.
class DeskLook {
  const DeskLook._(this.style, this.desk, this.night);

  /// Null when the plain page stays (Classic style on Paper).
  /// [night]: the Calm Night look is on (A004-CR-053), so light paper is
  /// laid under a night veil instead of glaring white on a dark app.
  static DeskLook? of(
    DiaryStyle style,
    WritingDesk desk, {
    bool night = false,
  }) {
    if (desk == WritingDesk.paper && style == DiaryStyle.classic) return null;
    return DeskLook._(style, desk, night);
  }

  final DiaryStyle style;
  final WritingDesk desk;
  final bool night;

  bool get dark => desk == WritingDesk.rain || desk == WritingDesk.lamp;

  /// CR-053: light paper dimmed for Calm Night.
  bool get veiled => night && !dark;

  /// The night veil over light paper (NightTokens.bg at 84 %).
  static const veil = Color(0xD60D1024);

  /// CR-056: the paper over My room (warm paper at 62 %).
  static const roomVeil = Color(0x9EFBF7EF);

  /// Rules on veiled paper: thin and quiet, like the Calm family's lines.
  static const veiledRule = Color(0x3DA9B0D6);

  /// Ink with ≥ 4.5:1 contrast on this paper.
  Color get ink => veiled ? const Color(0xFFEEF0FF) : _paperInk;

  Color get _paperInk => switch (desk) {
    WritingDesk.typewriter => const Color(0xFF26211C),
    WritingDesk.rain => const Color(0xFFF2F6FF),
    WritingDesk.lamp => const Color(0xFFFFE8C2),
    WritingDesk.room => const Color(0xFF26212B),
    WritingDesk.paper => switch (style) {
      // Fountain-pen blue-black.
      DiaryStyle.notebook => const Color(0xFF1F3A68),
      DiaryStyle.keepsake => const Color(0xFF4A2E2A),
      _ => const Color(0xFF26212B),
    },
  };

  String? get fontFamily => desk == WritingDesk.typewriter ? typeFont : null;

  /// Notebook paper is ruled; rules follow the body line height.
  bool get ruled => desk == WritingDesk.paper && style == DiaryStyle.notebook;
}

/// The paper itself, painted behind the page's blocks.
class DeskPaper extends StatelessWidget {
  const DeskPaper({super.key, required this.look, this.lampAt});
  final DeskLook look;

  /// Night lamp: where the last touch was, in page coordinates.
  final Offset? lampAt;

  static const paperKey = ValueKey('desk.paper');

  @override
  Widget build(BuildContext context) => Stack(
    key: paperKey,
    fit: StackFit.expand,
    children: [
      // CR-056: the room the user built, under a paper veil.
      if (look.desk == WritingDesk.room)
        ValueListenableBuilder(
          valueListenable: MyRoom.layout,
          builder: (context, room, _) =>
              CustomPaint(painter: RoomBackdropPainter(room)),
        ),
      CustomPaint(painter: _DeskPainter(look, lampAt)),
      if (look.desk == WritingDesk.rain) const _RainDrops(),
    ],
  );
}

class _DeskPainter extends CustomPainter {
  _DeskPainter(this.look, this.lampAt);
  final DeskLook look;
  final Offset? lampAt;

  @override
  void paint(Canvas canvas, Size s) {
    final r = Offset.zero & s;
    switch (look.desk) {
      case WritingDesk.typewriter:
        canvas.drawRect(r, Paint()..color = const Color(0xFFF7F3EA));
        // Platen shadow along the top, where the paper leaves the roller.
        canvas.drawRect(
          Rect.fromLTWH(0, 0, s.width, 18),
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x33000000), Color(0x00000000)],
            ).createShader(Rect.fromLTWH(0, 0, s.width, 18)),
        );
      case WritingDesk.rain:
        canvas.drawRect(
          r,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1B2440), Color(0xFF2A2F55), Color(0xFF3B2F4E)],
            ).createShader(r),
        );
        // City lights out of focus behind the glass.
        final rnd = math.Random(7);
        for (var i = 0; i < 26; i++) {
          final c = Offset(
            rnd.nextDouble() * s.width,
            s.height * (.35 + rnd.nextDouble() * .6),
          );
          final hue = [
            const Color(0xFFFFC46B),
            const Color(0xFFFF7FA8),
            const Color(0xFF7FD3FF),
          ][i % 3];
          canvas.drawCircle(
            c,
            10 + rnd.nextDouble() * 22,
            Paint()
              ..color = hue.withValues(alpha: .16 + rnd.nextDouble() * .14)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
          );
        }
        // Mist on the glass.
        canvas.drawRect(r, Paint()..color = const Color(0x40DDE6FF));
      case WritingDesk.lamp:
        canvas.drawRect(r, Paint()..color = const Color(0xFF14100D));
        final at = lampAt ?? Offset(s.width * .5, 160);
        final glow = Rect.fromCircle(center: at, radius: s.width * .75);
        canvas.drawRect(
          r,
          Paint()
            ..shader = const RadialGradient(
              colors: [Color(0xFF5A3F22), Color(0xFF2B1E13), Color(0x0014100D)],
              stops: [0, .45, 1],
            ).createShader(glow),
        );
      case WritingDesk.paper:
        _paper(canvas, s, r);
      case WritingDesk.room:
        // Paper laid over the room: the room shows through, the words stay
        // readable (worst case dark furniture: about 6.5:1, AC in
        // cr056_my_room_test.dart).
        canvas.drawRRect(
          RRect.fromRectAndRadius(r.deflate(8), const Radius.circular(10)),
          Paint()..color = DeskLook.roomVeil,
        );
    }
    // CR-053: under Calm Night the paper keeps its grain, margin and holes,
    // but only as a faint memory under the night.
    if (look.veiled) canvas.drawRect(r, Paint()..color = DeskLook.veil);
  }

  void _paper(Canvas canvas, Size s, Rect r) {
    switch (look.style) {
      case DiaryStyle.notebook:
        canvas.drawRect(r, Paint()..color = const Color(0xFFFFFBF0));
        // Margin line.
        canvas.drawLine(
          const Offset(12, 0),
          Offset(12, s.height),
          Paint()
            ..color = const Color(0x66E5677D)
            ..strokeWidth = 1.2,
        );
      case DiaryStyle.keepsake:
        canvas.drawRect(
          r,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFF6EC), Color(0xFFF6E8DA)],
            ).createShader(r),
        );
      case DiaryStyle.bullet:
        canvas.drawRect(r, Paint()..color = const Color(0xFFFFFDF7));
        final dot = Paint()..color = const Color(0x40594A66);
        for (var y = 20.0; y < s.height; y += 20) {
          for (var x = 34.0; x < s.width; x += 20) {
            canvas.drawCircle(Offset(x, y), 1.1, dot);
          }
        }
        // CR-038: punched holes of a spiral-bound pad down the left edge,
        // each with a loop of wire going round the edge of the page.
        final hole = Paint()..color = const Color(0xFF3B3430);
        final wire = Paint()
          ..color = const Color(0xFF8E8C96)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 2.4;
        final shine = Paint()
          ..color = const Color(0xCCFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = .8;
        for (var y = 22.0; y < s.height; y += 28) {
          canvas.drawCircle(Offset(10, y), 3.6, hole);
          final loop = Path()
            ..moveTo(10, y)
            ..quadraticBezierTo(4, y - 10, -2, y - 6);
          canvas.drawPath(loop, wire);
          canvas.drawPath(loop.shift(const Offset(-.4, -.6)), shine);
        }
      case DiaryStyle.classic:
        break;
    }
  }

  @override
  bool shouldRepaint(_DeskPainter old) =>
      old.look.style != look.style ||
      old.look.desk != look.desk ||
      old.lampAt != lampAt;
}

/// Up to 12 drops slide down the glass; the window holds still while the
/// person types (3 s), with Effects off, in battery saver, or with reduced
/// motion.
class _RainDrops extends StatefulWidget {
  const _RainDrops();

  @override
  State<_RainDrops> createState() => _RainDropsState();
}

class _RainDropsState extends State<_RainDrops>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _t = ValueNotifier<double>(0);
  Duration _last = Duration.zero;

  bool get _mayMove {
    if (Motion.reduced(context)) return false;
    if (SpaceScene.effects.value == SpaceEffects.off) return false;
    if (SpaceScene.saving.value) return false;
    final at = SpaceScene.typedAt.value;
    return at == null ||
        SpaceScene.clock().difference(at) > const Duration(seconds: 3);
  }

  void _tick(Duration now) {
    final dt = (now - _last).inMicroseconds / 1e6;
    _last = now;
    if (_mayMove) _t.value += dt.clamp(0, .1);
  }

  void _sync() {
    if (!mounted) return;
    final want = SpaceScene.effects.value != SpaceEffects.off;
    if (want && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    } else if (!want && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void initState() {
    super.initState();
    SpaceScene.effects.addListener(_sync);
  }

  @override
  void dispose() {
    SpaceScene.effects.removeListener(_sync);
    _ticker.dispose();
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _DropsPainter(_t));
}

class _DropsPainter extends CustomPainter {
  _DropsPainter(this.t) : super(repaint: t);
  final ValueNotifier<double> t;

  @override
  void paint(Canvas canvas, Size s) {
    final rnd = math.Random(3);
    for (var i = 0; i < 12; i++) {
      final x = rnd.nextDouble() * s.width;
      final speed = 18 + rnd.nextDouble() * 30;
      final span = s.height + 80;
      final y = (rnd.nextDouble() * span + t.value * speed) % span - 40;
      final r = 2.5 + rnd.nextDouble() * 2.5;
      // The trail clears the mist where the drop has run.
      canvas.drawLine(
        Offset(x, y - 46),
        Offset(x, y),
        Paint()
          ..strokeWidth = r * .9
          ..strokeCap = StrokeCap.round
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x00FFFFFF), Color(0x2EFFFFFF)],
          ).createShader(Rect.fromLTWH(x - r, y - 46, r * 2, 46)),
      );
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()..color = const Color(0x55FFFFFF),
      );
      canvas.drawCircle(
        Offset(x - r * .3, y - r * .3),
        r * .35,
        Paint()..color = const Color(0xAAFFFFFF),
      );
    }
  }

  @override
  bool shouldRepaint(_DropsPainter old) => false;
}

/// Keepsake: a pressed flower in the top corner under tracing paper; a tap
/// lifts the vellum on its top hinge and a second tap lays it back.
class VellumFlower extends StatefulWidget {
  const VellumFlower({super.key});

  static const liftKey = ValueKey('desk.vellum');

  @override
  State<VellumFlower> createState() => _VellumFlowerState();
}

class _VellumFlowerState extends State<VellumFlower> {
  bool _up = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      toggled: _up,
      label: l10n.editorVellumLift,
      child: GestureDetector(
        key: VellumFlower.liftKey,
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _up = !_up),
        child: SizedBox(
          width: 76,
          height: 92,
          child: Stack(
            children: [
              const Positioned.fill(
                child: PaperStickerView(PaperSticker.flower, size: 76),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween(end: _up ? 1 : 0),
                duration: Motion.of(context, Motion.count),
                curve: Motion.enter,
                builder: (_, v, _) => Transform(
                  alignment: Alignment.topCenter,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, .002)
                    ..rotateX(-v * 1.25),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Color.lerp(
                        const Color(0xB3FFFFFF),
                        const Color(0x66FFFFFF),
                        v,
                      ),
                      borderRadius: BorderRadius.circular(3),
                      boxShadow: const [
                        BoxShadow(color: Color(0x14000000), blurRadius: 4),
                      ],
                    ),
                  ),
                ),
              ),
              // Washi holding the vellum.
              const Positioned(
                top: -14,
                left: 8,
                right: 8,
                child: IgnorePointer(
                  child: PaperStickerView(PaperSticker.washiDots, size: 60),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Notebook: a fountain-pen nib resting at the end of the page; it dips once
/// each time a word is written (level 1, off with reduced motion).
class PenNib extends StatelessWidget {
  const PenNib({super.key});

  static const nibKey = ValueKey('desk.nib');

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ValueListenableBuilder<DateTime?>(
      valueListenable: SpaceScene.typedAt,
      builder: (context, at, _) => TweenAnimationBuilder<double>(
        key: ValueKey(at),
        tween: Tween(begin: at == null ? 0 : 1, end: 0),
        duration: Motion.of(context, Motion.fold),
        builder: (_, v, _) => Transform.translate(
          offset: Offset(0, 4 * v),
          child: Transform.rotate(
            angle: -.6 - .08 * v,
            child: const CustomPaint(
              key: nibKey,
              size: Size(18, 54),
              painter: _NibPainter(),
            ),
          ),
        ),
      ),
    ),
  );
}

class _NibPainter extends CustomPainter {
  const _NibPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(3, 0, s.width - 6, s.height * .62),
      const Radius.circular(6),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFF1F3A68));
    canvas.drawRect(
      Rect.fromLTWH(3, s.height * .5, s.width - 6, 4),
      Paint()..color = const Color(0xFFE2C077),
    );
    final nib = Path()
      ..moveTo(4, s.height * .62)
      ..lineTo(s.width - 4, s.height * .62)
      ..lineTo(s.width / 2, s.height)
      ..close();
    canvas.drawPath(nib, Paint()..color = const Color(0xFFD9B56A));
    canvas.drawLine(
      Offset(s.width / 2, s.height * .7),
      Offset(s.width / 2, s.height * .97),
      Paint()
        ..color = const Color(0xFF6B5330)
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_NibPainter old) => false;
}
