// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import 'brand.dart';
import 'motion.dart';

/// A004-CR-033 (proposal, direction B "Pop 3D"): the building blocks of the
/// new look for a young audience. Bold headline type, thick tactile blocks
/// with a hard offset shadow, glossy 3D mood orbs, one dark main button.
/// Reasons (10W5H) are in the CR; every block keeps text at 4.5:1 and a 48 dp
/// touch target.
abstract final class Pop {
  static const display = 'PagebloomDisplay';

  /// Outline and hard shadow colour of blocks.
  static const ink = Color(0xFF16112B);
  static const sun = Color(0xFFFFE66B);

  static const stroke = 2.5;
  static const lift = 6.0;

  /// Big greeting / hero headline (36–44 on phones).
  static TextStyle headline(Color color, {double size = 40}) => TextStyle(
    fontFamily: display,
    fontWeight: FontWeight.w800,
    fontSize: size,
    height: .98,
    letterSpacing: -1,
    color: color,
  );

  /// Card titles and prompts.
  static TextStyle title(Color color, {double size = 22}) => TextStyle(
    fontFamily: display,
    fontWeight: FontWeight.w800,
    fontSize: size,
    height: 1.08,
    letterSpacing: -.4,
    color: color,
  );

  /// Small capital label above a block ("TODAY'S PROMPT").
  static TextStyle kicker(Color color) => TextStyle(
    fontFamily: Brand.fontFamily,
    fontWeight: FontWeight.w800,
    fontSize: 12,
    letterSpacing: 1.2,
    color: color,
  );
}

/// A thick block: fill, ink outline, hard shadow below. Pressed, it sinks
/// into its shadow (tactile feedback without sound).
class PopCard extends StatefulWidget {
  const PopCard({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.padding = const EdgeInsets.all(18),
    this.radius = 26,
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  State<PopCard> createState() => _PopCardState();
}

class _PopCardState extends State<PopCard> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final sink = _down ? Pop.lift - 2 : 0.0;
    final card = AnimatedContainer(
      duration: Motion.of(context, Motion.quick),
      curve: Motion.enter,
      transform: Matrix4.translationValues(0, sink, 0),
      decoration: BoxDecoration(
        color: widget.color,
        borderRadius: Brand.signature(widget.radius),
        border: Border.all(color: Pop.ink, width: Pop.stroke),
        boxShadow: [
          BoxShadow(color: Pop.ink, offset: Offset(0, Pop.lift - sink)),
        ],
      ),
      padding: widget.padding,
      child: widget.child,
    );
    if (widget.onTap == null) return card;
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap,
        child: card,
      ),
    );
  }
}

/// The one main action of a screen: dark, 54 dp, a sun dot as a signature.
class PopButton extends StatelessWidget {
  const PopButton({super.key, required this.label, required this.onPressed});
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: Material(
        color: Pop.ink,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onPressed,
          child: SizedBox(
            height: 54,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 20,
                  height: 20,
                  decoration: const BoxDecoration(
                    color: Pop.sun,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A glossy 3D mood orb. Selected: an ink ring and a little bounce. The mood
/// is never colour alone: the caller gives the label (screen readers) and the
/// screen shows the word under or beside it (AC FN06-03).
class MoodOrb extends StatelessWidget {
  const MoodOrb({
    super.key,
    required this.level,
    required this.label,
    this.selected = false,
    this.size = 56,
    this.onTap,
  });

  final int level;
  final String label;
  final bool selected;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final orb = AnimatedScale(
      scale: selected ? 1.08 : 1,
      duration: Motion.of(context, Motion.quick),
      curve: Curves.easeOutBack,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _OrbPainter(Brand.mood(level), selected)),
      ),
    );
    return Semantics(
      button: onTap != null,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(2), child: orb),
      ),
    );
  }
}

class _OrbPainter extends CustomPainter {
  _OrbPainter(this.color, this.selected);
  final Color color;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - (selected ? 5 : 2);
    // Soft drop shadow under the orb.
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(0, r * .92),
        width: r * 1.5,
        height: r * .35,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: .18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.35, -.4),
          radius: 1,
          colors: [
            Color.lerp(color, Colors.white, .55)!,
            color,
            Color.lerp(color, Colors.black, .28)!,
          ],
          stops: const [0, .5, 1],
        ).createShader(rect),
    );
    // Specular highlight.
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(-r * .32, -r * .42),
        width: r * .62,
        height: r * .36,
      ),
      Paint()..color = Colors.white.withValues(alpha: .75),
    );
    if (selected) {
      canvas.drawCircle(
        c,
        r + 3.5,
        Paint()
          ..color = Pop.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
  }

  @override
  bool shouldRepaint(_OrbPainter old) =>
      old.color != color || old.selected != selected;
}
