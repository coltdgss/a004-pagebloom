// © 2026 G-SS CO.,LTD
import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../styles/diary_style.dart';
import '../styles/review_views.dart';
import '../../core/gss/analytics.dart';
import '../../data/db/app_database.dart';
import '../../data/repos/branch_repository.dart';
import '../../data/repos/entry_repository.dart';
import '../../data/repos/settings_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import '../../theme/glyphs.dart';
import '../entries/entry_card.dart';
import '../insights/feature_use.dart';
import '../insights/streak.dart';
import '../tree/tree_view.dart';
import 'date_jump.dart';

/// History views on the SCR-10 segment (CR-020 adds Tree).
enum HistoryView { list, calendar, tree }

/// SCR-10 History (FN-09): search, tag chips, day-sectioned list, empty and
/// no-results states, and the List / Calendar / Tree segment (SCR-11, FN-27). The native ad
/// slot (AD-01, T-024) is wired by its task; until then it is not shown.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.entries,
    required this.settings,
    required this.analytics,
    required this.onOpenEntry,
    required this.onNewPage,
    this.onCalendar,
    this.branches,
    this.adSlot,
    this.style,
    this.clock = DateTime.now,
    this.pageSize = 30,
  });

  final EntryReader entries;
  final SettingsRepository settings;
  final GssAnalytics analytics;
  final void Function(String entryId) onOpenEntry;

  /// EVT-SCR10-05 Write your first page → SCR-06.
  final VoidCallback onNewPage;

  /// EVT-SCR10-03 → SCR-11; the segment shows only when set. Completes with
  /// the view picked on the Calendar's own segment (List or Tree).
  final Future<HistoryView?> Function()? onCalendar;

  /// FN-27 Tree view (EVT-SCR10-06); the Tree segment shows only when set.
  final BranchRepository? branches;

  /// AD-01 native card after every 8th entry (RULE-06); null = no ad slot.
  final Widget Function(BuildContext context, int slot)? adSlot;
  final DateTime Function() clock;
  final int pageSize;

  /// CR-035 wave 3: paper styles show the bookshelf and keepsake drawer.
  final ValueListenable<DiaryStyle>? style;

  static const searchKey = ValueKey('history.search');
  static const clearKey = ValueKey('history.clear');
  static const emptyKey = ValueKey('history.empty');
  static const noMatchKey = ValueKey('history.noMatch');
  static const firstPageKey = ValueKey('history.firstPage');
  static const retryKey = ValueKey('history.retry');
  static const loadingKey = ValueKey('history.loading');
  static const segmentKey = ValueKey('history.segment');
  static const jumpKey = ValueKey('history.jump');
  static const rangeKey = ValueKey('history.range');

  /// Settings key that remembers the last History view (list or tree).
  static const viewSetting = 'history.view';
  static const allKey = ValueKey('history.tag.all');
  static ValueKey<String> tagKey(String tag) => ValueKey('history.tag.$tag');
  static ValueKey<String> dayKey(String date) => ValueKey('history.day.$date');

  /// RULE-06: one native ad after every 8th entry.
  static const adEvery = 8;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  Timer? _debounce;
  String _query = '';
  String? _tag;
  DateJump? _range;
  List<String> _dates = const [];
  late int _limit = widget.pageSize;
  late Stream<List<EntryRow>> _results;
  late final Stream<List<String>> _topTags = widget.entries.watchTopTags();
  late final Stream<List<String>> _anyPage = widget.entries.watchLiveDates();
  HistoryView _view = HistoryView.list;

  void _restyle() => setState(() {});

  @override
  void initState() {
    super.initState();
    widget.style?.addListener(_restyle);
    _subscribe();
    _scroll.addListener(_maybeLoadMore);
    if (widget.branches != null) _restoreView();
    logFeatureUseOncePerDay(
      widget.settings,
      widget.analytics,
      'A004-FN-09',
      localDateKey(widget.clock()),
    );
  }

  @override
  void dispose() {
    widget.style?.removeListener(_restyle);
    _debounce?.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _restoreView() async {
    final v = await widget.settings.read(HistoryScreen.viewSetting);
    if (v == HistoryView.tree.name && mounted) {
      setState(() => _view = HistoryView.tree);
      _logTree();
    }
  }

  /// GIC gss_feature_use for FN-27, once per day; no branch names (RULE-07).
  void _logTree() => logFeatureUseOncePerDay(
    widget.settings,
    widget.analytics,
    'A004-FN-27',
    localDateKey(widget.clock()),
  );

  void _setView(HistoryView v) {
    setState(() => _view = v);
    if (v == HistoryView.tree) _logTree();
    if (widget.branches != null) {
      unawaited(widget.settings.write(HistoryScreen.viewSetting, v.name));
    }
  }

  /// EVT-SCR10-03 / EVT-SCR10-06.
  Future<void> _onSegment(HistoryView v) async {
    if (v != HistoryView.calendar) return _setView(v);
    final back = await widget.onCalendar!();
    if (back != null && back != HistoryView.calendar && mounted) _setView(back);
  }

  void _subscribe() {
    _results = widget.entries.watchSearch(
      query: _query,
      tag: _tag,
      limit: _limit,
      from: _range?.from,
      to: _range?.to,
    );
  }

  /// CR-041: pick a year, month or day and show only those pages.
  Future<void> _jump() async {
    final picked = await showDateJump(
      context,
      dates: _dates,
      today: widget.clock(),
      initial: _range,
    );
    if (picked == null || !mounted) return;
    _setRange(picked);
  }

  void _setRange(DateJump? r) => setState(() {
    _range = r;
    _limit = widget.pageSize;
    _subscribe();
    if (_scroll.hasClients) _scroll.jumpTo(0);
  });

  /// EVT-SCR10-01 with a 300 ms debounce; filtering starts at 2 characters.
  void _onSearch(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      final q = text.trim().length >= 2 ? text.trim() : '';
      if (q == _query || !mounted) return;
      setState(() {
        _query = q;
        _limit = widget.pageSize;
        _subscribe();
      });
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _search.clear();
    setState(() {
      _query = '';
      _tag = null;
      _range = null;
      _limit = widget.pageSize;
      _subscribe();
    });
  }

  void _pickTag(String? tag) => setState(() {
    _tag = tag;
    _limit = widget.pageSize;
    _subscribe();
  });

  /// Lazy pages of [HistoryScreen.pageSize].
  void _maybeLoadMore() {
    if (_view != HistoryView.list) return;
    if (_scroll.position.extentAfter > 600) return;
    _loadMore();
  }

  int _shown = 0;
  void _loadMore() {
    if (_shown < _limit) return; // nothing more to fetch
    setState(() {
      _limit += widget.pageSize;
      _subscribe();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<List<String>>(
          stream: _anyPage,
          builder: (context, any) {
            _dates = any.data ?? const [];
            final hasPages = _dates.isNotEmpty;
            return CustomScrollView(
              controller: _scroll,
              slivers: [
                if (widget.onCalendar != null || widget.branches != null)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    sliver: SliverToBoxAdapter(
                      child: SegmentedButton<HistoryView>(
                        key: HistoryScreen.segmentKey,
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment(
                            value: HistoryView.list,
                            label: Text(l10n.historyList),
                          ),
                          if (widget.onCalendar != null)
                            ButtonSegment(
                              value: HistoryView.calendar,
                              label: Text(l10n.historyCalendar),
                            ),
                          if (widget.branches != null)
                            ButtonSegment(
                              value: HistoryView.tree,
                              label: Text(l10n.historyTree),
                            ),
                        ],
                        selected: {_view},
                        onSelectionChanged: (s) => _onSegment(s.first),
                      ),
                    ),
                  ),
                if (hasPages &&
                    _view == HistoryView.list &&
                    (widget.style?.value ?? DiaryStyle.classic) !=
                        DiaryStyle.classic)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    sliver: SliverToBoxAdapter(
                      child: HistoryPaperHeader(
                        entries: widget.entries,
                        onOpenEntry: widget.onOpenEntry,
                        bullet: widget.style?.value == DiaryStyle.bullet,
                        today: widget.clock(),
                      ),
                    ),
                  ),
                if (hasPages && _view == HistoryView.list) ...[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    sliver: SliverToBoxAdapter(
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              key: HistoryScreen.searchKey,
                              controller: _search,
                              onChanged: _onSearch,
                              textInputAction: TextInputAction.search,
                              decoration: InputDecoration(
                                hintText: l10n.historySearch,
                                filled: true,
                                constraints: const BoxConstraints(
                                  minHeight: 48,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: Brand.signature(16),
                                  borderSide: BorderSide.none,
                                ),
                                suffixIcon: _search.text.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: l10n.historyClearSearch,
                                        onPressed: _clearSearch,
                                        icon: const GlyphIcon(GssGlyph.close),
                                      ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filledTonal(
                            key: HistoryScreen.jumpKey,
                            tooltip: l10n.historyJump,
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            onPressed: _jump,
                            icon: const GlyphIcon(GssGlyph.calendar),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_range != null)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      sliver: SliverToBoxAdapter(
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: InputChip(
                            key: HistoryScreen.rangeKey,
                            label: Text(
                              _range!.label(
                                Localizations.localeOf(context).toLanguageTag(),
                              ),
                            ),
                            onPressed: _jump,
                            onDeleted: () => _setRange(null),
                            deleteButtonTooltipMessage: l10n.historyClearDate,
                            deleteIcon: const GlyphIcon(
                              GssGlyph.close,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: StreamBuilder<List<String>>(
                      stream: _topTags,
                      builder: (context, snap) {
                        final tags = snap.data ?? const [];
                        if (tags.isEmpty) return const SizedBox(height: 8);
                        return SizedBox(
                          height: 64,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            children: [
                              _TagChip(
                                key: HistoryScreen.allKey,
                                label: l10n.historyAll,
                                selected: _tag == null,
                                onTap: () => _pickTag(null),
                              ),
                              for (final t in tags)
                                _TagChip(
                                  key: HistoryScreen.tagKey(t),
                                  label: t,
                                  selected: _tag == t,
                                  onTap: () => _pickTag(_tag == t ? null : t),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
                if (any.hasError)
                  _Message(
                    text: l10n.msgE11,
                    action: l10n.commonRetry,
                    actionKey: HistoryScreen.retryKey,
                    onAction: () => setState(_subscribe),
                  )
                else if (!any.hasData)
                  const SliverToBoxAdapter(child: _Skeleton())
                else if (!hasPages)
                  _EmptyState(onNewPage: widget.onNewPage)
                else if (_view == HistoryView.tree)
                  LineTreeSliver(
                    entries: widget.entries,
                    branches: widget.branches!,
                    onOpenEntry: widget.onOpenEntry,
                  )
                else
                  StreamBuilder<List<EntryRow>>(
                    stream: _results,
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return _Message(
                          text: l10n.msgE11,
                          action: l10n.commonRetry,
                          actionKey: HistoryScreen.retryKey,
                          onAction: () => setState(_subscribe),
                        );
                      }
                      if (!snap.hasData) {
                        return const SliverToBoxAdapter(child: _Skeleton());
                      }
                      final rows = snap.data!;
                      _shown = rows.length;
                      if (rows.isEmpty) {
                        return _Message(
                          key: HistoryScreen.noMatchKey,
                          text: l10n.historyNoMatch,
                          action: l10n.historyClearSearch,
                          actionKey: HistoryScreen.clearKey,
                          onAction: _clearSearch,
                        );
                      }
                      return _DayList(
                        rows: rows,
                        onOpen: widget.onOpenEntry,
                        adSlot: widget.adSlot,
                      );
                    },
                  ),
                const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
              ],
            );
          },
        ),
      ),
      backgroundColor: theme.colorScheme.surface,
    );
  }
}

/// ITEM-SCR10-04: day headers, cards as Today, ad slot after every 8th entry.
class _DayList extends StatelessWidget {
  const _DayList({required this.rows, required this.onOpen, this.adSlot});
  final List<EntryRow> rows;
  final void Function(String) onOpen;
  final Widget Function(BuildContext, int)? adSlot;

  @override
  Widget build(BuildContext context) {
    final ml = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final items = <Widget>[];
    String? day;
    for (var i = 0; i < rows.length; i++) {
      final e = rows[i];
      if (e.localDate != day) {
        day = e.localDate;
        final p = day.split('-').map(int.parse).toList();
        items.add(
          Padding(
            key: HistoryScreen.dayKey(day),
            padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
            child: Semantics(
              header: true,
              child: Text(
                ml.formatMediumDate(DateTime(p[0], p[1], p[2])),
                style: theme.textTheme.titleSmall,
              ),
            ),
          ),
        );
      }
      items.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: EntryCard(entry: e, onTap: () => onOpen(e.id)),
        ),
      );
      if (adSlot != null && (i + 1) % HistoryScreen.adEvery == 0) {
        items.add(adSlot!(context, (i + 1) ~/ HistoryScreen.adEvery));
      }
    }
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverList.list(children: items),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onTap(),
    ),
  );
}

/// ITEM-SCR10-06/07: "No pages yet" + the one useful action (no ads, AC FN09-03).
class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onNewPage});
  final VoidCallback onNewPage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Padding(
        key: HistoryScreen.emptyKey,
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              l10n.historyEmpty,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: HistoryScreen.firstPageKey,
              style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: onNewPage,
              child: Text(l10n.historyWriteFirst),
            ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    super.key,
    required this.text,
    required this.action,
    required this.actionKey,
    required this.onAction,
  });
  final String text;
  final String action;
  final Key actionKey;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => SliverFillRemaining(
    hasScrollBody: false,
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          TextButton(
            key: actionKey,
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: onAction,
            child: Text(action),
          ),
        ],
      ),
    ),
  );
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.surfaceContainerHigh;
    return Padding(
      key: HistoryScreen.loadingKey,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        children: [
          for (var i = 0; i < 3; i++)
            Container(
              height: 88,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: c,
                borderRadius: Brand.signature(16),
              ),
            ),
        ],
      ),
    );
  }
}
