// © 2026 G-SS CO.,LTD
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/brand.dart';

/// SCR-07 ITEM-02 Work layouts (FN-05). Stored in TBL-01.layout_id. Section labels
/// come from ARB (`layout.*.*`); CR-008 item 3 proposes the missing ones.
enum WorkLayout {
  dailyLog('daily_log'),
  meetingNote('meeting_note'),
  checklist('checklist'),
  weeklyPlan('weekly_plan'),
  projectLog('project_log'),
  blankGrid('blank_grid');

  const WorkLayout(this.id);
  final String id;
}

/// A Work page skeleton: section headings with writing lines (checkbox rows for a
/// checklist, weekday rows for a weekly plan, a dot grid for a blank grid).
class WorkLayoutView extends StatelessWidget {
  const WorkLayoutView({
    super.key,
    required this.layout,
    required this.sections,
    this.progress,
  });

  final WorkLayout layout;

  /// Section headings in order (empty for a blank grid; ignored for a weekly plan
  /// after the first, which is the focus heading).
  final List<String> sections;

  /// Checklist footer such as "1 of 4 done".
  final String? progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final head = theme.textTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.w800,
      color: Brand.navy,
    );
    Widget lines(int n) => Column(
      children: [
        for (var i = 0; i < n; i++)
          Container(
            height: 14,
            margin: const EdgeInsets.only(bottom: 6),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Brand.line)),
            ),
          ),
      ],
    );
    Widget box(bool done) => Container(
      width: 14,
      height: 14,
      margin: const EdgeInsets.only(right: 8, bottom: 6),
      decoration: BoxDecoration(
        color: done ? Brand.mint : null,
        border: Border.all(color: Brand.navy, width: 1.5),
        borderRadius: BorderRadius.circular(4),
      ),
    );
    Widget checks(int n, {int done = 0}) => Column(
      children: [
        for (var i = 0; i < n; i++)
          Row(
            children: [
              box(i < done),
              Expanded(child: lines(1)),
            ],
          ),
      ],
    );

    final children = <Widget>[];
    switch (layout) {
      case WorkLayout.dailyLog:
        for (final s in sections) {
          children
            ..add(Text(s, style: head))
            ..add(const SizedBox(height: 4))
            ..add(lines(2))
            ..add(const SizedBox(height: 8));
        }
      case WorkLayout.meetingNote:
        for (final (i, s) in sections.indexed) {
          children
            ..add(Text(s, style: head))
            ..add(const SizedBox(height: 4))
            ..add(i == 2 ? checks(2) : lines(i == 1 ? 3 : 1))
            ..add(const SizedBox(height: 8));
        }
      case WorkLayout.checklist:
        for (final (i, s) in sections.indexed) {
          children
            ..add(Text(s, style: head))
            ..add(const SizedBox(height: 4))
            ..add(checks(i == 0 ? 3 : 2, done: i == 0 ? 1 : 0))
            ..add(const SizedBox(height: 8));
        }
        if (progress != null) {
          children.add(Text(progress!, style: theme.textTheme.labelMedium));
        }
      case WorkLayout.weeklyPlan:
        if (sections.isNotEmpty) {
          children
            ..add(Text(sections.first, style: head))
            ..add(lines(1))
            ..add(const SizedBox(height: 4));
        }
        final locale = Localizations.localeOf(context).toLanguageTag();
        final monday = DateTime(2026, 12, 7); // any Monday
        for (var d = 0; d < 7; d++) {
          children.add(
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                SizedBox(
                  width: 44,
                  child: Text(
                    DateFormat.E(locale).format(monday.add(Duration(days: d))),
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Expanded(child: lines(1)),
              ],
            ),
          );
        }
      case WorkLayout.projectLog:
        for (final (i, s) in sections.indexed) {
          children
            ..add(Text(s, style: head))
            ..add(const SizedBox(height: 4))
            ..add(i == 0 ? _StatusPills() : lines(i == 3 ? 1 : 2))
            ..add(const SizedBox(height: 8));
        }
      case WorkLayout.blankGrid:
        children.add(
          const SizedBox(
            height: 220,
            child: CustomPaint(painter: _DotGrid(), size: Size.infinite),
          ),
        );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

class _StatusPills extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final c in [Brand.mint, Brand.yellow, Brand.pink])
        Container(
          width: 28,
          height: 12,
          margin: const EdgeInsets.only(right: 6, bottom: 6),
          decoration: BoxDecoration(
            color: c.withValues(alpha: .6),
            borderRadius: BorderRadius.circular(6),
          ),
        ),
    ],
  );
}

class _DotGrid extends CustomPainter {
  const _DotGrid();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0xFFC9D2DC);
    for (var y = 6.0; y < size.height; y += 16) {
      for (var x = 6.0; x < size.width; x += 16) {
        canvas.drawCircle(Offset(x, y), 1.3, p);
      }
    }
  }

  @override
  bool shouldRepaint(_DotGrid old) => false;
}
