// © 2026 G-SS CO.,LTD
// A004-CR-050 (Owner comment 22/12: 10 to 20 colours for each pen and the
// highlighter): one colour button opens a grid of all 16 colours.
import 'package:material_ui/material_ui.dart';

import '../../data/ink.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import 'ink_canvas.dart' show inkColour, inkPenName;

/// A swatch of [pen]: a dot for a pen, a soft bar for the highlighter.
class InkSwatch extends StatelessWidget {
  const InkSwatch({
    super.key,
    required this.pen,
    required this.ink,
    this.highlighter = false,
    this.selected = false,
    this.size = 22,
  });

  final InkPen pen;
  final Color ink;
  final bool highlighter;
  final bool selected;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = inkColour(pen, ink);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: highlighter ? c.withValues(alpha: .45) : c,
        borderRadius: BorderRadius.circular(highlighter ? 6 : size),
        border: Border.all(
          color: selected ? Brand.violet : Brand.line,
          width: selected ? 3 : 1,
        ),
      ),
    );
  }
}

/// Opens the colour grid; returns the chosen colour, or null.
Future<InkPen?> showInkPalette(
  BuildContext context, {
  required InkPen current,
  required Color ink,
  bool highlighter = false,
}) {
  return showModalBottomSheet<InkPen>(
    context: context,
    showDragHandle: true,
    builder: (c) => InkPalette(
      current: current,
      ink: ink,
      highlighter: highlighter,
      onPick: (p) => Navigator.pop(c, p),
    ),
  );
}

class InkPalette extends StatelessWidget {
  const InkPalette({
    super.key,
    required this.current,
    required this.ink,
    required this.onPick,
    this.highlighter = false,
  });

  final InkPen current;
  final Color ink;
  final bool highlighter;
  final ValueChanged<InkPen> onPick;

  static ValueKey<String> swatchKey(InkPen p) =>
      ValueKey('ink.palette.${p.name}');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.penColour,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, c) {
                // Eight a row on a phone, never under 48 dp a target.
                final perRow = (c.maxWidth / 48).floor().clamp(4, 8);
                final cell = c.maxWidth / perRow;
                return Wrap(
                  children: [
                    for (final p in InkPen.values)
                      Semantics(
                        button: true,
                        selected: p == current,
                        label: inkPenName(l10n, p),
                        excludeSemantics: true,
                        child: InkResponse(
                          key: swatchKey(p),
                          onTap: () => onPick(p),
                          radius: 24,
                          child: SizedBox(
                            width: cell,
                            height: 52,
                            child: Center(
                              child: InkSwatch(
                                pen: p,
                                ink: ink,
                                highlighter: highlighter,
                                selected: p == current,
                                size: 30,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            Text(
              l10n.penShapeHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The colour button's face: the current colour inside a rainbow ring, so
/// it reads as "more colours here".
class InkColourDot extends StatelessWidget {
  const InkColourDot({
    super.key,
    required this.pen,
    required this.ink,
    this.highlighter = false,
  });

  final InkPen pen;
  final Color ink;
  final bool highlighter;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: SweepGradient(
          colors: [
            for (final p in const [
              InkPen.red,
              InkPen.orange,
              InkPen.yellow,
              InkPen.green,
              InkPen.sky,
              InkPen.blue,
              InkPen.violet,
              InkPen.pink,
              InkPen.red,
            ])
              inkColour(p, ink),
          ],
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Theme.of(context).colorScheme.surface,
        ),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: highlighter
                ? inkColour(pen, ink).withValues(alpha: .45)
                : inkColour(pen, ink),
          ),
        ),
      ),
    );
  }
}
