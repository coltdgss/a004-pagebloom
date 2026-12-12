// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import '../../data/db/app_database.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import '../insights/mood.dart';

/// Page card shared by Today (ITEM-SCR05-05) and History (ITEM-SCR10-04):
/// time, mood chip (colour + word, RULE-01), first line. TalkBack reads
/// 'mood, time, first line'.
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
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: Brand.signature(16)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: onTap != null,
            label: [word, time, if (firstLine.isNotEmpty) firstLine].join(', '),
            excludeSemantics: true,
            child: InkWell(
              key: cardKey(entry.id),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(16),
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
                              Text(word, style: theme.textTheme.labelLarge),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Text(time, style: theme.textTheme.labelMedium),
                      ],
                    ),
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
            ),
          ),
          ?footer,
        ],
      ),
    );
  }
}
