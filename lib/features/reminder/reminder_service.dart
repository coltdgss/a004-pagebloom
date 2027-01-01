// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import '../../data/repos/entry_repository.dart';
import '../../data/repos/settings_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../insights/insight_engine.dart';
import '../insights/streak.dart';
import 'notification_ports.dart';

/// SVC-08 + BAT-03: the daily reminder. The time lives in TBL-07
/// (`reminder_time`, "HH:mm"); no value means off. The notification text is the
/// fixed `notif.prompt` copy, never diary content (RULE-07, AC FN11-01).
class ReminderService {
  ReminderService({
    required this.settings,
    required this.entries,
    required this.notifications,
    this.clock = DateTime.now,
  });

  final SettingsRepository settings;
  final EntryReader entries;
  final NotificationPort notifications;
  final DateTime Function() clock;

  static const timeKey = 'reminder_time';

  /// Day the reminder was turned on (RULE-14 counts ignored days from here).
  static const sinceKey = 'reminder.since';

  /// RULE-14: ignored days in a row before reminders go to every other day.
  static const backoffAfter = 3;

  /// Days armed ahead; each app start and each save re-arms (BAT-03).
  static const daysAhead = 7;

  Future<TimeOfDay?> time() async => parse(await settings.read(timeKey));

  static TimeOfDay? parse(String? v) {
    if (v == null) return null;
    final parts = v.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h > 23 || m > 59 || h < 0 || m < 0) {
      return null;
    }
    return TimeOfDay(hour: h, minute: m);
  }

  static String format(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> enable(TimeOfDay t) async {
    await settings.write(timeKey, format(t));
    // A new time is a fresh start for RULE-14.
    await settings.write(sinceKey, localDateKey(clock()));
    await rearm();
  }

  Future<void> disable() async {
    await settings.delete(timeKey);
    await settings.delete(sinceKey);
    await notifications.cancelAll();
  }

  /// Minutes after midnight of the reminder, or null when off (FN-23 input).
  Future<int?> minutes() async {
    final t = await time();
    return t == null ? null : t.hour * 60 + t.minute;
  }

  /// RULE-14: true after [backoffAfter] ignored reminder days in a row. Any
  /// page saved today or later restores daily reminders.
  Future<bool> backedOff() async {
    if (await time() == null) return false;
    final now = clock();
    var since = DateTime.tryParse(await settings.read(sinceKey) ?? '');
    if (since == null) {
      // Reminders set before RULE-14 existed: start counting today.
      await settings.write(sinceKey, localDateKey(now));
      return false;
    }
    final from = DateTime(now.year, now.month, now.day - 10);
    if (since.isBefore(from)) since = from;
    final n = ignoredReminderDays(
      createdAt: await entries.createdSince(from),
      since: since,
      now: now,
    );
    return n >= backoffAfter;
  }

  /// Cancels and schedules the next [daysAhead] reminders. Today is skipped
  /// when a page already exists today or the time has passed.
  Future<void> rearm() async {
    final t = await time();
    await notifications.cancelAll();
    if (t == null) return;
    if (await notifications.status() != NotifyStatus.granted) return;
    final now = clock();
    final today = DateTime(now.year, now.month, now.day);
    final wroteToday = (await entries.byLocalDate(localDateKey(now)))
        .isNotEmpty;
    final everyOther = await backedOff();
    // Fixed copy in the app language (English only for release 1).
    final l10n = lookupAppLocalizations(const Locale('en'));
    for (var i = 0; i < daysAhead + 1; i++) {
      final day = today.add(Duration(days: i));
      final at = DateTime(day.year, day.month, day.day, t.hour, t.minute);
      if (i == 0 && (wroteToday || !at.isAfter(now))) continue;
      if (everyOther && i.isOdd) continue;
      await notifications.scheduleAt(
        i,
        at,
        text: reminderLine(l10n, day),
        channelName: l10n.settingsReminder,
      );
    }
  }
}

/// CR-028: the reminder line changes by day so it never reads like a nag.
/// Every line is fixed copy without diary content (RULE-07).
String reminderLine(AppLocalizations l10n, DateTime day) {
  final lines = [
    l10n.notifPrompt,
    l10n.notifPrompt2,
    l10n.notifPrompt3,
    l10n.notifPrompt4,
    l10n.notifPrompt5,
  ];
  final dayNumber = DateTime.utc(
    day.year,
    day.month,
    day.day,
  ).difference(DateTime.utc(2026)).inDays;
  return lines[dayNumber % lines.length];
}
