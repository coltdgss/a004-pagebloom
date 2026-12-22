// © 2026 G-SS CO.,LTD
// A004-CR-023 phase B: ITEM-SCR06-20 pen bar. Replaces the tools while pen
// mode is on: tools with visible labels in one row, pen colour and width in
// a second row, plus Delete (with a lasso selection) and the zoom chip.
import 'package:material_ui/material_ui.dart';

import '../../data/ink.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import '../../theme/glyphs.dart';
import '../ink/ink_canvas.dart' show inkPenName, inkWidth;
import '../ink/ink_palette.dart';
import '../ink/page_pen_layer.dart';

class PenBar extends StatelessWidget {
  const PenBar({
    super.key,
    required this.tool,
    required this.eraseArea,
    required this.colour,
    required this.width,
    required this.ink,
    required this.hasSelection,
    required this.zoom,
    required this.onTool,
    required this.onColour,
    required this.onWidth,
    required this.onDelete,
    required this.onResetZoom,
    required this.onDone,
  });

  final PenTool tool;
  final bool eraseArea;
  final InkPen colour;
  final InkWidth width;
  final Color ink;
  final bool hasSelection;
  final double zoom;
  final ValueChanged<PenTool> onTool;
  final ValueChanged<InkPen> onColour;
  final ValueChanged<InkWidth> onWidth;
  final VoidCallback onDelete;
  final VoidCallback onResetZoom;
  final VoidCallback onDone;

  static ValueKey<String> toolKey(String name) => ValueKey('pen.tool.$name');
  static const undoKey = ValueKey('pen.undo');
  static const redoKey = ValueKey('pen.redo');
  static const doneKey = ValueKey('pen.done');
  static const deleteKey = ValueKey('pen.delete');
  static const zoomKey = ValueKey('pen.zoom');
  static const colourKey = ValueKey('pen.colour');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final erasing = tool == PenTool.eraseStroke || tool == PenTool.eraseArea;
    final widthNames = {
      InkWidth.thin: l10n.inkThin,
      InkWidth.medium: l10n.inkMedium,
      InkWidth.thick: l10n.inkThick,
    };
    final drawing = tool == PenTool.pen || tool == PenTool.highlighter;
    return Material(
      color: theme.colorScheme.surfaceContainer,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                if (hasSelection)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Center(
                      child: TextButton(
                        key: deleteKey,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(64, 48),
                        ),
                        onPressed: onDelete,
                        child: Text(l10n.penDelete),
                      ),
                    ),
                  ),
                if (zoom > 1.01)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Center(
                      child: ActionChip(
                        key: zoomKey,
                        label: Text(l10n.penZoom((zoom * 100).round())),
                        onPressed: onResetZoom,
                      ),
                    ),
                  ),
                if (drawing) ...[
                  // CR-050: one button opens all 16 colours; the pen and
                  // the highlighter each keep their own.
                  _Choice(
                    key: colourKey,
                    label: l10n.penColourNow(inkPenName(l10n, colour)),
                    selected: false,
                    onTap: () async {
                      final p = await showInkPalette(
                        context,
                        current: colour,
                        ink: ink,
                        highlighter: tool == PenTool.highlighter,
                      );
                      if (p != null) onColour(p);
                    },
                    child: InkColourDot(
                      pen: colour,
                      ink: ink,
                      highlighter: tool == PenTool.highlighter,
                    ),
                  ),
                  for (final w in InkWidth.values)
                    _Choice(
                      key: ValueKey('pen.width.${w.name}'),
                      label: widthNames[w]!,
                      selected: width == w,
                      onTap: () => onWidth(w),
                      child: Container(
                        width: 22,
                        height: inkWidth(w) + 1,
                        decoration: BoxDecoration(
                          color: width == w ? Brand.violet : ink,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
          // Five tools share the width, Done always in view; taller with
          // large text: labels wrap, never cut (ITEM-SCR06-08).
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ToolSlot(
                key: toolKey('pen'),
                glyph: GssGlyph.edit,
                label: l10n.penTool,
                selected: tool == PenTool.pen,
                onTap: () => onTool(PenTool.pen),
              ),
              _ToolSlot(
                key: toolKey('highlighter'),
                glyph: GssGlyph.marker,
                label: l10n.penHighlighter,
                selected: tool == PenTool.highlighter,
                onTap: () => onTool(PenTool.highlighter),
              ),
              _ToolSlot(
                key: toolKey('eraser'),
                glyph: GssGlyph.eraser,
                label: erasing
                    ? (eraseArea ? l10n.penEraserArea : l10n.penEraserStrokes)
                    : l10n.penEraser,
                semanticsLabel:
                    '${l10n.penEraser}, '
                    '${eraseArea ? l10n.penEraserArea : l10n.penEraserStrokes}',
                selected: erasing,
                onTap: () => onTool(PenTool.eraseStroke),
              ),
              _ToolSlot(
                key: toolKey('lasso'),
                glyph: GssGlyph.lasso,
                label: l10n.penSelect,
                selected: tool == PenTool.lasso,
                onTap: () => onTool(PenTool.lasso),
              ),
              _ToolSlot(
                key: doneKey,
                glyph: GssGlyph.close,
                label: l10n.penDone,
                onTap: onDone,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.child,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    excludeSemantics: true,
    child: InkResponse(
      onTap: onTap,
      radius: 24,
      child: SizedBox.square(dimension: 48, child: Center(child: child)),
    ),
  );
}

/// 64 dp wide, icon + visible label (labels are never hidden, as in the
/// main tools, ITEM-SCR06-08).
class _Tool extends StatelessWidget {
  const _Tool({
    required this.glyph,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.semanticsLabel,
  });
  final GssGlyph glyph;
  final String label;
  final String? semanticsLabel;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colour = onTap == null
        ? theme.colorScheme.onSurface.withValues(alpha: .38)
        : selected
        ? Brand.violet
        : theme.colorScheme.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      label: semanticsLabel ?? label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: IconTheme.merge(
            data: IconThemeData(color: colour),
            child: DefaultTextStyle.merge(
              style: theme.textTheme.labelSmall?.copyWith(
                color: colour,
                fontWeight: selected ? FontWeight.w700 : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GlyphIcon(glyph, filled: selected),
                  const SizedBox(height: 2),
                  Text(label, textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolSlot extends StatelessWidget {
  const _ToolSlot({
    super.key,
    required this.glyph,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.semanticsLabel,
  });
  final GssGlyph glyph;
  final String label;
  final String? semanticsLabel;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: _Tool(
      glyph: glyph,
      label: label,
      semanticsLabel: semanticsLabel,
      selected: selected,
      onTap: onTap,
    ),
  );
}
