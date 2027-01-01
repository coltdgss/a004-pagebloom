// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import 'glyphs.dart';
import 'motion.dart';

/// A004-CR-048 rev 3 (UI pick P-1IQY, KB `nav/thanh-tab-co-khuyet`, motion 2):
/// the tab bar has a notch under the chosen tab and that tab's icon rises in
/// a round button inside it. Tapping another tab slides the notch there.
/// The slide is one short move per tap (no continuous motion), and jumps
/// when the person asked for less motion.
class NotchedNav extends StatelessWidget {
  const NotchedNav({
    super.key,
    required this.selected,
    required this.onSelect,
    required this.items,
    this.height = 64,
  });

  final int selected;
  final ValueChanged<int> onSelect;
  final List<({GssGlyph glyph, String label})> items;

  /// Height of the bar itself; the round button rises 22 dp above it.
  final double height;

  static const rise = 22.0;
  static const bubble = 52.0;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final d = Motion.of(context, const Duration(milliseconds: 320));
    return SizedBox(
      height: height + rise,
      child: LayoutBuilder(
        builder: (context, c) {
          final slot = c.maxWidth / items.length;
          return TweenAnimationBuilder<double>(
            tween: Tween(end: slot * selected + slot / 2),
            duration: d,
            curve: Curves.easeOutBack,
            builder: (context, x, _) => Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  top: rise,
                  child: CustomPaint(
                    painter: _NotchPainter(
                      x: x,
                      color: s.surfaceContainer,
                      shadow: Colors.black.withValues(alpha: .14),
                    ),
                  ),
                ),
                // The chosen tab's icon, risen in its circle.
                Positioned(
                  left: x - bubble / 2,
                  top: rise - bubble / 2 + 6,
                  child: Container(
                    width: bubble,
                    height: bubble,
                    decoration: BoxDecoration(
                      color: s.primary,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: s.primary.withValues(alpha: .4),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: IconTheme(
                      data: IconThemeData(color: s.onPrimary),
                      child: AnimatedSwitcher(
                        duration: d,
                        transitionBuilder: (child, a) =>
                            ScaleTransition(scale: a, child: child),
                        child: GlyphIcon(
                          items[selected].glyph,
                          key: ValueKey(selected),
                          filled: true,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  top: rise,
                  child: Row(
                    children: [
                      for (var i = 0; i < items.length; i++)
                        Expanded(
                          child: Semantics(
                            button: true,
                            selected: i == selected,
                            label: items[i].label,
                            excludeSemantics: true,
                            child: InkResponse(
                              onTap: () => onSelect(i),
                              radius: 32,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  AnimatedOpacity(
                                    duration: d,
                                    opacity: i == selected ? 0 : 1,
                                    child: IconTheme(
                                      data: IconThemeData(
                                        color: s.onSurfaceVariant,
                                      ),
                                      child: GlyphIcon(items[i].glyph),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    items[i].label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: i == selected
                                          ? s.primary
                                          : s.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// The bar with a smooth dip centred on [x] (same curve as the KB path).
class _NotchPainter extends CustomPainter {
  _NotchPainter({required this.x, required this.color, required this.shadow});
  final double x;
  final Color color;
  final Color shadow;

  @override
  void paint(Canvas canvas, Size size) {
    const r = 16.0;
    final w = size.width;
    final h = size.height;
    final p = Path()
      ..moveTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(x - 44, 0)
      ..cubicTo(x - 28, 0, x - 30, 34, x, 34)
      ..cubicTo(x + 30, 34, x + 28, 0, x + 44, 0)
      ..lineTo(w - r, 0)
      ..quadraticBezierTo(w, 0, w, r)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawShadow(p, shadow, 6, false);
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_NotchPainter old) =>
      old.x != x || old.color != color || old.shadow != shadow;
}
