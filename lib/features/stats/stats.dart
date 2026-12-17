// © 2026 G-SS CO.,LTD
import '../../data/db/app_database.dart';
import '../insights/streak.dart';

/// SVC-06 stats for SCR-12, computed on device only (DEC-05).
class StatsSummary {
  const StatsSummary({
    required this.totalPages,
    required this.moodCounts,
    required this.weeks,
    required this.bestStreak,
  });

  /// Live pages of all time (the < 3 hint, ITEM-SCR12-06).
  final int totalPages;

  /// Pages per mood level 1..5 in the range (index 0 = level 1). Both modes
  /// share the 1-5 scale (RULE-01).
  final List<int> moodCounts;

  /// Rolling 7-day weeks ending today, oldest first.
  final List<WeekCount> weeks;

  /// Longest streak ever (SK-010 rules, same as Today).
  final int bestStreak;

  /// ITEM-SCR12-06: charts need at least 3 pages.
  bool get enough => totalPages >= 3;
}

class WeekCount {
  const WeekCount(this.start, this.pages);

  /// First day of the 7-day window.
  final DateTime start;
  final int pages;
}

/// Weeks shown for a range: the range in whole weeks, at least 4 so the
/// BR-03 habit (≥ 4 pages a week) has context.
int weeksFor(int rangeDays) {
  final w = (rangeDays + 6) ~/ 7;
  return w < 4 ? 4 : w;
}

StatsSummary computeStats(
  List<EntryRow> live,
  DateTime now, {
  required int rangeDays,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final from = localDateKey(today.subtract(Duration(days: rangeDays - 1)));
  final to = localDateKey(today);
  final moods = List<int>.filled(5, 0);
  final perDay = <String, int>{};
  for (final e in live) {
    perDay.update(e.localDate, (n) => n + 1, ifAbsent: () => 1);
    if (e.localDate.compareTo(from) >= 0 && e.localDate.compareTo(to) <= 0) {
      moods[e.mood.clamp(1, 5) - 1]++;
    }
  }
  final n = weeksFor(rangeDays);
  final weeks = <WeekCount>[];
  for (var w = n - 1; w >= 0; w--) {
    final start = today.subtract(Duration(days: w * 7 + 6));
    var pages = 0;
    for (var d = 0; d < 7; d++) {
      pages += perDay[localDateKey(start.add(Duration(days: d)))] ?? 0;
    }
    weeks.add(WeekCount(start, pages));
  }
  return StatsSummary(
    totalPages: live.length,
    moodCounts: moods,
    weeks: weeks,
    bestStreak: bestStreak(perDay.keys),
  );
}

DateTime _parse(String key) {
  final p = key.split('-').map(int.parse).toList();
  return DateTime.utc(p[0], p[1], p[2]);
}

/// Longest run of days with pages where one missed day is forgiven when no
/// other forgiven miss lies within the 7 days before it (RULE-02, SK-010).
/// Two missed days in a row end a run.
int bestStreak(Iterable<String> datesWithPages) {
  final days = datesWithPages.map(_parse).toSet().toList()..sort();
  var best = 0;
  var run = 0;
  var sinceSkip = 0; // pages after the last forgiven miss
  DateTime? prev;
  DateTime? lastSkip;
  for (final d in days) {
    final gap = prev == null ? 0 : d.difference(prev).inDays;
    if (gap == 1) {
      run++;
      sinceSkip++;
    } else if (gap == 2) {
      final miss = prev!.add(const Duration(days: 1));
      if (lastSkip == null || miss.difference(lastSkip).inDays >= 7) {
        run++;
      } else {
        // Too close to the last forgiven miss: the run restarts just after it.
        run = sinceSkip + 1;
      }
      lastSkip = miss;
      sinceSkip = 1;
    } else {
      run = 1;
      sinceSkip = 1;
      lastSkip = null;
    }
    if (run > best) best = run;
    prev = d;
  }
  return best;
}
