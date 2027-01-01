// © 2026 G-SS CO.,LTD
import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import '../../theme/glyphs.dart';
import 'insight_engine.dart';
import 'insights_service.dart';
import 'mood.dart';

String _weekday(String locale, int wd) =>
    DateFormat.EEEE(locale)
        .format(DateTime(2024, 1, wd)); // 2024-01-01 = Monday

String _time(BuildContext context, int minutes) =>
    MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60));

/// The sentence for an insight (ARB `insight.*`).
String insightText(BuildContext context, Insight i) {
  final l10n = AppLocalizations.of(context);
  final locale = Localizations.localeOf(context).toLanguageTag();
  final p = i.params;
  switch (i.kind) {
    case InsightKind.onThisDay:
      return l10n.insightOnThisDay;
    case InsightKind.milestonePages:
      return l10n.insightMilestonePages(p['count']! as int);
    case InsightKind.milestoneStreak:
      return l10n.insightMilestoneStreak(p['count']! as int);
    case InsightKind.backoff:
      return l10n.insightBackoff;
    case InsightKind.monthRecap:
      final days = p['days']! as String;
      final daysText = switch (days) {
        'weekends' => l10n.insightDaysWeekends,
        'weekdays' => l10n.insightDaysWeekdays,
        _ => _weekday(locale, int.parse(days)),
      };
      return l10n.insightMonthRecap(
        DateFormat.MMMM(locale).format(p['month']! as DateTime),
        p['count']! as int,
        daysText,
      );
    case InsightKind.weekRecap:
      return l10n.insightWeekRecap(
        p['count']! as int,
        moodWord(l10n, p['mode']! as String, p['mood']! as int),
      );
    case InsightKind.reminderTime:
      return l10n.insightReminderTime(_time(context, p['minutes']! as int));
    case InsightKind.weekdayQuiet:
      return l10n.insightWeekdayQuiet(_weekday(locale, p['weekday']! as int));
    case InsightKind.moodWeekday:
      return l10n.insightMoodWeekday(_weekday(locale, p['weekday']! as int));
    case InsightKind.moodTag:
      return l10n.insightMoodTag(p['tag']! as String);
    case InsightKind.moodMode:
      return p['brighter'] == 'personal'
          ? l10n.insightMoodPersonal
          : l10n.insightMoodWork;
    case InsightKind.moodPhotos:
      return l10n.insightMoodPhotos;
  }
}

/// The Why sheet text: which data the rule used (RULE-13).
String insightWhy(AppLocalizations l10n, InsightKind k) => switch (k) {
  InsightKind.onThisDay => l10n.insightOnThisDayWhy,
  InsightKind.milestonePages ||
  InsightKind.milestoneStreak => l10n.insightMilestoneWhy,
  InsightKind.backoff => l10n.insightBackoffWhy,
  InsightKind.monthRecap || InsightKind.weekRecap => l10n.insightRecapWhy,
  InsightKind.reminderTime => l10n.insightReminderTimeWhy,
  InsightKind.weekdayQuiet => l10n.insightWeekdayQuietWhy,
  InsightKind.moodWeekday => l10n.insightMoodWeekdayWhy,
  InsightKind.moodTag => l10n.insightMoodTagWhy,
  InsightKind.moodMode => l10n.insightMoodModeWhy,
  InsightKind.moodPhotos => l10n.insightMoodPhotosWhy,
};

String? _actionLabel(BuildContext context, Insight i) {
  final l10n = AppLocalizations.of(context);
  return switch (i.action) {
    InsightAction.none => null,
    InsightAction.moveReminder => l10n.insightReminderTimeAction(
      _time(context, i.params['minutes']! as int),
    ),
    InsightAction.openPage => l10n.insightOnThisDayAction,
    InsightAction.pickTime => l10n.insightBackoffAction,
    InsightAction.write => l10n.insightWriteAction,
  };
}

/// ITEM-SCR05-10 / ITEM-SCR12-07 card. [onClose] null hides the close button
/// (Stats list).
class InsightCard extends StatelessWidget {
  const InsightCard({
    super.key,
    required this.insight,
    required this.onAction,
    required this.onWhy,
    this.onClose,
  });

  final Insight insight;
  final VoidCallback onAction;
  final VoidCallback onWhy;
  final VoidCallback? onClose;

  static ValueKey<String> keyFor(InsightKind k) =>
      ValueKey('insight.${k.name}');
  static const actionKey = ValueKey('insight.action');
  static const whyKey = ValueKey('insight.why');
  static const closeKey = ValueKey('insight.close');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final action = _actionLabel(context, insight);
    return Container(
      key: keyFor(insight.kind),
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 8),
      decoration: BoxDecoration(
        color: Brand.violet.withValues(alpha: .08),
        borderRadius: Brand.signature(16),
        border: Border.all(color: Brand.violet.withValues(alpha: .35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    insightText(context, insight),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              if (onClose != null)
                IconButton(
                  key: closeKey,
                  tooltip: l10n.insightClose,
                  onPressed: onClose,
                  icon: const GlyphIcon(GssGlyph.close, size: 20),
                ),
            ],
          ),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              if (action != null)
                FilledButton.tonal(
                  key: actionKey,
                  onPressed: onAction,
                  child: Text(action),
                ),
              TextButton(
                key: whyKey,
                onPressed: onWhy,
                child: Text(l10n.insightWhyLink),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Opens ITEM-SCR05-11, the Why sheet. Returns true when the user turned
/// insights off.
Future<bool> showInsightWhy(
  BuildContext context,
  InsightKind kind,
  InsightsService service,
) async {
  final l10n = AppLocalizations.of(context);
  final off = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              insightWhy(l10n, kind),
              style: Theme.of(ctx).textTheme.bodyLarge,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.insightWhyPrivacy,
              style: Theme.of(ctx).textTheme.bodyMedium
                  ?.copyWith(color: Theme.of(ctx).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            TextButton(
              key: const ValueKey('insight.turnOff'),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(l10n.insightTurnOff),
            ),
          ],
        ),
      ),
    ),
  );
  if (off == true) {
    await service.setEnabled(false);
    return true;
  }
  return false;
}

/// What the app does for each card action; wired by the shell.
class InsightActions {
  const InsightActions({
    required this.moveReminder,
    required this.openPage,
    required this.pickTime,
    required this.write,
  });

  final Future<void> Function(int minutes) moveReminder;
  final void Function(String entryId) openPage;
  final Future<void> Function() pickTime;
  final VoidCallback write;

  Future<void> run(Insight i) async {
    switch (i.action) {
      case InsightAction.none:
        return;
      case InsightAction.moveReminder:
        await moveReminder(i.params['minutes']! as int);
      case InsightAction.openPage:
        openPage(i.params['entryId']! as String);
      case InsightAction.pickTime:
        await pickTime();
      case InsightAction.write:
        write();
    }
  }
}

/// Today's single card (ITEM-SCR05-10). Reloads on each [changes] event
/// (for example after a save).
class TodayInsight extends StatefulWidget {
  const TodayInsight({
    super.key,
    required this.service,
    required this.actions,
    this.onUsed,
    this.changes,
  });

  final InsightsService service;
  final InsightActions actions;

  /// Logs gss_feature_use{fn_id: FN-23} (no content).
  final VoidCallback? onUsed;
  final Stream<Object?>? changes;

  @override
  State<TodayInsight> createState() => _TodayInsightState();
}

class _TodayInsightState extends State<TodayInsight> {
  Insight? _card;
  StreamSubscription<Object?>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = widget.changes?.listen((_) => _load());
    _load();
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    super.dispose();
  }

  Future<void> _load() async {
    final c = await widget.service.todayCard();
    if (mounted) setState(() => _card = c);
  }

  Future<void> _close() async {
    final c = _card;
    if (c == null) return;
    setState(() => _card = null);
    await widget.service.dismiss(c.kind);
  }

  @override
  Widget build(BuildContext context) {
    final c = _card;
    if (c == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: InsightCard(
        insight: c,
        onClose: _close,
        onWhy: () async {
          if (await showInsightWhy(context, c.kind, widget.service)) {
            if (mounted) setState(() => _card = null);
          }
        },
        onAction: () async {
          widget.onUsed?.call();
          await widget.actions.run(c);
          // Acting on a card closes it for the cooldown too.
          await _close();
        },
      ),
    );
  }
}

/// SCR-12 "Patterns" list (ITEM-SCR12-07).
class InsightsList extends StatefulWidget {
  const InsightsList({
    super.key,
    required this.service,
    required this.actions,
    this.onUsed,
    this.limit,
  });

  final InsightsService service;
  final InsightActions actions;
  final VoidCallback? onUsed;

  /// CR-028: on top of Stats only the first few show until Show more.
  final int? limit;

  static const emptyKey = ValueKey('insights.empty');
  static const moreKey = ValueKey('insights.more');

  @override
  State<InsightsList> createState() => _InsightsListState();
}

class _InsightsListState extends State<InsightsList> {
  List<Insight>? _all;
  bool _on = true;
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final on = await widget.service.enabled();
    final all = await widget.service.all();
    if (mounted) {
      setState(() {
        _on = on;
        _all = all;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final all = _all;
    if (!_on || all == null) return const SizedBox.shrink();
    final limit = widget.limit;
    final shown = limit == null || _expanded || all.length <= limit
        ? all
        : all.take(limit).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.statsInsightsTitle,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (all.isEmpty)
          Text(
            l10n.statsInsightsEmpty,
            key: InsightsList.emptyKey,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        for (final i in shown)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InsightCard(
              insight: i,
              onWhy: () async {
                if (await showInsightWhy(context, i.kind, widget.service)) {
                  await _load();
                }
              },
              onAction: () async {
                widget.onUsed?.call();
                await widget.actions.run(i);
                await _load();
              },
            ),
          ),
        if (shown.length < all.length)
          TextButton(
            key: InsightsList.moreKey,
            onPressed: () => setState(() => _expanded = true),
            child: Text(l10n.statsInsightsMore(all.length - shown.length)),
          ),
      ],
    );
  }
}
