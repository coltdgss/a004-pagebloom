// © 2026 G-SS CO.,LTD
// A004-T-033 FN-26 (CR-019): handwriting block with finger or stylus.
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/ink.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import '../../theme/glyphs.dart';
import 'ink_palette.dart';

/// Block height = width × this.
const inkAspect = 0.75;

Color inkColour(InkPen pen, Color ink) => switch (pen) {
  InkPen.ink => ink,
  InkPen.violet => Brand.violet,
  InkPen.blue => Brand.blue,
  InkPen.pink => Brand.magenta,
  InkPen.red => const Color(0xFFE5484D),
  InkPen.coral => const Color(0xFFFF7A59),
  InkPen.orange => const Color(0xFFF5820B),
  InkPen.yellow => const Color(0xFFF2C200),
  InkPen.lime => const Color(0xFF84C21A),
  InkPen.green => const Color(0xFF1F9D63),
  InkPen.teal => const Color(0xFF0FA3A3),
  InkPen.sky => const Color(0xFF38A9F0),
  InkPen.navy => const Color(0xFF1E3A8A),
  InkPen.lavender => const Color(0xFFB48CF2),
  InkPen.brown => const Color(0xFF8B5E3C),
  InkPen.grey => const Color(0xFF6B7280),
};

/// CR-050: every colour's name, for labels and screen readers.
String inkPenName(AppLocalizations l, InkPen p) => switch (p) {
  InkPen.ink => l.inkPenInk,
  InkPen.violet => l.inkPenViolet,
  InkPen.blue => l.inkPenBlue,
  InkPen.pink => l.inkPenPink,
  InkPen.red => l.inkPenRed,
  InkPen.coral => l.inkPenCoral,
  InkPen.orange => l.inkPenOrange,
  InkPen.yellow => l.inkPenYellow,
  InkPen.lime => l.inkPenLime,
  InkPen.green => l.inkPenGreen,
  InkPen.teal => l.inkPenTeal,
  InkPen.sky => l.inkPenSky,
  InkPen.navy => l.inkPenNavy,
  InkPen.lavender => l.inkPenLavender,
  InkPen.brown => l.inkPenBrown,
  InkPen.grey => l.inkPenGrey,
};

double inkWidth(InkWidth w) => switch (w) {
  InkWidth.thin => 1.6,
  InkWidth.medium => 2.8,
  InkWidth.thick => 5,
};

/// Draws strokes with quadratic curves through the midpoints; width follows
/// pressure. Shared by the editor, Page view and export.
void paintStroke(Canvas canvas, Size size, InkStroke s, Color ink) {
  final pts = s.points;
  if (pts.isEmpty) return;
  final base = inkWidth(s.width) * size.width / 320;
  final paint = Paint()
    ..color = inkColour(s.pen, ink)
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  Offset at(InkPoint p) => Offset(p.x * size.width, p.y * size.height);
  double w(InkPoint p) => base * (0.55 + 0.9 * p.p.clamp(0.0, 1.0));
  if (s.tool == InkTool.highlighter) {
    // CR-023: one see-through path at a steady width, so crossings inside
    // a line do not get darker.
    paint
      ..color = paint.color.withValues(alpha: .32)
      ..strokeWidth = base * 4
      ..strokeCap = StrokeCap.square;
    final path = Path()..moveTo(at(pts.first).dx, at(pts.first).dy);
    if (pts.length == 1) path.lineTo(at(pts.first).dx + .1, at(pts.first).dy);
    for (var i = 1; i < pts.length; i++) {
      final a = at(pts[i - 1]), b = at(pts[i]);
      path.quadraticBezierTo(a.dx, a.dy, (a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
      if (i == pts.length - 1) path.lineTo(b.dx, b.dy);
    }
    canvas.drawPath(path, paint);
    return;
  }
  if (pts.length == 1) {
    canvas.drawCircle(
      at(pts.first),
      w(pts.first) / 2,
      Paint()..color = paint.color,
    );
    return;
  }
  var prevMid = at(pts.first);
  for (var i = 1; i < pts.length; i++) {
    final a = at(pts[i - 1]), b = at(pts[i]);
    final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
    final path = Path()
      ..moveTo(prevMid.dx, prevMid.dy)
      ..quadraticBezierTo(a.dx, a.dy, mid.dx, mid.dy);
    if (i == pts.length - 1) path.lineTo(b.dx, b.dy);
    canvas.drawPath(path, paint..strokeWidth = w(pts[i]));
    prevMid = mid;
  }
}

/// Read-only ink (Page view and export).
class InkView extends StatelessWidget {
  const InkView({super.key, required this.strokes, required this.ink});
  final List<InkStroke> strokes;
  final Color ink;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1 / inkAspect,
    child: CustomPaint(painter: _StrokesPainter(strokes, ink)),
  );
}

class _StrokesPainter extends CustomPainter {
  const _StrokesPainter(this.strokes, this.ink);
  final List<InkStroke> strokes;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    for (final s in strokes) {
      paintStroke(canvas, size, s, ink);
    }
  }

  @override
  bool shouldRepaint(_StrokesPainter old) =>
      old.strokes != strokes || old.ink != ink;
}

/// The editable block: draw, Undo, Clear (with confirm), pen and width.
/// Once a stylus touches the block, finger and palm touches stop drawing.
class InkCanvas extends StatefulWidget {
  const InkCanvas({
    super.key,
    required this.strokes,
    required this.onChanged,
    this.enabled = true,
    this.clock,
  });

  final List<InkStroke> strokes;
  final ValueChanged<List<InkStroke>> onChanged;
  final bool enabled;

  /// Test hook for stroke times.
  final Duration Function()? clock;

  static const padKey = ValueKey('ink.pad');

  /// How often finished strokes were re-recorded (tests check that drawing
  /// one stroke does not re-record the old ones on every point).
  @visibleForTesting
  static int pictureBuilds = 0;
  static const undoKey = ValueKey('ink.undo');
  static const clearKey = ValueKey('ink.clear');
  static const colourKey = ValueKey('ink.colour');
  static ValueKey<String> widthKey(InkWidth w) =>
      ValueKey('ink.width.${w.name}');

  @override
  State<InkCanvas> createState() => _InkCanvasState();
}

class _InkCanvasState extends State<InkCanvas> {
  InkPen _pen = InkPen.ink;
  InkWidth _width = InkWidth.medium;
  bool _stylusSeen = false;
  int? _pointer;
  List<InkPoint> _live = const [];
  final _sw = Stopwatch();

  /// Finished strokes recorded once; only the live stroke repaints per frame.
  ui.Picture? _cache;
  Size? _cacheSize;
  List<InkStroke>? _cacheStrokes;
  Color? _cacheInk;

  @override
  void dispose() {
    _cache?.dispose();
    super.dispose();
  }

  ui.Picture _picture(Size size, Color ink) {
    if (_cache != null &&
        _cacheSize == size &&
        identical(_cacheStrokes, widget.strokes) &&
        _cacheInk == ink) {
      return _cache!;
    }
    _cache?.dispose();
    InkCanvas.pictureBuilds++;
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    for (final s in widget.strokes) {
      paintStroke(c, size, s, ink);
    }
    _cacheSize = size;
    _cacheStrokes = widget.strokes;
    _cacheInk = ink;
    return _cache = rec.endRecording();
  }

  bool _accepts(PointerEvent e) {
    if (!widget.enabled) return false;
    final stylus =
        e.kind == PointerDeviceKind.stylus ||
        e.kind == PointerDeviceKind.invertedStylus;
    if (stylus) {
      _stylusSeen = true;
      return true;
    }
    // Palm rejection: after a stylus, fingers no longer draw in this block.
    return !_stylusSeen;
  }

  InkPoint _point(PointerEvent e, Size size) {
    final p = e.pressureMax > e.pressureMin
        ? ((e.pressure - e.pressureMin) / (e.pressureMax - e.pressureMin))
        : 1.0;
    final t = widget.clock?.call().inMilliseconds ?? _sw.elapsedMilliseconds;
    return InkPoint(
      (e.localPosition.dx / size.width).clamp(0.0, 1.0),
      (e.localPosition.dy / size.height).clamp(0.0, 1.0),
      p: p.clamp(0.0, 1.0),
      t: t,
    );
  }

  void _down(PointerDownEvent e, Size size) {
    if (_pointer != null || !_accepts(e)) return;
    _pointer = e.pointer;
    _sw
      ..reset()
      ..start();
    setState(() => _live = [_point(e, size)]);
  }

  void _move(PointerMoveEvent e, Size size) {
    if (e.pointer != _pointer) return;
    setState(() => _live = [..._live, _point(e, size)]);
  }

  void _up(PointerEvent e) {
    if (e.pointer != _pointer) return;
    _pointer = null;
    final pts = _live;
    setState(() => _live = const []);
    if (e is PointerCancelEvent || pts.isEmpty) return; // palm or cancel
    widget.onChanged([
      ...widget.strokes,
      InkStroke(pts, pen: _pen, width: _width),
    ]);
  }

  Future<void> _clear() async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(l10n.inkClearConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(l10n.dialogCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(l10n.inkClear),
          ),
        ],
      ),
    );
    if (ok == true) widget.onChanged(const []);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final ink = theme.textTheme.bodyLarge?.color ?? Brand.navy;
    final widthNames = {
      InkWidth.thin: l10n.inkThin,
      InkWidth.medium: l10n.inkMedium,
      InkWidth.thick: l10n.inkThick,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 1 / inkAspect,
          child: LayoutBuilder(
            builder: (context, c) {
              final size = c.biggest;
              return Semantics(
                label: l10n.blockInk,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerLow.withValues(
                      alpha: .6,
                    ),
                    borderRadius: Brand.signature(16),
                    border: Border.all(color: Brand.line),
                  ),
                  // The pad wins every pointer that starts on it, so drawing
                  // never scrolls the page or starts a block drag.
                  child: RawGestureDetector(
                    gestures: {
                      EagerGestureRecognizer:
                          GestureRecognizerFactoryWithHandlers<
                            EagerGestureRecognizer
                          >(EagerGestureRecognizer.new, (_) {}),
                    },
                    child: Listener(
                      key: InkCanvas.padKey,
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (e) => _down(e, size),
                      onPointerMove: (e) => _move(e, size),
                      onPointerUp: _up,
                      onPointerCancel: _up,
                      child: CustomPaint(
                        painter: _LivePainter(
                          _picture(size, ink),
                          _live.isEmpty
                              ? null
                              : InkStroke(_live, pen: _pen, width: _width),
                          ink,
                        ),
                        size: size,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            IconButton(
              key: InkCanvas.undoKey,
              tooltip: l10n.inkUndo,
              onPressed: widget.enabled && widget.strokes.isNotEmpty
                  ? () => widget.onChanged(
                      widget.strokes.sublist(0, widget.strokes.length - 1),
                    )
                  : null,
              icon: const GlyphIcon(GssGlyph.back),
            ),
            IconButton(
              key: InkCanvas.clearKey,
              tooltip: l10n.inkClear,
              onPressed: widget.enabled && widget.strokes.isNotEmpty
                  ? _clear
                  : null,
              icon: const GlyphIcon(GssGlyph.trash),
            ),
            // CR-050: one button opens all 16 colours.
            Semantics(
              button: true,
              label: l10n.penColourNow(inkPenName(l10n, _pen)),
              excludeSemantics: true,
              child: InkResponse(
                key: InkCanvas.colourKey,
                onTap: () async {
                  final p = await showInkPalette(
                    context,
                    current: _pen,
                    ink: ink,
                  );
                  if (p != null && mounted) setState(() => _pen = p);
                },
                radius: 24,
                child: SizedBox.square(
                  dimension: 48,
                  child: Center(
                    child: InkColourDot(pen: _pen, ink: ink),
                  ),
                ),
              ),
            ),
            for (final w in InkWidth.values)
              Semantics(
                button: true,
                selected: _width == w,
                label: widthNames[w],
                excludeSemantics: true,
                child: InkResponse(
                  key: InkCanvas.widthKey(w),
                  onTap: () => setState(() => _width = w),
                  radius: 24,
                  child: SizedBox.square(
                    dimension: 48,
                    child: Center(
                      child: Container(
                        width: 22,
                        height: inkWidth(w) + 1,
                        decoration: BoxDecoration(
                          color: _width == w ? Brand.violet : ink,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _LivePainter extends CustomPainter {
  const _LivePainter(this.cache, this.live, this.ink);
  final ui.Picture cache;
  final InkStroke? live;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..drawPicture(cache);
    if (live != null) paintStroke(canvas, size, live!, ink);
  }

  @override
  bool shouldRepaint(_LivePainter old) =>
      old.cache != cache || old.live != live || old.ink != ink;
}
