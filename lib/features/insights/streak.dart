// © 2026 G-SS CO.,LTD
/// SVC-06 streak (RULE-02, SK-010): consecutive days with at least one page,
/// with 1 missed day allowed in any 7 days. Reused by Today, Stats and the widget.
library;

/// Local calendar date as `yyyy-MM-dd` (the entry.local_date format).
String localDateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

DateTime _parse(String key) {
  final p = key.split('-').map(int.parse).toList();
  return DateTime.utc(p[0], p[1], p[2]);
}

class Streak {
  const Streak(this.days, {this.skipUsed = false});

  /// Days with at least one page inside the current streak.
  final int days;

  /// True when the streak is alive only thanks to a skip day in the last 7 days.
  final bool skipUsed;

  static const none = Streak(0);

  @override
  bool operator ==(Object other) =>
      other is Streak && other.days == days && other.skipUsed == skipUsed;

  @override
  int get hashCode => Object.hash(days, skipUsed);

  @override
  String toString() => 'Streak($days, skipUsed: $skipUsed)';
}

/// Computes the current streak from the dates that have pages.
///
/// Today without a page is still open, so it never breaks the streak. Walking back
/// from today, a single missed day is forgiven when no other missed day was
/// forgiven within the 6 days after it (at most 1 miss per 7 days). Two missed
/// days in a row end the streak.
Streak computeStreak(Iterable<String> datesWithPages, DateTime today) {
  final have = datesWithPages.map(_parse).toSet();
  if (have.isEmpty) return Streak.none;
  final t = DateTime.utc(today.year, today.month, today.day);
  var day = have.contains(t) ? t : t.subtract(const Duration(days: 1));

  var count = 0;
  DateTime? lastSkip; // most recent forgiven miss while walking back
  DateTime? firstSkip; // the forgiven miss closest to today
  while (true) {
    if (have.contains(day)) {
      count++;
    } else {
      final prev = day.subtract(const Duration(days: 1));
      final within7 = lastSkip != null && lastSkip.difference(day).inDays < 7;
      if (count == 0 && !have.contains(prev)) break; // nothing recent at all
      if (within7 || !have.contains(prev)) break;
      lastSkip = day;
      firstSkip ??= day;
    }
    day = day.subtract(const Duration(days: 1));
  }
  if (count == 0) return Streak.none;
  final skipUsed = firstSkip != null && t.difference(firstSkip).inDays < 7;
  return Streak(count, skipUsed: skipUsed);
}
