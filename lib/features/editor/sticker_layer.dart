// © 2026 G-SS CO.,LTD
import 'dart:async';

import 'package:flutter/gestures.dart';

import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../theme/motion.dart';

import '../../data/page_blocks.dart';
import 'block_list.dart' show snapAngle;

/// CR-016 free sticker layer above the page blocks. Drag to move, pinch to
/// scale, twist to rotate (snaps to 15°), long-press to remove.
///
/// CR-022: the layer lives inside the scrolling page, so a sticker stays on
/// the spot where it was put and scrolls with the page. Positions use page
/// widths ([StickerPlacement]), so the page looks the same on every phone.
/// A finger on a sticker moves the sticker, never the page.
class StickerLayer extends StatefulWidget {
  const StickerLayer({
    super.key,
    required this.stickers,
    required this.builder,
    required this.onChanged,
    this.baseSize = 96,
    this.removeLabel,
    this.labelOf,
  });

  /// Screen reader name of a placed sticker, by sticker id.
  final String Function(String stickerId)? labelOf;

  final List<StickerPlacement> stickers;
  final Widget Function(String stickerId) builder;
  final ValueChanged<List<StickerPlacement>> onChanged;
  final double baseSize;

  /// Screen reader hint for the long-press remove action.
  final String? removeLabel;

  static ValueKey<String> stickerKey(String id) => ValueKey('sticker.$id');

  /// Hold this long without moving to remove a sticker.
  static const removeDelay = Duration(milliseconds: 500);

  @override
  State<StickerLayer> createState() => _StickerLayerState();
}

class _StickerLayerState extends State<StickerLayer> {
  StickerPlacement? _start;

  /// CR-035 (diary3d/dan-sticker-va-bang-washi): the sticker under the finger
  /// lifts off the page, larger with a far shadow; it settles when let go.
  String? _lifted;
  Offset _focal = Offset.zero;
  Timer? _hold;

  void _update(StickerPlacement next) => widget.onChanged([
    for (final s in widget.stickers) s.id == next.id ? next : s,
  ]);

  void _remove(String id) => widget.onChanged([
    for (final o in widget.stickers)
      if (o.id != id) o,
  ]);

  void _cancelHold() {
    _hold?.cancel();
    _hold = null;
  }

  @override
  void dispose() {
    _cancelHold();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight;
        // Lowest centre a sticker may have on this page, in page widths.
        final bottom = w > 0 && h.isFinite ? h / w : StickerPlacement.maxY;
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            for (final s in widget.stickers)
              Positioned(
                left: s.x * w - widget.baseSize * s.scale / 2,
                top: s.y * w - widget.baseSize * s.scale / 2,
                width: widget.baseSize * s.scale,
                height: widget.baseSize * s.scale,
                child: Semantics(
                  label: widget.labelOf?.call(s.stickerId),
                  image: true,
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
                                setState(() => _lifted = s.id);
                                _focal = d.focalPoint;
                                _cancelHold();
                                _hold = Timer(StickerLayer.removeDelay, () {
                                  _hold = null;
                                  _start = null;
                                  _lifted = null;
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
                                }
                                if (_hold != null) return;
                                _update(
                                  st.copyWith(
                                    x: st.x + delta.dx / w,
                                    y: (st.y + delta.dy / w).clamp(0.0, bottom),
                                    scale: st.scale * d.scale,
                                    rotation: d.pointerCount > 1
                                        ? snapAngle(st.rotation + d.rotation)
                                        : st.rotation,
                                  ),
                                );
                              }
                              ..onEnd = (_) {
                                _cancelHold();
                                _start = null;
                                setState(() => _lifted = null);
                              };
                          }),
                    },
                    child: AnimatedScale(
                      scale: _lifted == s.id ? 1.1 : 1,
                      duration: Motion.of(context, Motion.quick),
                      child: Transform.rotate(
                        angle: s.rotation,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            if (_lifted == s.id)
                              Positioned.fill(
                                child: Transform.translate(
                                  offset: const Offset(4, 9),
                                  child: ImageFiltered(
                                    imageFilter: ImageFilter.blur(
                                      sigmaX: 5,
                                      sigmaY: 5,
                                    ),
                                    child: ColorFiltered(
                                      colorFilter: const ColorFilter.mode(
                                        Color(0x40000000),
                                        BlendMode.srcIn,
                                      ),
                                      child: FittedBox(
                                        child: widget.builder(s.stickerId),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            Positioned.fill(
                              child: FittedBox(
                                child: widget.builder(s.stickerId),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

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
