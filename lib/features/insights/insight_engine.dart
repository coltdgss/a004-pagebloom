// © 2026 G-SS CO.,LTD
/// FN-23 insights engine (CR-013, RULE-13). Pure statistics on page metadata:
/// dates, times, moods, mode, whether a photo or scan is attached and tag names.
/// [PageFact] has no body field, so the engine cannot read diary text.
library;

import '../stats/stats.dart' show bestStreak;
import 'streak.dart';

/// Metadata of one live page. Never holds body text (RULE-13, AC FN23-05).
class PageFact {
  const PageFact({
    required this.id,
    required this.createdAt,
    required this.localDate,
    required this.mode,
    required this.mood,
    this.hasPhoto = false,
    this.tags = const {},
  });

  final String id;

  /// Local time the page was created.
  final DateTime createdAt;

  /// `yyyy-MM-dd` in the user's zone.
  final String localDate;

  /// `work` or `personal`.
  final String mode;

  /// 1..5.
  final int mood;
  final bool hasPhoto;
  final Set<String> tags;
}

enum InsightKind {
  onThisDay,
  milestonePages,
  milestoneStreak,
  backoff,
  monthRecap,
  weekRecap,
  reminderTime,
  weekdayQuiet,
  moodWeekday,
  moodTag,
  moodMode,
  moodPhotos,
}

/// What the card's button does.
enum InsightAction { none, moveReminder, openPage, pickTime, write }

/// One insight candidate. [params] hold only numbers, dates, weekday numbers,
/// a mood level/mode or a user tag name; the UI turns them into ARB text.
class Insight {
  const Insight(
    this.kind, {
    this.action = InsightAction.none,
    this.params = const {},
  });

  final InsightKind kind;
  final InsightAction action;
  final Map<String, Object> params;

  /// Higher shows first; the order of [InsightKind] is the priority.
  int get priority => InsightKind.values.length - kind.index;

  @override
  String toString() => 'Insight($kind, $action, $params)';
}

/// Inputs besides the pages.
class InsightContext {
  const InsightContext({
    required this.now,
    this.reminderMinutes,
    this.backoff = false,
  });

  final DateTime now;

  /// Reminder time as minutes after midnight, or null when off.
  final int? reminderMinutes;

  /// RULE-14 back-off is active.
  final bool backoff;
}

/// Thresholds stated in one place (RULE-13: each kind needs minimum data).
abstract final class InsightRules {
  static const milestones = [7, 30, 100, 365];
  static const reminderSample = 14;
  static const reminderMinPages = 5;
  static const reminderGapMinutes = 60;
  static const patternMinDays = 28;
  static const weekdayMinPages = 3;
  static const tagMinPages = 4;
  static const tagShareGood = .75;
  static const groupMinPages = 4;
  static const moodLift = .5;
  static const cooldownDays = 14;
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime _parse(String key) {
  final p = key.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

double _avg(Iterable<int> xs) {
  var n = 0, s = 0;
  for (final x in xs) {
    n++;
    s += x;
  }
  return n == 0 ? 0 : s / n;
}

/// All current insight candidates, highest priority first. Negative patterns
/// are never produced (RULE-13, AC FN23-02).
List<Insight> computeInsights(List<PageFact> pages, InsightContext ctx) {
  final out = <Insight>[];
  final today = _day(ctx.now);
  final todayKey = localDateKey(today);
  final dates = pages.map((p) => p.localDate).toSet();

  // On this day last year (AC FN23-04). 29 Feb has no twin.
  if (!(today.month == 2 && today.day == 29)) {
    final key = localDateKey(DateTime(today.year - 1, today.month, today.day));
    final hit = pages.where((p) => p.localDate == key).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (hit.isNotEmpty) {
      out.add(
        Insight(
          InsightKind.onThisDay,
          action: InsightAction.openPage,
          params: {'entryId': hit.first.id},
        ),
      );
    }
  }

  // Milestones reached today.
  if (dates.contains(todayKey)) {
    final total = pages.length;
    final todayCount = pages.where((p) => p.localDate == todayKey).length;
    for (final m in InsightRules.milestones) {
      if (total >= m && total - todayCount < m) {
        out.add(Insight(InsightKind.milestonePages, params: {'count': m}));
        break;
      }
    }
    final before = bestStreak(dates.where((d) => d != todayKey));
    final now = bestStreak(dates);
    if (now > before && now >= 3) {
      out.add(Insight(InsightKind.milestoneStreak, params: {'count': now}));
    }
  }

  if (ctx.backoff && ctx.reminderMinutes != null) {
    out.add(const Insight(InsightKind.backoff, action: InsightAction.pickTime));
  }

  // Month recap on the 1st to 3rd (AC FN23-03).
  if (today.day <= 3) {
    final prev = DateTime(today.year, today.month - 1);
    final inMonth = pages.where((p) {
      final d = _parse(p.localDate);
      return d.year == prev.year && d.month == prev.month;
    }).toList();
    if (inMonth.isNotEmpty) {
      out.add(
        Insight(
          InsightKind.monthRecap,
          params: {
            'month': prev,
            'count': inMonth.length,
            'days': _bestDays(inMonth),
          },
        ),
      );
    }
  }

  // Week recap on Sunday (this week) and Monday (last 7 days).
  if (today.weekday == DateTime.sunday || today.weekday == DateTime.monday) {
    final end = today.weekday == DateTime.sunday
        ? today
        : today.subtract(const Duration(days: 1));
    final start = end.subtract(const Duration(days: 6));
    final week = pages.where((p) {
      final d = _parse(p.localDate);
      return !d.isBefore(start) && !d.isAfter(end);
    }).toList();
    if (week.isNotEmpty) {
      final counts = <int, int>{};
      final modes = <String, int>{};
      for (final p in week) {
        counts.update(p.mood, (n) => n + 1, ifAbsent: () => 1);
        modes.update(p.mode, (n) => n + 1, ifAbsent: () => 1);
      }
      final mood =
          (counts.entries.toList()..sort(
                (a, b) => b.value != a.value
                    ? b.value.compareTo(a.value)
                    : b.key.compareTo(a.key),
              ))
              .first
              .key;
      final mode =
          (modes.entries.toList()..sort((a, b) => b.value.compareTo(a.value)))
              .first
              .key;
      out.add(
        Insight(
          InsightKind.weekRecap,
          params: {'count': week.length, 'mood': mood, 'mode': mode},
        ),
      );
    }
  }

  // Reminder fit (AC FN23-01).
  final rem = ctx.reminderMinutes;
  if (rem != null && !ctx.backoff) {
    final recent = [...pages]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final sample = recent.take(InsightRules.reminderSample).toList();
    if (sample.length >= InsightRules.reminderMinPages) {
      final mins =
          sample.map((p) => p.createdAt.hour * 60 + p.createdAt.minute).toList()
            ..sort();
      final median = mins[mins.length ~/ 2];
      final rounded = ((median + 15) ~/ 30 * 30) % (24 * 60);
      if ((rounded - rem).abs() >= InsightRules.reminderGapMinutes) {
        out.add(
          Insight(
            InsightKind.reminderTime,
            action: InsightAction.moveReminder,
            params: {'minutes': rounded},
          ),
        );
      }
    }
  }

  // Weekly rhythm gap, shown on that weekday: 4 full weeks before today.
  final windowStart = today.subtract(const Duration(days: 28));
  final windowDates = dates
      .map(_parse)
      .where((d) => !d.isBefore(windowStart) && d.isBefore(today))
      .toList();
  final firstDate = pages.isEmpty
      ? today
      : pages
            .map((p) => _parse(p.localDate))
            .reduce((a, b) => a.isBefore(b) ? a : b);
  final spanDays = today.difference(firstDate).inDays;
  if (spanDays >= InsightRules.patternMinDays) {
    final perWeekday = <int, int>{};
    for (final d in windowDates) {
      perWeekday.update(d.weekday, (n) => n + 1, ifAbsent: () => 1);
    }
    final strong = perWeekday.values.where((n) => n >= 2).length;
    if ((perWeekday[today.weekday] ?? 0) == 0 && strong >= 3) {
      out.add(
        Insight(
          InsightKind.weekdayQuiet,
          action: InsightAction.write,
          params: {'weekday': today.weekday},
        ),
      );
    }
  }

  // Mood patterns: positive or neutral only (AC FN23-02).
  if (spanDays >= InsightRules.patternMinDays && pages.length >= 8) {
    final overall = _avg(pages.map((p) => p.mood));
    int? bestDay;
    var bestAvg = overall + InsightRules.moodLift;
    for (var wd = 1; wd <= 7; wd++) {
      final ms = pages
          .where((p) => _parse(p.localDate).weekday == wd)
          .map((p) => p.mood)
          .toList();
      if (ms.length < InsightRules.weekdayMinPages) continue;
      final a = _avg(ms);
      if (a >= bestAvg) {
        bestAvg = a;
        bestDay = wd;
      }
    }
    if (bestDay != null) {
      out.add(Insight(InsightKind.moodWeekday, params: {'weekday': bestDay}));
    }
  }

  final byTag = <String, List<int>>{};
  for (final p in pages) {
    for (final t in p.tags) {
      byTag.putIfAbsent(t, () => []).add(p.mood);
    }
  }
  final goodTags =
      byTag.entries
          .where(
            (e) =>
                e.value.length >= InsightRules.tagMinPages &&
                e.value.where((m) => m >= 4).length / e.value.length >=
                    InsightRules.tagShareGood,
          )
          .toList()
        ..sort(
          (a, b) => b.value.length != a.value.length
              ? b.value.length.compareTo(a.value.length)
              : a.key.compareTo(b.key),
        );
  if (goodTags.isNotEmpty) {
    out.add(Insight(InsightKind.moodTag, params: {'tag': goodTags.first.key}));
  }

  final work = pages.where((p) => p.mode == 'work').map((p) => p.mood).toList();
  final personal = pages
      .where((p) => p.mode == 'personal')
      .map((p) => p.mood)
      .toList();
  if (work.length >= InsightRules.groupMinPages &&
      personal.length >= InsightRules.groupMinPages) {
    final d = _avg(personal) - _avg(work);
    if (d.abs() >= InsightRules.moodLift) {
      out.add(
        Insight(
          InsightKind.moodMode,
          params: {'brighter': d > 0 ? 'personal' : 'work'},
        ),
      );
    }
  }

  final withPhoto = pages.where((p) => p.hasPhoto).map((p) => p.mood).toList();
  final without = pages.where((p) => !p.hasPhoto).map((p) => p.mood).toList();
  if (withPhoto.length >= InsightRules.groupMinPages &&
      without.length >= InsightRules.groupMinPages &&
      _avg(withPhoto) - _avg(without) >= InsightRules.moodLift) {
    out.add(const Insight(InsightKind.moodPhotos));
  }

  out.sort((a, b) => b.priority.compareTo(a.priority));
  return out;
}

/// `weekends`, `weekdays` or a weekday number (1..7) as a String, for the
/// month recap.
String _bestDays(List<PageFact> month) {
  final we = month
      .where((p) => _parse(p.localDate).weekday >= DateTime.saturday)
      .map((p) => p.mood)
      .toList();
  final wd = month
      .where((p) => _parse(p.localDate).weekday < DateTime.saturday)
      .map((p) => p.mood)
      .toList();
  if (we.isNotEmpty && wd.isNotEmpty) {
    if (_avg(we) >= _avg(wd) + .3) return 'weekends';
    if (_avg(wd) >= _avg(we) + .3) return 'weekdays';
  }
  final per = <int, List<int>>{};
  for (final p in month) {
    per.putIfAbsent(_parse(p.localDate).weekday, () => []).add(p.mood);
  }
  final best = per.entries.toList()
    ..sort((a, b) {
      final c = _avg(b.value).compareTo(_avg(a.value));
      return c != 0 ? c : b.value.length.compareTo(a.value.length);
    });
  return '${best.first.key}';
}

/// RULE-14: consecutive ignored reminder days ending yesterday. A day is ignored
/// when no page was saved on it (a page before the reminder time cancels that
/// day's reminder, so it is not ignored either). Days before
/// [since] (when the reminder was turned on) do not count. A page today resets.
int ignoredReminderDays({
  required List<DateTime> createdAt,
  required DateTime since,
  required DateTime now,
}) {
  final today = _day(now);
  final answered = <DateTime>{};
  for (final c in createdAt) {
    final d = _day(c);
    if (d == today) return 0;
    answered.add(d);
  }
  var n = 0;
  var d = today.subtract(const Duration(days: 1));
  final start = _day(since);
  while (!d.isBefore(start) && !answered.contains(d)) {
    n++;
    d = d.subtract(const Duration(days: 1));
    if (n > 60) break;
  }
  return n;
}
