// © 2026 G-SS CO.,LTD
// A004-T-010 SCR-07 Layout & frame picker (FN-05, FN-06, CR-008).
import 'package:material_ui/material_ui.dart';

import '../../core/gss/screens/unlock_sheet.dart';
import '../../l10n/gen/app_localizations.dart';
import '../ads/frame_packs.dart';
import '../../theme/brand.dart';
import '../../theme/glyphs.dart';
import 'frames.dart';
import 'page_colours.dart';
import 'template_catalog.dart';
import 'work_layouts.dart';

/// What a page looks like: TBL-01 layout_id (Work), frame_id and colour (Personal).
@immutable
class PageLook {
  const PageLook({this.layoutId, this.frameId, this.colour});
  final String? layoutId;
  final String? frameId;
  final String? colour;

  PageLook withLayout(String? id) =>
      PageLook(layoutId: id, frameId: frameId, colour: colour);
  PageLook withFrame(String? id) =>
      PageLook(layoutId: layoutId, frameId: id, colour: colour);
  PageLook withColour(String? id) =>
      PageLook(layoutId: layoutId, frameId: frameId, colour: id);

  @override
  bool operator ==(Object other) =>
      other is PageLook &&
      other.layoutId == layoutId &&
      other.frameId == frameId &&
      other.colour == colour;

  @override
  int get hashCode => Object.hash(layoutId, frameId, colour);
}

/// EVT-SCR07-01: every tap applies at once through [onApply]; the sheet stays
/// open for more changes and closes by drag, tap outside or the close button.
Future<void> showTemplatePicker(
  BuildContext context, {
  required String mode,
  required PageLook current,
  required ValueChanged<PageLook> onApply,
  FramePacks? packs,
  VoidCallback? onRemoveAds,
  ValueChanged<String>? onUnlocked,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => TemplatePicker(
    mode: mode,
    initial: current,
    onApply: onApply,
    packs: packs,
    onRemoveAds: onRemoveAds,
    onUnlocked: onUnlocked,
  ),
);

class TemplatePicker extends StatefulWidget {
  const TemplatePicker({
    super.key,
    required this.mode,
    required this.initial,
    required this.onApply,
    this.packs,
    this.onRemoveAds,
    this.onUnlocked,
  });

  final String mode;
  final PageLook initial;
  final ValueChanged<PageLook> onApply;

  /// T-024 extra frame packs; null leaves them out of the sheet.
  final FramePacks? packs;

  /// SCR-16 "Remove ads instead" (opens SCR-15); null hides it.
  final VoidCallback? onRemoveAds;

  /// A pack was unlocked by an earned reward (gss_feature_use FN-13).
  final ValueChanged<String>? onUnlocked;

  static const sheetKey = ValueKey('picker.sheet');
  static const closeKey = ValueKey('picker.close');
  static const doneKey = ValueKey('picker.done');
  static const plainKey = ValueKey('picker.frame.none');
  static ValueKey<String> layoutKey(String id) => ValueKey('picker.layout.$id');
  static ValueKey<String> frameKey(String id) => ValueKey('picker.frame.$id');
  static ValueKey<String> colourKey(String id) => ValueKey('picker.colour.$id');

  @override
  State<TemplatePicker> createState() => _TemplatePickerState();
}

class _TemplatePickerState extends State<TemplatePicker> {
  late PageLook _look = widget.initial;

  bool _locked(FrameFamily f) =>
      widget.packs != null && !widget.packs!.isOpen(f);

  /// SCR-16 (STD-SCR-07): value first, then a user-started rewarded ad.
  Future<void> _unlock(FrameFamily f) async {
    final packs = widget.packs!;
    final l = AppLocalizations.of(context);
    final pack = f.pack!;
    if (!packs.canOfferAd) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.msgI04)));
      return;
    }
    final members = [
      for (final m in FrameFamily.values)
        if (m.pack == pack) m,
    ];
    final ok = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => GssUnlockSheet(
        title: l.unlockTitle(l.packDreamy),
        body: l.unlockForFree,
        watchLabel: l.unlockWatch,
        noAdMessage: l.msgI04,
        onWatch: () => packs.watchToUnlock(pack),
        altLabel: widget.onRemoveAds == null ? null : l.unlockRemoveAds,
        onAlt: widget.onRemoveAds,
        preview: Row(
          children: [
            for (final (i, m) in members.indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: ClipRRect(
                  borderRadius: Brand.signature(12),
                  child: AspectRatio(
                    aspectRatio: 3 / 4,
                    child: CustomPaint(painter: FramePainter(m)),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
    if (!mounted || ok != true) return;
    widget.onUnlocked?.call(pack);
    _apply(_look.withFrame(f.id));
  }

  void _apply(PageLook next) {
    if (next == _look) return;
    setState(() => _look = next);
    widget.onApply(next);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final work = widget.mode == 'work';
    final maxH = MediaQuery.sizeOf(context).height * .85;
    return ConstrainedBox(
      key: TemplatePicker.sheetKey,
      constraints: BoxConstraints(maxHeight: maxH),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      work ? l.pickerLayouts : l.pickerFrames,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    key: TemplatePicker.closeKey,
                    tooltip: MaterialLocalizations.of(context)
                        .closeButtonTooltip,
                    icon: const GlyphIcon(GssGlyph.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: work ? _layouts(l) : _frames(l, theme),
              ),
            ),
            // CR-021: an explicit end to the choice. The look is kept with
            // the page only when the page is saved.
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(l.pickerHint, style: theme.textTheme.bodySmall),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    key: TemplatePicker.doneKey,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(88, 48),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l.pickerDone),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// ITEM-SCR07-02: 3 columns; labels wrap at large font sizes (AC FN05-03).
  Widget _layouts(AppLocalizations l) => _Grid(
    columns: 3,
    children: [
      for (final w in WorkLayout.values)
        _Tile(
          key: TemplatePicker.layoutKey(w.id),
          label: layoutName(l, w),
          selected: _look.layoutId == w.id,
          onTap: () => _apply(_look.withLayout(w.id)),
          thumb: AspectRatio(
            aspectRatio: 3 / 4,
            child: ColoredBox(
              color: Colors.white,
              child: FittedBox(
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                child: MediaQuery.withNoTextScaling(
                  child: SizedBox(
                    width: 180,
                    height: 240,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ClipRect(
                        child: OverflowBox(
                          alignment: Alignment.topCenter,
                          maxHeight: double.infinity,
                          child: WorkLayoutView(
                            layout: w,
                            sections: layoutSections(l, w),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );

  /// ITEM-SCR07-03 + ITEM-SCR07-04: 3 columns of families, then page colours.
  /// CR-022: 3 columns so most of the 10 families show without scrolling.
  Widget _frames(AppLocalizations l, ThemeData theme) {
    final colour = colourById(_look.colour);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Grid(
          columns: 3,
          children: [
            _Tile(
              key: TemplatePicker.plainKey,
              label: l.frameNone,
              selected: _look.frameId == null,
              onTap: () => _apply(_look.withFrame(null)),
              thumb: AspectRatio(
                aspectRatio: 3 / 4,
                child: ColoredBox(color: colour?.color ?? Brand.paper),
              ),
            ),
            for (final f in FrameFamily.values)
              if (f.pack == null || widget.packs != null)
                _Tile(
                  key: TemplatePicker.frameKey(f.id),
                  label: frameName(l, f),
                  semanticsLabel: _locked(f)
                      ? l.frameLocked(frameName(l, f))
                      : null,
                  locked: _locked(f),
                  selected: _look.frameId == f.id,
                  onTap: () =>
                      _locked(f) ? _unlock(f) : _apply(_look.withFrame(f.id)),
                  thumb: AspectRatio(
                    aspectRatio: 3 / 4,
                    child: CustomPaint(
                      painter: FramePainter(f, base: colour?.color),
                    ),
                  ),
                ),
          ],
        ),
        const SizedBox(height: 20),
        Text(l.pickerColours, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in PageColour.values)
              _Swatch(
                key: TemplatePicker.colourKey(c.id),
                colour: c,
                label: colourName(l, c),
                selected: _look.colour == c.id,
                onTap: () => _apply(
                  _look.withColour(_look.colour == c.id ? null : c.id),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Fixed columns, free height: a tile grows with its label instead of clipping.
class _Grid extends StatelessWidget {
  const _Grid({required this.columns, required this.children});
  final int columns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      const gap = 12.0;
      final w = (c.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final child in children) SizedBox(width: w, child: child),
        ],
      );
    },
  );
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.thumb,
    this.locked = false,
    this.semanticsLabel,
  });

  final bool locked;
  final String? semanticsLabel;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget thumb;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: semanticsLabel ?? label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: Brand.signature(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: Brand.signature(14),
                  border: Border.all(
                    color: selected ? Brand.violet : Brand.line,
                    width: selected ? 3 : 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: Brand.signature(14),
                  child: locked
                      ? Stack(
                          children: [
                            Opacity(opacity: .55, child: thumb),
                            Positioned(
                              right: 6,
                              top: 6,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surface,
                                  shape: BoxShape.circle,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: IconTheme(
                                    data: IconThemeData(
                                      color: theme.colorScheme.onSurface,
                                    ),
                                    child: const GlyphIcon(
                                      GssGlyph.lock,
                                      size: 16,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : thumb,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ITEM-SCR07-04: 48 dp swatch with its name under it (page colours are never
/// shown by colour alone).
class _Swatch extends StatelessWidget {
  const _Swatch({
    super.key,
    required this.colour,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final PageColour colour;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 64, minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colour.color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? Brand.violet : Brand.mute,
                    width: selected ? 3 : 1,
                  ),
                ),
                child: selected
                    ? Center(
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: colour.onColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      )
                    : null,
              ),
              const SizedBox(height: 4),
              Text(label, style: Theme.of(context).textTheme.labelMedium),
            ],
          ),
        ),
      ),
    ),
  );
}
