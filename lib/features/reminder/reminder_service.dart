// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import '../../data/repos/entry_repository.dart';
import '../../data/repos/settings_repository.dart';
import '../../l10n/gen/app_localizations.dart';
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
    await rearm();
  }

  Future<void> disable() async {
    await settings.delete(timeKey);
    await notifications.cancelAll();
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
    // Fixed copy in the app language (English only for release 1).
    final l10n = lookupAppLocalizations(const Locale('en'));
    for (var i = 0; i < daysAhead + 1; i++) {
      final day = today.add(Duration(days: i));
      final at = DateTime(day.year, day.month, day.day, t.hour, t.minute);
      if (i == 0 && (wroteToday || !at.isAfter(now))) continue;
      await notifications.scheduleAt(
        i,
        at,
        text: l10n.notifPrompt,
        channelName: l10n.settingsReminder,
      );
    }
  }
}
