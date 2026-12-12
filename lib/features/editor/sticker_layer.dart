// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import '../../data/page_blocks.dart';
import 'block_list.dart' show snapAngle;

/// CR-016 free sticker layer above the page blocks. Drag to move, pinch to
/// scale, twist to rotate (snaps to 15°), long-press to remove. Positions are
/// fractions of the layer size, so a page looks the same on every phone.
/// Sticker art comes from [builder] (packs arrive with T-032 and T-010).
class StickerLayer extends StatefulWidget {
  const StickerLayer({
    super.key,
    required this.stickers,
    required this.builder,
    required this.onChanged,
    this.baseSize = 96,
    this.removeLabel,
  });

  final List<StickerPlacement> stickers;
  final Widget Function(String stickerId) builder;
  final ValueChanged<List<StickerPlacement>> onChanged;
  final double baseSize;

  /// Screen reader hint for the long-press remove action.
  final String? removeLabel;

  static ValueKey<String> stickerKey(String id) => ValueKey('sticker.$id');

  @override
  State<StickerLayer> createState() => _StickerLayerState();
}

class _StickerLayerState extends State<StickerLayer> {
  StickerPlacement? _start;
  Offset _focal = Offset.zero;

  void _update(StickerPlacement next) => widget.onChanged([
    for (final s in widget.stickers) s.id == next.id ? next : s,
  ]);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight;
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            for (final s in widget.stickers)
              Positioned(
                left: s.x * w - widget.baseSize * s.scale / 2,
                top: s.y * h - widget.baseSize * s.scale / 2,
                width: widget.baseSize * s.scale,
                height: widget.baseSize * s.scale,
                child: Semantics(
                  onLongPressHint: widget.removeLabel,
                  child: GestureDetector(
                    key: StickerLayer.stickerKey(s.id),
                    onScaleStart: (d) {
                      _start = s;
                      _focal = d.focalPoint;
                    },
                    onScaleUpdate: (d) {
                      final st = _start;
                      if (st == null) return;
                      final delta = d.focalPoint - _focal;
                      _update(
                        st.copyWith(
                          x: st.x + delta.dx / w,
                          y: st.y + delta.dy / h,
                          scale: st.scale * d.scale,
                          rotation: d.pointerCount > 1
                              ? snapAngle(st.rotation + d.rotation)
                              : st.rotation,
                        ),
                      );
                    },
                    onScaleEnd: (_) => _start = null,
                    onLongPress: () => widget.onChanged([
                      for (final o in widget.stickers)
                        if (o.id != s.id) o,
                    ]),
                    child: Transform.rotate(
                      angle: s.rotation,
                      child: FittedBox(child: widget.builder(s.stickerId)),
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
