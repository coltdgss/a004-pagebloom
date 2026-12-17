// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import '../../data/db/app_database.dart';
import '../../data/repos/entry_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../entries/entry_card.dart';
import 'trash_service.dart';

/// SCR-19 Trash (FN-01, CR-002/CR-006): deleted pages with days left, Restore,
/// Delete now (confirm MSG-W-05), empty state and the 30-day footer.
class TrashScreen extends StatefulWidget {
  const TrashScreen({super.key, required this.entries, required this.trash});

  final EntryReader entries;
  final TrashService trash;

  static const emptyKey = ValueKey('trash.empty');
  static ValueKey<String> restoreKey(String id) =>
      ValueKey('trash.restore.$id');
  static ValueKey<String> deleteKey(String id) => ValueKey('trash.delete.$id');

  @override
  State<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends State<TrashScreen> {
  late final Stream<List<EntryRow>> _rows = widget.entries.watchTrash();

  @override
  void initState() {
    super.initState();
    widget.trash.purge(); // what-if: purge while open → the list refreshes
  }

  Future<void> _deleteNow(String id) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(l10n.msgW05),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(l10n.dialogCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(l10n.trashDeleteNow),
          ),
        ],
      ),
    );
    if (ok == true) await widget.trash.deleteNow(id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.trashTitle)),
      body: StreamBuilder<List<EntryRow>>(
        stream: _rows,
        builder: (context, snap) {
          final rows = snap.data;
          if (rows == null) return const SizedBox.shrink();
          final footer = Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Text(
              l10n.trashFooter,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          );
          if (rows.isEmpty) {
            return Column(
              children: [
                Expanded(
                  child: Center(
                    child: Text(
                      l10n.trashEmpty,
                      key: TrashScreen.emptyKey,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ),
                footer,
              ],
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            children: [
              for (final e in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: EntryCard(
                    entry: e,
                    footer: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 8,
                        children: [
                          Text(
                            l10n.trashDaysLeft(
                              widget.trash.daysLeft(e.deletedAt!),
                            ),
                            style: theme.textTheme.labelMedium,
                          ),
                          Wrap(
                            spacing: 4,
                            children: [
                              TextButton(
                                key: TrashScreen.restoreKey(e.id),
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                ),
                                onPressed: () => widget.trash.restore(e.id),
                                child: Text(l10n.trashRestore),
                              ),
                              TextButton(
                                key: TrashScreen.deleteKey(e.id),
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                  foregroundColor: theme.colorScheme.error,
                                ),
                                onPressed: () => _deleteNow(e.id),
                                child: Text(l10n.trashDeleteNow),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              footer,
            ],
          );
        },
      ),
    );
  }
}
