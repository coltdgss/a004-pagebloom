// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import '../../data/db/app_database.dart';
import '../../data/page_blocks.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import '../insights/mood.dart';
import '../stickers/sticker_picker.dart' show stickerArt;
import '../templates/frames.dart';
import '../templates/template_catalog.dart';

/// Page card shared by Today (ITEM-SCR05-05) and History (ITEM-SCR10-04):
/// time, mood chip (colour + word, RULE-01), first line. TalkBack reads
/// 'mood, time, first line'. A Personal page with a frame, page colour or
/// stickers also shows a small picture of its page on the right, so the
/// look chosen in the editor is visible in the list (decorative, not read).
class EntryCard extends StatelessWidget {
  const EntryCard({super.key, required this.entry, this.onTap, this.footer});
  final EntryRow entry;

  /// Null for a card that only shows the page (Trash).
  final VoidCallback? onTap;

  /// Extra row under the text (Trash: days left and actions).
  final Widget? footer;

  static ValueKey<String> cardKey(String id) => ValueKey('entry.card.$id');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final word = moodWord(AppLocalizations.of(context), entry.mode, entry.mood);
    final time = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(entry.createdAt.toLocal()));
    final firstLine = entry.body.split('\n').first.trim();
    final colour = Brand.mood(entry.mood);
    // CR-030: a near and a far shadow lift the card like a sheet of paper.
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: Brand.signature(16),
        boxShadow: Brand.pageShadow(theme.brightness == Brightness.dark),
      ),
      child: Material(
        color: theme.colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: Brand.signature(16)),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              button: onTap != null,
              label: [
                word,
                time,
                ?entry.title,
                if (firstLine.isNotEmpty) firstLine,
              ].join(', '),
              excludeSemantics: true,
              child: InkWell(
                key: cardKey(entry.id),
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colour.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: colour),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 10,
                                        height: 10,
                                        decoration: BoxDecoration(
                                          color: colour,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        word,
                                        style: theme.textTheme.labelLarge,
                                      ),
                                    ],
                                  ),
                                ),
                                const Spacer(),
                                Text(time, style: theme.textTheme.labelMedium),
                              ],
                            ),
                            // CR-029: the page title above the first line.
                            if (entry.title case final title?) ...[
                              const SizedBox(height: 10),
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                            if (firstLine.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Text(
                                firstLine,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyLarge,
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (_PageThumb.of(entry) case final thumb?) ...[
                        const SizedBox(width: 12),
                        thumb,
                      ],
                    ],
                  ),
                ),
              ),
            ),
            ?footer,
          ],
        ),
      ),
    );
  }
}

/// Small picture of a Personal page: its frame or colour and first sticker.
class _PageThumb extends StatelessWidget {
  const _PageThumb(this.frame, this.colour, this.sticker);
  final FrameFamily? frame;
  final Color? colour;
  final String? sticker;

  static const size = Size(48, 64);

  static _PageThumb? of(EntryRow e) {
    if (e.mode == 'work') return null;
    final frame = frameById(e.frameId);
    final colour = colourById(e.colour)?.color;
    // CR-043: a free photo is not a sticker; the thumb shows stickers only.
    final stickers = [
      for (final s in StickerPlacement.decode(e.stickerJson))
        if (!s.stickerId.startsWith('photo:')) s,
    ];
    if (frame == null && colour == null && stickers.isEmpty) return null;
    return _PageThumb(
      frame,
      colour,
      stickers.isEmpty ? null : stickers.first.stickerId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final f = frame;
    return ExcludeSemantics(
      child: ClipRRect(
        key: const ValueKey('entry.thumb'),
        borderRadius: BorderRadius.circular(8),
        child: SizedBox.fromSize(
          size: size,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (f != null)
                CustomPaint(painter: FramePainter(f, base: colour))
              else
                ColoredBox(color: colour ?? Brand.paper),
              if (sticker case final id?)
                Align(
                  alignment: const Alignment(0, .35),
                  child: stickerArt(id, size: 30),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
