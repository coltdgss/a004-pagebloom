// © 2026 G-SS CO.,LTD
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';

/// ITEM-SCR06-09 photo slots: up to six photos laid out as one collage whose
/// shape follows the count (1 wide, 2 side by side, 3 one big and two small,
/// 4 a square grid, 5 two over three, 6 three over three). Used by the editor
/// and Page view so a page looks the same in both.
class PhotoGrid extends StatelessWidget {
  const PhotoGrid({
    super.key,
    required this.photos,
    this.onTap,
    this.captions = const [],
  });

  /// A small label per slot, e.g. "Scan · Dec 12" on a scanned page (FN-03);
  /// shorter than [photos] or null entries mean no label.
  final List<String?> captions;

  /// Picture bytes in page order; null shows an empty slot (a photo that
  /// could not be read).
  final List<Uint8List?> photos;

  /// Tap on slot i (editor: replace or remove); null in Page view.
  final void Function(int index)? onTap;

  static const gap = 6.0;
  static ValueKey<String> slotKey(int i) => ValueKey('photo.slot.$i');

  /// Rows of slot indexes and the height of each row as a share of the width.
  static List<(List<int>, double)> rowsFor(int n) => switch (n) {
    1 => [
      ([0], .75),
    ],
    2 => [
      ([0, 1], .5),
    ],
    4 => [
      ([0, 1], .5),
      ([2, 3], .5),
    ],
    5 => [
      ([0, 1], .5),
      ([2, 3, 4], 1 / 3),
    ],
    6 => [
      ([0, 1, 2], 1 / 3),
      ([3, 4, 5], 1 / 3),
    ],
    _ => const [],
  };

  @override
  Widget build(BuildContext context) {
    final n = photos.length;
    if (n == 0) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        if (n == 3) {
          // One big photo on the left, two stacked on the right.
          final h = w * 2 / 3;
          final small = (h - gap) / 2;
          return SizedBox(
            height: h,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 2, child: _slot(context, 0)),
                const SizedBox(width: gap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(height: small, child: _slot(context, 1)),
                      const SizedBox(height: gap),
                      SizedBox(height: small, child: _slot(context, 2)),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
        final rows = rowsFor(n.clamp(1, 6));
        return Column(
          children: [
            for (final (r, (slots, share)) in rows.indexed) ...[
              if (r > 0) const SizedBox(height: gap),
              SizedBox(
                height: w * share,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (k, i) in slots.indexed) ...[
                      if (k > 0) const SizedBox(width: gap),
                      Expanded(child: _slot(context, i)),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _slot(BuildContext context, int i) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final bytes = photos[i];
    final picture = ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: bytes == null
          ? ColoredBox(color: scheme.surfaceContainerHighest)
          : Image.memory(
              bytes,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              excludeFromSemantics: true,
            ),
    );
    final caption = i < captions.length ? captions[i] : null;
    final label = caption == null
        ? l10n.photoLabel(i + 1, photos.length)
        : '${l10n.photoLabel(i + 1, photos.length)}, $caption';
    final shown = caption == null
        ? picture
        : Stack(
            fit: StackFit.expand,
            children: [
              picture,
              Positioned(
                left: 6,
                bottom: 6,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.surface.withValues(alpha: .9),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    child: Text(
                      caption,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                ),
              ),
            ],
          );
    if (onTap == null) {
      return Semantics(
        key: slotKey(i),
        image: true,
        label: label,
        excludeSemantics: true,
        child: shown,
      );
    }
    return Semantics(
      key: slotKey(i),
      button: true,
      label: label,
      hint: l10n.photoEditHint,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onTap!(i),
        onLongPress: () => onTap!(i),
        child: shown,
      ),
    );
  }
}
