// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import '../../theme/brand.dart';
import '../../theme/glyphs.dart';

/// Month grid for picking a past day (SCR-06 ITEM-02: past only). Drawn with GSS
/// Glyphs because the stock date picker uses an icon font that does not ship.
/// Tapping a day returns it; back or tapping outside cancels.
Future<DateTime?> showPastDatePicker(
  BuildContext context, {
  required DateTime initial,
  required DateTime today,
}) => showDialog<DateTime>(
  context: context,
  builder: (_) => Dialog(
    child: PastDatePicker(initial: initial, today: today),
  ),
);

class PastDatePicker extends StatefulWidget {
  const PastDatePicker({super.key, required this.initial, required this.today});
  final DateTime initial;
  final DateTime today;

  static const prevKey = ValueKey('picker.prev');
  static const nextKey = ValueKey('picker.next');
  static ValueKey<String> dayKey(int day) => ValueKey('picker.day.$day');

  @override
  State<PastDatePicker> createState() => _PastDatePickerState();
}

class _PastDatePickerState extends State<PastDatePicker> {
  late DateTime _month = DateTime(widget.initial.year, widget.initial.month);

  bool get _canGoNext {
    final t = widget.today;
    return _month.isBefore(DateTime(t.year, t.month));
  }

  @override
  Widget build(BuildContext context) {
    final ml = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final t = widget.today;
    final today = DateTime(t.year, t.month, t.day);
    final days = DateUtils.getDaysInMonth(_month.year, _month.month);
    final lead =
        (DateTime(_month.year, _month.month).weekday -
            1 -
            (ml.firstDayOfWeekIndex - 1)) %
        7;
    final weekdays = [
      for (var i = 0; i < 7; i++)
        ml.narrowWeekdays[(ml.firstDayOfWeekIndex + i) % 7],
    ];
    final selected = DateTime(
      widget.initial.year,
      widget.initial.month,
      widget.initial.day,
    );
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              IconButton(
                key: PastDatePicker.prevKey,
                tooltip: ml.previousMonthTooltip,
                onPressed: () => setState(
                  () => _month = DateTime(_month.year, _month.month - 1),
                ),
                icon: const GlyphIcon(GssGlyph.chevronLeft),
              ),
              Expanded(
                child: Text(
                  ml.formatMonthYear(_month),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              IconButton(
                key: PastDatePicker.nextKey,
                tooltip: ml.nextMonthTooltip,
                onPressed: _canGoNext
                    ? () => setState(
                        () => _month = DateTime(_month.year, _month.month + 1),
                      )
                    : null,
                icon: const GlyphIcon(GssGlyph.chevronRight),
              ),
            ],
          ),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final w in weekdays)
                Center(
                  child: ExcludeSemantics(
                    child: Text(w, style: theme.textTheme.labelMedium),
                  ),
                ),
              for (var i = 0; i < lead; i++) const SizedBox.shrink(),
              for (var d = 1; d <= days; d++)
                _Day(
                  date: DateTime(_month.year, _month.month, d),
                  enabled: !DateTime(
                    _month.year,
                    _month.month,
                    d,
                  ).isAfter(today),
                  selected: DateTime(_month.year, _month.month, d) == selected,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({
    required this.date,
    required this.enabled,
    required this.selected,
  });
  final DateTime date;
  final bool enabled;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ml = MaterialLocalizations.of(context);
    return Semantics(
      label: ml.formatFullDate(date),
      button: enabled,
      selected: selected,
      excludeSemantics: true,
      child: InkWell(
        key: PastDatePicker.dayKey(date.day),
        borderRadius: Brand.signature(12),
        onTap: enabled ? () => Navigator.of(context).pop(date) : null,
        child: Container(
          margin: const EdgeInsets.all(2),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? scheme.primary : null,
            borderRadius: Brand.signature(12),
          ),
          child: Text(
            '${date.day}',
            style: TextStyle(
              color: selected
                  ? scheme.onPrimary
                  : enabled
                  ? scheme.onSurface
                  : scheme.onSurface.withValues(alpha: 0.30),
            ),
          ),
        ),
      ),
    );
  }
}
