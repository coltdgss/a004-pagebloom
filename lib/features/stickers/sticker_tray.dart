// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import '../../core/gss/stickers/sticker_shop.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/glyphs.dart';
import '../styles/paper_stickers.dart';
import 'sticker_picker.dart';

/// CR-038 (ITEM-SCR06-35): a tray of stickers docked under the writing page,
/// as in diary3d/dan-sticker-va-bang-washi. Drag one up onto the page to put
/// it where the finger lets go; tap one to add it below the words. A placed
/// sticker dragged back onto the tray is put away (removed from the page).
/// "All" opens the full sticker sheet (packs, unlocks, words).
class StickerTray extends StatelessWidget {
  const StickerTray({
    super.key,
    required this.shop,
    required this.onAdd,
    required this.onAll,
    required this.onClose,
    this.onDragging,
    this.hot = false,
  });

  final StickerShop shop;

  /// Tap on a tile: add that sticker below the words.
  final ValueChanged<String> onAdd;
  final VoidCallback onAll;
  final VoidCallback onClose;

  /// True while a tile is being dragged up to the page.
  final ValueChanged<bool>? onDragging;

  /// A placed sticker is over the tray: letting go puts it away.
  final bool hot;

  static const trayKey = ValueKey('stickers.tray');
  static const allKey = ValueKey('stickers.tray.all');
  static const closeKey = ValueKey('stickers.tray.close');
  static ValueKey<String> tileKey(String id) => ValueKey('stickers.tray.$id');

  static const tile = 64.0;

  /// Owned character stickers first, then the free washi and paper bits.
  List<String> get ids => [
    for (final p in shop.catalog.packs)
      for (final id in p.stickerIds)
        if (shop.wallet.owns(id)) id,
    for (final p in PaperSticker.values)
      if (p.isWeather) p.stickerId,
    for (final p in PaperSticker.values)
      if (!p.isWeather) p.stickerId,
  ];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Container(
      key: trayKey,
      height: 96,
      margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      decoration: BoxDecoration(
        color: hot
            ? theme.colorScheme.primaryContainer
            : const Color(0xFFFBF7EF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x1F000000)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        children: [
          Row(
            children: [
              const SizedBox(width: 4),
              Semantics(
                button: true,
                label: l.stickerTrayAll,
                excludeSemantics: true,
                child: InkWell(
                  key: allKey,
                  borderRadius: BorderRadius.circular(16),
                  onTap: onAll,
                  child: SizedBox(
                    width: 56,
                    height: 80,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const GlyphIcon(GssGlyph.sticker, size: 24),
                        const SizedBox(height: 4),
                        Text(
                          l.stickerTrayAll,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: const Color(0xFF3B3355),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  children: [
                    for (final id in ids)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Draggable<String>(
                          key: tileKey(id),
                          data: id,
                          // Up drags the sticker; sideways scrolls the tray.
                          affinity: Axis.vertical,
                          dragAnchorStrategy: pointerDragAnchorStrategy,
                          onDragStarted: () => onDragging?.call(true),
                          onDragEnd: (_) => onDragging?.call(false),
                          feedback: Transform.translate(
                            offset: const Offset(-48, -48),
                            child: SizedBox.square(
                              dimension: 96,
                              child: DecoratedBox(
                                decoration: const BoxDecoration(
                                  boxShadow: [
                                    BoxShadow(
                                      color: Color(0x33000000),
                                      blurRadius: 14,
                                      offset: Offset(4, 9),
                                    ),
                                  ],
                                  shape: BoxShape.circle,
                                ),
                                child: FittedBox(child: stickerArt(id)),
                              ),
                            ),
                          ),
                          childWhenDragging: Opacity(
                            opacity: .35,
                            child: _Tile(id: id),
                          ),
                          child: Semantics(
                            button: true,
                            label: stickerName(l, id),
                            excludeSemantics: true,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => onAdd(id),
                              child: _Tile(id: id),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                key: closeKey,
                tooltip: l.stickerTrayClose,
                onPressed: onClose,
                icon: const GlyphIcon(GssGlyph.close, size: 20),
              ),
            ],
          ),
          if (hot)
            Positioned.fill(
              child: IgnorePointer(
                child: Center(
                  child: Text(
                    l.stickerTrayPutAway,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.id});
  final String id;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: StickerTray.tile,
    height: 80,
    child: Center(
      child: SizedBox.square(
        dimension: 56,
        child: FittedBox(child: stickerArt(id)),
      ),
    ),
  );
}
