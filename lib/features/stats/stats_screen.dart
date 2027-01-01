// © 2026 G-SS CO.,LTD
import 'dart:async';

import 'package:intl/intl.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../core/gss/analytics.dart';
import '../../data/db/app_database.dart';
import '../../data/repos/entry_repository.dart';
import '../../data/repos/settings_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import '../../theme/motion.dart';
import '../../theme/odometer.dart';
import '../insights/feature_use.dart';
import '../insights/mood.dart';
import '../insights/streak.dart';
import '../styles/diary_style.dart';
import '../styles/review_views.dart';
import '../styles/scrapbook_bits.dart';
import 'stats.dart';

/// SCR-12 Stats (FN-09): 7 / 30-day range, mood distribution, pages per week
/// and best streak. Under 3 pages only the hint shows. The AD-02 banner slot
/// (T-024) sits under the cards; until then it is not shown.
class StatsScreen extends StatefulWidget {
  const StatsScreen({
    super.key,
    required this.entries,
    required this.settings,
    required this.analytics,
    required this.mode,
    this.adSlot,
    this.insights,
    this.onWrite,
    this.style,
    this.clock = DateTime.now,
  });

  final EntryReader entries;
  final SettingsRepository settings;
  final GssAnalytics analytics;

  /// Main mode: the mood words on the bars (both modes share the scale).
  final String mode;

  /// AD-02 in-scroll banner (RULE-06); null = no slot.
  final WidgetBuilder? adSlot;

  /// ITEM-SCR12-07 "Patterns" list (FN-23), under the charts.
  final Widget? insights;

  /// CR-030 empty state: one line and one button that opens a new page.
  final VoidCallback? onWrite;

  /// CR-035 wave 3: paper styles add the hills, blocks and month ring.
  final ValueListenable<DiaryStyle>? style;
  final DateTime Function() clock;

  static const rangeKey = ValueKey('stats.range');
  static const hintKey = ValueKey('stats.hint');
  static const moodsKey = ValueKey('stats.moods');
  static const weeksKey = ValueKey('stats.weeks');
  static const streakKey = ValueKey('stats.streak');
  static const writeKey = ValueKey('stats.write');
  static ValueKey<String> moodBarKey(int level) =>
      ValueKey('stats.mood.$level');

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  late final Stream<List<EntryRow>> _live = widget.entries.watchLive();
  int _range = 7;

  void _restyle() => setState(() {});

  @override
  void initState() {
    super.initState();
    widget.style?.addListener(_restyle);
    unawaited(
      logFeatureUseOncePerDay(
        widget.settings,
        widget.analytics,
        'A004-FN-09',
        localDateKey(widget.clock()),
      ),
    );
  }

  @override
  void dispose() {
    widget.style?.removeListener(_restyle);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<List<EntryRow>>(
          stream: _live,
          builder: (context, snap) {
            final s = computeStats(
              snap.data ?? const [],
              widget.clock(),
              rangeDays: _range,
            );
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.tabStats,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // CR-028: what the numbers mean comes first, charts below.
                if (widget.insights != null) ...[
                  widget.insights!,
                  const SizedBox(height: 12),
                ],
                // ITEM-SCR12-01.
                SegmentedButton<int>(
                  key: StatsScreen.rangeKey,
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: 7, label: Text(l10n.stats7days)),
                    ButtonSegment(value: 30, label: Text(l10n.stats30days)),
                  ],
                  selected: {_range},
                  onSelectionChanged: (v) => setState(() => _range = v.first),
                ),
                const SizedBox(height: 16),
                if (!s.enough)
                  // ITEM-SCR12-06: no charts and no banner under 3 pages.
                  Padding(
                    key: StatsScreen.hintKey,
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    child: Column(
                      children: [
                        Text(
                          l10n.statsNotEnough,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium,
                        ),
                        if (widget.onWrite != null) ...[
                          const SizedBox(height: 16),
                          FilledButton(
                            key: StatsScreen.writeKey,
                            onPressed: widget.onWrite,
                            child: Text(l10n.statsWritePage),
                          ),
                        ],
                      ],
                    ),
                  )
                else ...[
                  if ((widget.style?.value ?? DiaryStyle.classic) !=
                      DiaryStyle.classic) ...[
                    _Card(
                      title: l10n.reviewHillsTitle,
                      child: PaperHills(
                        entries: snap.data ?? const [],
                        today: widget.clock(),
                      ),
                    ),
                    _Card(
                      title: l10n.reviewBlocksTitle,
                      child: MoodBlocks(
                        entries: snap.data ?? const [],
                        today: widget.clock(),
                      ),
                    ),
                    _Card(
                      title: l10n.reviewRingTitle,
                      child: MonthRing(
                        entries: snap.data ?? const [],
                        today: widget.clock(),
                      ),
                    ),
                    // CR-039 (UI pack P-KQ6X).
                    _Card(
                      title: l10n.moodJarTitle,
                      child: MoodJar(
                        entries: snap.data ?? const [],
                        today: widget.clock(),
                        mode: widget.mode,
                      ),
                    ),
                    _Card(
                      title: l10n.receiptTitle,
                      child: MonthReceipt(
                        entries: snap.data ?? const [],
                        today: widget.clock(),
                        mode: widget.mode,
                      ),
                    ),
                  ],
                  _Card(
                    key: StatsScreen.moodsKey,
                    title: l10n.statsMoods,
                    child: _MoodBars(counts: s.moodCounts, mode: widget.mode),
                  ),
                  _Card(
                    key: StatsScreen.weeksKey,
                    title: l10n.statsPagesPerWeek,
                    child: _WeekColumns(weeks: s.weeks),
                  ),
                  _Card(
                    key: StatsScreen.streakKey,
                    title: l10n.statsBestStreak(s.bestStreak),
                  ),
                  if (widget.adSlot != null) widget.adSlot!(context),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({super.key, required this.title, this.child});
  final String title;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: Brand.signature(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (child != null) ...[const SizedBox(height: 12), child!],
          ],
        ),
      ),
    );
  }
}

/// ITEM-SCR12-02: five bars with word and count; best mood on top.
class _MoodBars extends StatelessWidget {
  const _MoodBars({required this.counts, required this.mode});
  final List<int> counts;
  final String mode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final max = counts.fold(0, (a, b) => b > a ? b : a);
    final fmt = MaterialLocalizations.of(context);
    return Column(
      children: [
        for (var level = 5; level >= 1; level--)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                // One node per bar, on the word: the screen reader reads
                // "Great, 4"; the bar and number are drawn only.
                Semantics(
                  key: StatsScreen.moodBarKey(level),
                  label: moodWord(l10n, mode, level),
                  value: fmt.formatDecimal(counts[level - 1]),
                  excludeSemantics: true,
                  child: SizedBox(
                    width: 88,
                    child: Text(
                      moodWord(l10n, mode, level),
                      style: theme.textTheme.bodyMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final n = counts[level - 1];
                      final w = max == 0 ? 0.0 : c.maxWidth * n / max;
                      return Align(
                        alignment: Alignment.centerLeft,
                        // CR-030: the bar grows to its new length.
                        child: AnimatedContainer(
                          duration: Motion.of(context, Motion.count),
                          curve: Motion.enter,
                          width: n == 0 ? 2 : w,
                          height: 14,
                          decoration: BoxDecoration(
                            color: Brand.mood(level),
                            borderRadius: BorderRadius.circular(7),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                ExcludeSemantics(
                  child: SizedBox(
                    width: 32,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Odometer(
                        text: fmt.formatDecimal(counts[level - 1]),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// ITEM-SCR12-03: rolling weeks on x, pages on y.
class _WeekColumns extends StatelessWidget {
  const _WeekColumns({required this.weeks});
  final List<WeekCount> weeks;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fmt = MaterialLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final max = weeks.fold(0, (a, w) => w.pages > a ? w.pages : a);
    const chart = 96.0;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final w in weeks)
          Expanded(
            child: Semantics(
              label: DateFormat.MMMd(locale).format(w.start),
              value: fmt.formatDecimal(w.pages),
              excludeSemantics: true,
              child: Column(
                children: [
                  Text(
                    fmt.formatDecimal(w.pages),
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 24,
                    height: max == 0 ? 2 : 2 + (chart - 2) * w.pages / max,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(6),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat.Md(locale).format(w.start),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
