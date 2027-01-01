// © 2026 G-SS CO.,LTD
import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/gss/analytics.dart';
import '../../data/db/app_database.dart';
import '../../data/repos/entry_repository.dart';
import '../../data/repos/settings_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import '../../theme/glyphs.dart';
import '../entries/entry_card.dart';
import '../insights/feature_use.dart';
import '../insights/mood.dart';
import '../history/date_jump.dart';
import '../insights/streak.dart';

/// The pages of one local day as the calendar sees them (RULE-03).
class CalendarDay {
  CalendarDay(this.entries);

  /// Newest first.
  final List<EntryRow> entries;

  /// RULE-03: several pages in a day → the highest mood colours the cell.
  EntryRow get top => entries.reduce((a, b) => b.mood > a.mood ? b : a);
}

/// SCR-11 Calendar month (FN-17): month header with arrows and swipe, a 7×6
/// grid coloured by each day's highest mood, a legend in words, and a day
/// sheet. Days without pages open the composer for that day (backfill).
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({
    super.key,
    required this.entries,
    required this.settings,
    required this.analytics,
    required this.mode,
    required this.onOpenEntry,
    required this.onWriteForDay,
    required this.onList,
    this.onTree,
    this.clock = DateTime.now,
  });

  final EntryReader entries;
  final SettingsRepository settings;
  final GssAnalytics analytics;

  /// Main mode; the legend uses its mood words (ITEM-SCR11-03).
  final String mode;
  final void Function(String entryId) onOpenEntry;

  /// SCR-06 with that date (past or today only).
  final void Function(DateTime day) onWriteForDay;

  /// The List segment (back to SCR-10).
  final VoidCallback onList;

  /// EVT-SCR11 Tree segment (FN-27); shown only when set.
  final VoidCallback? onTree;
  final DateTime Function() clock;

  static const prevKey = ValueKey('calendar.prev');
  static const nextKey = ValueKey('calendar.next');
  static const legendKey = ValueKey('calendar.legend');
  static const writeKey = ValueKey('calendar.write');
  static const titleKey = ValueKey('calendar.title');
  static ValueKey<String> dayKey(String date) => ValueKey('calendar.day.$date');

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _month = _firstOf(widget.clock());
  late Stream<List<EntryRow>> _pages = _watch();
  bool? _symbols;

  static DateTime _firstOf(DateTime d) => DateTime(d.year, d.month);

  /// First cell of the 6-week grid for [_month], honouring the locale's first
  /// day of the week.
  DateTime _gridStart(int firstWeekday) {
    // DateTime.weekday: Mon=1..Sun=7; MaterialLocalizations: Sun=0..Sat=6.
    final offset = (_month.weekday % 7 - firstWeekday) % 7;
    return DateTime(_month.year, _month.month, 1 - offset);
  }

  Stream<List<EntryRow>> _watch() {
    // The grid shows up to 6 days either side of the month.
    final from = DateTime(_month.year, _month.month, -6);
    final to = DateTime(_month.year, _month.month + 1, 7);
    return widget.entries.watchDateRange(localDateKey(from), localDateKey(to));
  }

  @override
  void initState() {
    super.initState();
    _loadSymbols();
    unawaited(
      logFeatureUseOncePerDay(
        widget.settings,
        widget.analytics,
        'A004-FN-17',
        localDateKey(widget.clock()),
      ),
    );
  }

  Future<void> _loadSymbols() async {
    final v = await widget.settings.read('mood_symbols');
    if (mounted && v != null) setState(() => _symbols = v == 'true');
  }

  bool get _isCurrentMonth {
    final now = widget.clock();
    return _month.year == now.year && _month.month == now.month;
  }

  /// EVT-SCR11-02. No months after the current one (nothing can be written).
  void _shift(int months) {
    if (months > 0 && _isCurrentMonth) return;
    setState(() {
      _month = DateTime(_month.year, _month.month + months);
      _pages = _watch();
    });
  }

  /// CR-041: tap the month title to pick any year and month.
  Future<void> _pickMonth() async {
    final dates = await widget.entries.liveDates();
    if (!mounted) return;
    final picked = await showDateJump(
      context,
      dates: dates,
      today: widget.clock(),
      initial: DateJump(_month.year, _month.month),
      pickDay: false,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _month = DateTime(picked.year, picked.month ?? 1);
      _pages = _watch();
    });
  }

  /// EVT-SCR11-01.
  void _tapDay(DateTime day, CalendarDay? pages) {
    if (pages == null) {
      widget.onWriteForDay(day);
      return;
    }
    _openSheet(day, pages);
  }

  void _openSheet(DateTime day, CalendarDay pages) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheet).height * 0.7,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Semantics(
                header: true,
                child: Text(
                  DateFormat.MMMMEEEEd(locale).format(day),
                  style: Theme.of(sheet).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 8),
              for (final e in pages.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: EntryCard(
                    entry: e,
                    onTap: () {
                      Navigator.of(sheet).pop();
                      widget.onOpenEntry(e.id);
                    },
                  ),
                ),
              OutlinedButton(
                key: CalendarScreen.writeKey,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
                onPressed: () {
                  Navigator.of(sheet).pop();
                  widget.onWriteForDay(day);
                },
                child: Text(l10n.calendarWriteForDay),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final material = MaterialLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    // ITEM-SCR11-02: symbols on when chosen in Settings, or by default when the
    // system asks for high contrast.
    final symbols = _symbols ?? MediaQuery.highContrastOf(context);
    final first = material.firstDayOfWeekIndex;
    final start = _gridStart(first);
    final now = widget.clock();
    final today = DateTime(now.year, now.month, now.day);
    return Scaffold(
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v.abs() < 200) return;
            _shift(v < 0 ? 1 : -1);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: 0, label: Text(l10n.historyList)),
                  ButtonSegment(value: 1, label: Text(l10n.historyCalendar)),
                  if (widget.onTree != null)
                    ButtonSegment(value: 2, label: Text(l10n.historyTree)),
                ],
                selected: const {1},
                onSelectionChanged: (s) {
                  if (s.first == 0) widget.onList();
                  if (s.first == 2) widget.onTree?.call();
                },
              ),
              const SizedBox(height: 12),
              // ITEM-SCR11-01 month header.
              Row(
                children: [
                  IconButton(
                    key: CalendarScreen.prevKey,
                    tooltip: l10n.calendarPrevMonth,
                    onPressed: () => _shift(-1),
                    icon: const GlyphIcon(GssGlyph.chevronLeft),
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      liveRegion: true,
                      hint: l10n.calendarPickMonth,
                      child: TextButton(
                        key: CalendarScreen.titleKey,
                        onPressed: _pickMonth,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          foregroundColor: theme.colorScheme.onSurface,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                DateFormat.yMMMM(locale).format(_month),
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            const GlyphIcon(GssGlyph.chevronDown, size: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    key: CalendarScreen.nextKey,
                    tooltip: l10n.calendarNextMonth,
                    onPressed: _isCurrentMonth ? null : () => _shift(1),
                    icon: const GlyphIcon(GssGlyph.chevronRight),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ExcludeSemantics(
                child: Row(
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: Text(
                          material.narrowWeekdays[(first + i) % 7],
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              StreamBuilder<List<EntryRow>>(
                stream: _pages,
                builder: (context, snap) {
                  final byDay = <String, List<EntryRow>>{};
                  for (final e in snap.data ?? const <EntryRow>[]) {
                    byDay.putIfAbsent(e.localDate, () => []).add(e);
                  }
                  return Column(
                    children: [
                      for (var w = 0; w < 6; w++)
                        Row(
                          children: [
                            for (var d = 0; d < 7; d++)
                              Expanded(
                                child: _cell(
                                  context,
                                  DateTime(
                                    start.year,
                                    start.month,
                                    start.day + w * 7 + d,
                                  ),
                                  byDay,
                                  today,
                                  symbols,
                                ),
                              ),
                          ],
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              _Legend(key: CalendarScreen.legendKey, mode: widget.mode),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cell(
    BuildContext context,
    DateTime day,
    Map<String, List<EntryRow>> byDay,
    DateTime today,
    bool symbols,
  ) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final key = localDateKey(day);
    final list = byDay[key];
    final pages = list == null ? null : CalendarDay(list);
    final inMonth = day.month == _month.month;
    final future = day.isAfter(today);
    final isToday = day == today;
    final top = pages?.top;
    final fill = top == null ? null : Brand.mood(top.mood);
    final onFill = fill == null
        ? theme.colorScheme.onSurface
        : (ThemeData.estimateBrightnessForColor(fill) == Brightness.dark
              ? Colors.white
              : Brand.navy);
    final label = [
      DateFormat.MMMMd(locale).format(day),
      if (top != null) moodWord(l10n, top.mode, top.mood),
      if (pages != null) l10n.calendarDayPages(pages.entries.length),
    ].join(', ');
    Widget cell = Padding(
      padding: const EdgeInsets.all(2),
      child: AspectRatio(
        aspectRatio: 1,
        child: Container(
          decoration: BoxDecoration(
            color: fill,
            shape: BoxShape.circle,
            border: isToday
                ? Border.all(color: theme.colorScheme.primary, width: 2)
                : null,
          ),
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${day.day}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: onFill,
                  fontWeight: isToday || top != null
                      ? FontWeight.w700
                      : FontWeight.w400,
                ),
              ),
              if (symbols && top != null)
                Text(
                  // Level symbol 1–5 (AC FN17-03): never colour alone.
                  '${top.mood}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: onFill,
                    height: 1,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    cell = Opacity(opacity: future ? 0.4 : (inMonth ? 1 : 0.55), child: cell);
    return Semantics(
      button: !future,
      enabled: !future,
      label: label,
      // The label replaces the cell's text; the action stays (TalkBack).
      onTap: future ? null : () => _tapDay(day, pages),
      excludeSemantics: true,
      child: InkWell(
        key: CalendarScreen.dayKey(key),
        customBorder: const CircleBorder(),
        // Future days are disabled: nothing can be written ahead (6).
        onTap: future ? null : () => _tapDay(day, pages),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: cell,
        ),
      ),
    );
  }
}

/// ITEM-SCR11-03: five labelled dots in the main mode's words (AA, RULE-01).
class _Legend extends StatelessWidget {
  const _Legend({super.key, required this.mode});
  final String mode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 6,
      children: [
        for (var level = 1; level <= 5; level++)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: Brand.mood(level),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                moodWord(l10n, mode, level),
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
      ],
    );
  }
}
