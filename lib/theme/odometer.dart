// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import 'motion.dart';

/// A004-CR-030: a number whose digits roll to the new value (98_UIUX
/// "odometer"), so a change in the stats is seen, not just replaced. Digits
/// use tabular figures so the width does not jump. Screen readers get the
/// plain text; with animations off the number just changes.
class Odometer extends StatelessWidget {
  const Odometer({super.key, required this.text, this.style});

  /// The formatted number (from NumberFormat); non-digits are drawn as they are.
  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final base = (style ?? DefaultTextStyle.of(context).style).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final d = Motion.of(context, Motion.count);
    final chars = text.characters.toList();
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < chars.length; i++)
            _Digit(
              // Keyed from the right so a new leading digit does not make the
              // others roll.
              key: ValueKey(chars.length - i),
              char: chars[i],
              style: base,
              duration: d,
            ),
        ],
      ),
    );
  }
}

class _Digit extends StatelessWidget {
  const _Digit({
    super.key,
    required this.char,
    required this.style,
    required this.duration,
  });
  final String char;
  final TextStyle style;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final digit = int.tryParse(char);
    if (digit == null) return Text(char, style: style);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: digit.toDouble()),
      duration: duration,
      curve: Motion.enter,
      builder: (context, v, _) {
        final h = (style.fontSize ?? 14) * (style.height ?? 1.25);
        final low = v.floor();
        final t = v - low;
        return SizedBox(
          height: h,
          child: ClipRect(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Transform.translate(
                  offset: Offset(0, -t * h),
                  child: Text((low % 10).toString(), style: style),
                ),
                if (t > 0)
                  Transform.translate(
                    offset: Offset(0, (1 - t) * h),
                    child: Text(((low + 1) % 10).toString(), style: style),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
