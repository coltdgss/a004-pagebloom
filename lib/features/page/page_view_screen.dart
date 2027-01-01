// © 2026 G-SS CO.,LTD
// A004-T-014 SCR-09 Page view (FN-07, FN-01).
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/gss/analytics.dart';
import '../../data/media/media_store.dart';
import '../../data/repos/branch_repository.dart';
import '../../data/repos/entry_repository.dart';
import '../../data/repos/settings_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/glyphs.dart';
import '../export/export_service.dart';
import '../export/share_preview.dart';
import '../insights/feature_use.dart';
import '../insights/streak.dart';
import '../tree/branch_dialogs.dart';
import 'page_render.dart';

class PageViewScreen extends StatefulWidget {
  const PageViewScreen({
    super.key,
    required this.entryId,
    required this.reader,
    required this.writer,
    required this.settings,
    required this.analytics,
    required this.exporter,
    required this.share,
    required this.onEdit,
    this.media,
    this.onShared,
    this.branches,
    this.clock = DateTime.now,
  });

  final String entryId;
  final EntryReader reader;
  final EntryWriter writer;
  final SettingsRepository settings;
  final GssAnalytics analytics;
  final ExportService exporter;
  final SharePort share;
  final MediaStore? media;

  /// EVT-SCR09-03 → SCR-06; completes when the editor closes.
  final Future<void> Function(String id) onEdit;

  /// EVT-SCR09-04: a share target was picked; AD-03 is checked here (T-024).
  final void Function(int mood)? onShared;

  /// EVT-SCR09-05 Move to branch (FN-27); the button shows only when set.
  final BranchRepository? branches;
  final DateTime Function() clock;

  static const titleKey = ValueKey('page.title');
  static const shareKey = ValueKey('page.share');
  static const editKey = ValueKey('page.edit');
  static const trashKey = ValueKey('page.trash');
  static const moveKey = ValueKey('page.moveToBranch');

  @override
  State<PageViewScreen> createState() => _PageViewScreenState();
}

class _PageViewScreenState extends State<PageViewScreen> {
  PageData? _page;
  bool _gone = false;
  bool _leaving = false;
  StreamSubscription<Object?>? _watch;

  @override
  void initState() {
    super.initState();
    _load();
    // Deleted elsewhere (another screen or a restore) → MSG-E-14 and back.
    _watch = widget.reader.watchLive().listen((_) => _load());
  }

  @override
  void dispose() {
    _watch?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final p = await PageData.load(
      widget.reader,
      widget.entryId,
      media: widget.media,
    );
    if (!mounted || _leaving) return;
    if (p == null) {
      if (_gone) return;
      _gone = true;
      _leaving = true;
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.msgE14)));
      Navigator.of(context).maybePop();
      return;
    }
    setState(() => _page = p);
  }

  /// EVT-SCR09-01 → CR-014 preview → share sheet.
  Future<void> _share() async {
    final page = _page;
    if (page == null) return;
    final shared = await openSharePreview(
      context,
      page: page,
      exporter: widget.exporter,
      settings: ExportSettings(widget.settings),
      share: widget.share,
    );
    if (!shared) return; // dismissed without a target: no interstitial
    await logFeatureUseOncePerDay(
      widget.settings,
      widget.analytics,
      'FN-07',
      localDateKey(widget.clock()),
    );
    widget.onShared?.call(page.entry.mood);
  }

  /// EVT-SCR09-02 after MSG-W-03.
  Future<void> _trash() async {
    final l10n = AppLocalizations.of(context);
    final nav = Navigator.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(l10n.msgW03),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(l10n.dialogCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(l10n.pageMoveToTrash),
          ),
        ],
      ),
    );
    if (ok != true) return;
    _leaving = true;
    await widget.writer.moveToTrash(widget.entryId);
    if (mounted) nav.pop();
  }

  Future<void> _move() async {
    final row = await widget.reader.byId(widget.entryId);
    if (row == null || !mounted) return;
    await showMoveToBranch(
      context,
      branches: widget.branches!,
      entryId: widget.entryId,
      current: row.branchId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final page = _page;
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => Navigator.of(context).maybePop()),
        // CR-029: the page title, when the writer gave one.
        title: page?.entry.title == null
            ? null
            : Text(
                page!.entry.title!,
                key: PageViewScreen.titleKey,
                overflow: TextOverflow.ellipsis,
              ),
      ),
      body: page == null
          ? const SizedBox.shrink()
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [PageRender(data: page)],
            ),
      bottomNavigationBar: page == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // T-011 check: at 360 dp both labelled buttons share
                          // the room left by the two icon buttons.
                          Flexible(
                            child: FilledButton.icon(
                              key: PageViewScreen.shareKey,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(48, 48),
                              ),
                              onPressed: _share,
                              icon: const GlyphIcon(GssGlyph.share, size: 20),
                              label: Text(
                                l10n.pageShare,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: OutlinedButton.icon(
                              key: PageViewScreen.editKey,
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(48, 48),
                                // CR-055: a paper fill keeps the label at
                                // 4.5:1 over a busy Space backdrop.
                                backgroundColor: Theme.of(context)
                                    .colorScheme
                                    .surface,
                              ),
                              onPressed: () => widget.onEdit(widget.entryId),
                              icon: const GlyphIcon(GssGlyph.edit, size: 20),
                              label: Text(
                                l10n.pageEdit,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.branches != null)
                          IconButton(
                            key: PageViewScreen.moveKey,
                            tooltip: l10n.treeMoveTo,
                            onPressed: _move,
                            icon: const GlyphIcon(GssGlyph.branch),
                          ),
                        IconButton(
                          key: PageViewScreen.trashKey,
                          tooltip: l10n.pageMoveToTrash,
                          onPressed: _trash,
                          icon: const GlyphIcon(GssGlyph.trash),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
