// © 2026 G-SS CO.,LTD
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import '../insights/streak.dart';

/// A year, a month of a year, or one day: what the date jump picked (CR-041).
@immutable
class DateJump {
  const DateJump(this.year, [this.month, this.day])
    : assert(day == null || month != null);

  final int year;
  final int? month;
  final int? day;

  /// First local date covered (yyyy-MM-dd).
  String get from => localDateKey(DateTime(year, month ?? 1, day ?? 1));

  /// Last local date covered (yyyy-MM-dd, inclusive).
  String get to => day != null
      ? from
      : localDateKey(
          month != null
              ? DateTime(year, month! + 1, 0)
              : DateTime(year, 12, 31),
        );

  /// "2025", "March 2025" or "Wed, Mar 12, 2025" in the user's locale.
  String label(String locale) {
    if (day != null) {
      return DateFormat.yMMMEd(locale).format(DateTime(year, month!, day!));
    }
    if (month != null) {
      return DateFormat.yMMMM(locale).format(DateTime(year, month!));
    }
    return DateFormat.y(locale).format(DateTime(year));
  }

  @override
  bool operator ==(Object other) =>
      other is DateJump &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);
}

/// CR-041 date jump: years in a row, months in a 4×3 grid, then (with
/// [pickDay]) the days of that month. Months and days that have pages are
/// marked, so old pages are easy to find; nothing after [today] can be picked.
/// [dates] are the live local dates (yyyy-MM-dd) from
/// `EntryReader.watchLiveDates`.
Future<DateJump?> showDateJump(
  BuildContext context, {
  required List<String> dates,
  required DateTime today,
  DateJump? initial,
  bool pickDay = true,
}) => showModalBottomSheet<DateJump>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (_) => DateJumpSheet(
    dates: dates,
    today: today,
    initial: initial,
    pickDay: pickDay,
  ),
);

class DateJumpSheet extends StatefulWidget {
  const DateJumpSheet({
    super.key,
    required this.dates,
    required this.today,
    this.initial,
    this.pickDay = true,
  });

  final List<String> dates;
  final DateTime today;
  final DateJump? initial;
  final bool pickDay;

  static ValueKey<String> yearKey(int y) => ValueKey('jump.year.$y');
  static ValueKey<String> monthKey(int m) => ValueKey('jump.month.$m');
  static ValueKey<String> dayKey(int d) => ValueKey('jump.day.$d');
  static const showKey = ValueKey('jump.show');
  static const todayKey = ValueKey('jump.today');

  @override
  State<DateJumpSheet> createState() => _DateJumpSheetState();
}

class _DateJumpSheetState extends State<DateJumpSheet> {
  late int _year = widget.initial?.year ?? widget.today.year;
  late int? _month =
      widget.initial?.month ?? (widget.pickDay ? null : widget.today.month);

  /// Days with pages, by "yyyy-MM".
  late final Map<String, Set<int>> _days = () {
    final out = <String, Set<int>>{};
    for (final d in widget.dates) {
      if (d.length < 10) continue;
      out
          .putIfAbsent(d.substring(0, 7), () => {})
          .add(int.parse(d.substring(8, 10)));
    }
    return out;
  }();

  late final List<int> _years = () {
    var first = widget.today.year;
    for (final d in widget.dates) {
      final y = int.tryParse(d.substring(0, 4));
      if (y != null && y < first) first = y;
    }
    return [for (var y = first; y <= widget.today.year; y++) y];
  }();

  static String _ym(int y, int m) => '$y-${m.toString().padLeft(2, '0')}';

  bool _future(int y, int m, [int d = 1]) =>
      DateTime(y, m, d).isAfter(widget.today);

  void _done(DateJump j) => Navigator.of(context).pop(j);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final scheme = theme.colorScheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.jumpTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                TextButton(
                  key: DateJumpSheet.todayKey,
                  onPressed: () {
                    final t = widget.today;
                    _done(
                      widget.pickDay
                          ? DateJump(t.year, t.month, t.day)
                          : DateJump(t.year, t.month),
                    );
                  },
                  child: Text(l10n.jumpToday),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Years, oldest on the left; the row starts scrolled to the end.
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                reverse: true,
                children: [
                  for (final y in _years.reversed)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ChoiceChip(
                        key: DateJumpSheet.yearKey(y),
                        label: Text(DateFormat.y(locale).format(DateTime(y))),
                        selected: y == _year,
                        onSelected: (_) => setState(() {
                          _year = y;
                          if (_month != null && _future(y, _month!)) {
                            _month = widget.today.month;
                          }
                        }),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.4,
              children: [
                for (var m = 1; m <= 12; m++)
                  _MonthTile(
                    key: DateJumpSheet.monthKey(m),
                    name: DateFormat.MMM(locale).format(DateTime(_year, m)),
                    days: _days[_ym(_year, m)]?.length ?? 0,
                    selected: m == _month,
                    onTap: _future(_year, m)
                        ? null
                        : () {
                            if (!widget.pickDay) {
                              _done(DateJump(_year, m));
                            } else {
                              setState(() => _month = m);
                            }
                          },
                  ),
              ],
            ),
            if (widget.pickDay && _month != null) ...[
              const SizedBox(height: 12),
              _DayGrid(
                year: _year,
                month: _month!,
                withPages: _days[_ym(_year, _month!)] ?? const {},
                today: widget.today,
                onPick: (d) => _done(DateJump(_year, _month!, d)),
              ),
            ],
            if (widget.pickDay) ...[
              const SizedBox(height: 12),
              FilledButton.tonal(
                key: DateJumpSheet.showKey,
                style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () => _done(DateJump(_year, _month)),
                child: Text(
                  _month == null
                      ? l10n.jumpWholeYear(
                          DateFormat.y(locale).format(DateTime(_year)),
                        )
                      : l10n.jumpWholeMonth(
                          DateFormat.yMMMM(locale)
                              .format(DateTime(_year, _month!)),
                        ),
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                l10n.jumpHint,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthTile extends StatelessWidget {
  const _MonthTile({
    super.key,
    required this.name,
    required this.days,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final int days;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final off = onTap == null;
    final fg = selected
        ? scheme.onPrimary
        : off
        ? scheme.onSurface.withValues(alpha: .35)
        : scheme.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      enabled: !off,
      label: l10n.jumpMonthLabel(name, l10n.jumpDays(days)),
      excludeSemantics: true,
      child: Material(
        color: selected
            ? scheme.primary
            : days > 0
            ? scheme.primaryContainer.withValues(alpha: .55)
            : scheme.surfaceContainerHighest.withValues(alpha: .5),
        borderRadius: Brand.signature(12),
        child: InkWell(
          borderRadius: Brand.signature(12),
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                name,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (days > 0)
                Text(
                  l10n.jumpDays(days),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(color: fg),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayGrid extends StatelessWidget {
  const _DayGrid({
    required this.year,
    required this.month,
    required this.withPages,
    required this.today,
    required this.onPick,
  });

  final int year;
  final int month;
  final Set<int> withPages;
  final DateTime today;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final material = MaterialLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final first = material.firstDayOfWeekIndex;
    final lead = (DateTime(year, month).weekday % 7 - first) % 7;
    final count = DateTime(year, month + 1, 0).day;
    return Column(
      children: [
        ExcludeSemantics(
          child: Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Text(
                    material.narrowWeekdays[(first + i) % 7],
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (var i = 0; i < lead; i++) const SizedBox.shrink(),
            for (var d = 1; d <= count; d++)
              _day(context, d, DateTime(year, month, d).isAfter(today), locale),
          ],
        ),
      ],
    );
  }

  Widget _day(BuildContext context, int d, bool future, String locale) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final has = withPages.contains(d);
    return Semantics(
      button: true,
      enabled: !future,
      label: DateFormat.yMMMMd(locale).format(DateTime(year, month, d)),
      excludeSemantics: true,
      child: InkResponse(
        key: DateJumpSheet.dayKey(d),
        onTap: future ? null : () => onPick(d),
        radius: 22,
        child: Center(
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: has
                ? BoxDecoration(
                    color: scheme.primaryContainer,
                    shape: BoxShape.circle,
                  )
                : null,
            child: Text(
              '$d',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: has ? FontWeight.w800 : FontWeight.w400,
                color: future
                    ? scheme.onSurface.withValues(alpha: .3)
                    : has
                    ? scheme.onPrimaryContainer
                    : scheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
