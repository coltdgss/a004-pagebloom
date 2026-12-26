// © 2026 G-SS CO.,LTD
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/page_blocks.dart';
import '../../theme/glyphs.dart';
import '../../theme/motion.dart';

/// CR-016 free sticker layer above the page blocks. Drag to move, pinch to
/// scale, twist to rotate (snaps to 15°), long-press to remove.
///
/// CR-022: the layer lives inside the scrolling page, so a sticker stays on
/// the spot where it was put and scrolls with the page. Positions use page
/// widths ([StickerPlacement]), so the page looks the same on every phone.
/// A finger on a sticker moves the sticker, never the page.
///
/// CR-037 (ITEM-SCR06-33): every sticker casts a soft shadow. A tap selects
/// a sticker: a frame shows with a corner handle that scales and turns it
/// with one finger (or a mouse), and Flip and Remove buttons above it. A tap
/// outside, or on the sticker again, drops the selection.
class StickerLayer extends StatefulWidget {
  const StickerLayer({
    super.key,
    required this.stickers,
    required this.builder,
    required this.onChanged,
    this.baseSize = 96,
    this.removeLabel,
    this.flipLabel,
    this.labelOf,
    this.onMove,
    this.onDrop,
  });

  /// CR-038: a placed sticker is being dragged; the finger is at this global
  /// point (the editor lights the tray under it).
  final void Function(String id, Offset global)? onMove;

  /// CR-038: a dragged sticker was let go here. True when the editor took it
  /// (dropped on the tray: put away).
  final bool Function(String id, Offset global)? onDrop;

  /// Screen reader name of a placed sticker, by sticker id.
  final String Function(String stickerId)? labelOf;

  final List<StickerPlacement> stickers;
  final Widget Function(String stickerId) builder;
  final ValueChanged<List<StickerPlacement>> onChanged;
  final double baseSize;

  /// Screen reader hint for the long-press remove action, and the Remove
  /// button's tooltip.
  final String? removeLabel;

  /// Tooltip of the Flip button.
  final String? flipLabel;

  static ValueKey<String> stickerKey(String id) => ValueKey('sticker.$id');
  static const handleKey = ValueKey('sticker.handle');
  static const flipKey = ValueKey('sticker.flip');
  static const deleteKey = ValueKey('sticker.delete');
  static const frameKey = ValueKey('sticker.frame');

  /// Hold this long without moving to remove a sticker.
  static const removeDelay = Duration(milliseconds: 500);

  @override
  State<StickerLayer> createState() => _StickerLayerState();
}

class _StickerLayerState extends State<StickerLayer> {
  final _group = Object();
  StickerPlacement? _start;

  /// CR-035 (diary3d/dan-sticker-va-bang-washi): the sticker under the finger
  /// lifts off the page, larger with a far shadow; it settles when let go.
  String? _lifted;
  Offset _focal = Offset.zero;
  Offset _last = Offset.zero;
  bool _moved = false;
  Timer? _hold;

  /// CR-037: the sticker with the frame, handle and buttons.
  String? _selected;

  /// Corner handle drag: the pointer's start, from the sticker centre.
  Offset _handleFrom = Offset.zero;

  void _update(StickerPlacement next) => widget.onChanged([
    for (final s in widget.stickers) s.id == next.id ? next : s,
  ]);

  void _remove(String id) {
    if (_selected == id) _selected = null;
    widget.onChanged([
      for (final o in widget.stickers)
        if (o.id != id) o,
    ]);
  }

  void _cancelHold() {
    _hold?.cancel();
    _hold = null;
  }

  @override
  void dispose() {
    _cancelHold();
    super.dispose();
  }

  /// Snaps to the nearest 15° only when close to it (4°), so free turns stay
  /// free and straight is easy to hit.
  static double _softSnap(double a) {
    final s = snapAngle(a);
    return (s - a).abs() < math.pi / 45 ? s : a;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight;
        // Lowest centre a sticker may have on this page, in page widths.
        final bottom = w > 0 && h.isFinite ? h / w : StickerPlacement.maxY;
        final chosen = widget.stickers
            .where((s) => s.id == _selected)
            .firstOrNull;
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            for (final s in widget.stickers)
              Positioned(
                left: s.x * w - widget.baseSize * s.scale / 2,
                top: s.y * w - widget.baseSize * s.scale / 2,
                width: widget.baseSize * s.scale,
                height: widget.baseSize * s.scale,
                child: TapRegion(
                  groupId: _group,
                  onTapOutside: _selected == s.id
                      ? (_) => setState(() => _selected = null)
                      : null,
                  child: Semantics(
                    label: widget.labelOf?.call(s.stickerId),
                    image: true,
                    selected: _selected == s.id,
                    onTap: () => setState(
                      () => _selected = _selected == s.id ? null : s.id,
                    ),
                    onLongPressHint: widget.removeLabel,
                    onLongPress: () => _remove(s.id),
                    child: RawGestureDetector(
                      key: StickerLayer.stickerKey(s.id),
                      gestures: {
                        _GrabGestureRecognizer:
                            GestureRecognizerFactoryWithHandlers<
                              _GrabGestureRecognizer
                            >(_GrabGestureRecognizer.new, (r) {
                              r
                                ..onStart = (d) {
                                  _start = s;
                                  _moved = false;
                                  setState(() => _lifted = s.id);
                                  _focal = d.focalPoint;
                                  _last = d.focalPoint;
                                  _cancelHold();
                                  _hold = Timer(StickerLayer.removeDelay, () {
                                    _hold = null;
                                    _start = null;
                                    _lifted = null;
                                    _moved = false; // neither a tap nor a drag
                                    _remove(s.id);
                                  });
                                }
                                ..onUpdate = (d) {
                                  final st = _start;
                                  if (st == null) return;
                                  final delta = d.focalPoint - _focal;
                                  if (delta.distance > kTouchSlop ||
                                      d.pointerCount > 1) {
                                    _cancelHold();
                                    _moved = true;
                                  }
                                  if (_hold != null) return;
                                  _last = d.focalPoint;
                                  widget.onMove?.call(s.id, d.focalPoint);
                                  _update(
                                    st.copyWith(
                                      x: st.x + delta.dx / w,
                                      y: (st.y + delta.dy / w).clamp(
                                        0.0,
                                        bottom,
                                      ),
                                      scale: st.scale * d.scale,
                                      rotation: d.pointerCount > 1
                                          ? snapAngle(st.rotation + d.rotation)
                                          : st.rotation,
                                    ),
                                  );
                                }
                                ..onEnd = (_) {
                                  final tap = !_moved && _hold != null;
                                  final dragged = _moved && _hold == null;
                                  _cancelHold();
                                  _start = null;
                                  if (dragged &&
                                      widget.onDrop?.call(s.id, _last) ==
                                          true) {
                                    if (_selected == s.id) _selected = null;
                                    setState(() => _lifted = null);
                                    return;
                                  }
                                  setState(() {
                                    _lifted = null;
                                    // A tap (no move, no hold) selects.
                                    if (tap) {
                                      _selected = _selected == s.id
                                          ? null
                                          : s.id;
                                    }
                                  });
                                };
                            }),
                      },
                      child: AnimatedScale(
                        scale: _lifted == s.id ? 1.1 : 1,
                        duration: Motion.of(context, Motion.quick),
                        child: Transform.rotate(
                          angle: s.rotation,
                          child: PlacedSticker(
                            flipped: s.flipped,
                            lifted: _lifted == s.id,
                            child: widget.builder(s.stickerId),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (chosen != null) ..._selection(chosen, w, bottom),
          ],
        );
      },
    );
  }

  /// CR-037: frame, corner handle and the Flip / Remove buttons of [s].
  List<Widget> _selection(StickerPlacement s, double w, double bottom) {
    final theme = Theme.of(context);
    final c = Offset(s.x * w, s.y * w);
    final half = widget.baseSize * s.scale / 2;
    final corner = c + _turn(Offset(half, half), s.rotation);
    // The buttons sit above the turned sticker's highest point.
    final reach = half * math.sqrt2;
    final barTop = math.max(0.0, c.dy - reach - 56);
    const handle = 44.0;
    return [
      Positioned(
        left: c.dx - half,
        top: c.dy - half,
        width: half * 2,
        height: half * 2,
        child: IgnorePointer(
          child: Transform.rotate(
            angle: s.rotation,
            child: DecoratedBox(
              key: StickerLayer.frameKey,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: .8),
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),
      ),
      Positioned(
        left: corner.dx - handle / 2,
        top: corner.dy - handle / 2,
        width: handle,
        height: handle,
        child: TapRegion(
          groupId: _group,
          child: RawGestureDetector(
            key: StickerLayer.handleKey,
            behavior: HitTestBehavior.opaque,
            gestures: {
              _GrabGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<_GrabGestureRecognizer>(
                    _GrabGestureRecognizer.new,
                    (r) {
                      r
                        ..onStart = (d) {
                          _start = s;
                          _handleFrom = _local(d.focalPoint) - c;
                        }
                        ..onUpdate = (d) {
                          final st = _start;
                          if (st == null || _handleFrom.distance < 1) return;
                          final v = _local(d.focalPoint) - c;
                          _update(
                            st.copyWith(
                              scale:
                                  st.scale * v.distance / _handleFrom.distance,
                              rotation: _softSnap(
                                st.rotation +
                                    v.direction -
                                    _handleFrom.direction,
                              ),
                            ),
                          );
                        }
                        ..onEnd = (_) => _start = null;
                    },
                  ),
            },
            child: Center(
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: theme.colorScheme.primary,
                    width: 2,
                  ),
                  boxShadow: const [
                    BoxShadow(color: Color(0x33000000), blurRadius: 4),
                  ],
                ),
                child: const Center(child: GlyphIcon(GssGlyph.redo, size: 14)),
              ),
            ),
          ),
        ),
      ),
      Positioned(
        left: (c.dx - 52).clamp(0.0, math.max(0.0, w - 104)),
        top: barTop,
        width: 104,
        height: 48,
        child: TapRegion(
          groupId: _group,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x29000000),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  key: StickerLayer.flipKey,
                  tooltip: widget.flipLabel,
                  onPressed: () => _update(s.copyWith(flipped: !s.flipped)),
                  icon: const _FlipGlyph(),
                ),
                IconButton(
                  key: StickerLayer.deleteKey,
                  tooltip: widget.removeLabel,
                  onPressed: () => setState(() => _remove(s.id)),
                  icon: const GlyphIcon(GssGlyph.trash, size: 20),
                ),
              ],
            ),
          ),
        ),
      ),
    ];
  }

  Offset _local(Offset global) =>
      (context.findRenderObject() as RenderBox?)?.globalToLocal(global) ??
      global;

  static Offset _turn(Offset o, double a) => Offset(
    o.dx * math.cos(a) - o.dy * math.sin(a),
    o.dx * math.sin(a) + o.dy * math.cos(a),
  );
}

/// A placed sticker with its soft shadow (CR-037), mirrored when [flipped].
/// Used by the Editor layer and by Page view, so both look the same.
class PlacedSticker extends StatelessWidget {
  const PlacedSticker({
    super.key,
    required this.child,
    this.flipped = false,
    this.lifted = false,
  });

  final Widget child;
  final bool flipped;

  /// Under the finger: a farther, softer shadow.
  final bool lifted;

  @override
  Widget build(BuildContext context) {
    final art = flipped
        ? Transform(
            alignment: Alignment.center,
            transform: Matrix4.diagonal3Values(-1, 1, 1),
            child: FittedBox(child: child),
          )
        : FittedBox(child: child);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: ExcludeSemantics(
            child: Transform.translate(
              offset: lifted ? const Offset(4, 9) : const Offset(1.5, 3.5),
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(
                  sigmaX: lifted ? 5 : 2.2,
                  sigmaY: lifted ? 5 : 2.2,
                ),
                child: ColorFiltered(
                  colorFilter: ColorFilter.mode(
                    lifted ? const Color(0x40000000) : const Color(0x2E000000),
                    BlendMode.srcIn,
                  ),
                  child: art,
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(child: art),
      ],
    );
  }
}

/// Two mirrored triangles: the Flip button.
class _FlipGlyph extends StatelessWidget {
  const _FlipGlyph();

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(20),
    painter: _FlipPainter(IconTheme.of(context).color ?? Colors.black),
  );
}

class _FlipPainter extends CustomPainter {
  _FlipPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(s * .42, s * .2)
        ..lineTo(s * .42, s * .8)
        ..lineTo(s * .1, s * .8)
        ..close(),
      line,
    );
    canvas.drawPath(
      Path()
        ..moveTo(s * .58, s * .2)
        ..lineTo(s * .58, s * .8)
        ..lineTo(s * .9, s * .8)
        ..close(),
      Paint()..color = color,
    );
    canvas.drawLine(
      Offset(s * .5, s * .08),
      Offset(s * .5, s * .92),
      line..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_FlipPainter old) => old.color != color;
}

/// Smallest angle helper for sticker rotation snapping.
double snapAngle(double a, {double step = math.pi / 12}) =>
    (a / step).round() * step;

/// A scale recognizer that wins at touch-down, so a finger on a sticker
/// never starts a page scroll (the page scrolls from anywhere else).
class _GrabGestureRecognizer extends ScaleGestureRecognizer {
  _GrabGestureRecognizer();

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}
