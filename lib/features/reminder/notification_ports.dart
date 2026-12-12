// © 2026 G-SS CO.,LTD
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// POST_NOTIFICATIONS state. `granted` also covers Android 12 and lower, where
/// there is no runtime permission (SCR-20 is skipped).
enum NotifyStatus { granted, askable, denied }

/// Local notifications behind a port so tests never touch the plugin.
abstract class NotificationPort {
  Future<NotifyStatus> status();

  /// The system prompt (EVT-SCR20-01). Returns the state afterwards.
  Future<NotifyStatus> request();
  Future<void> openSettings();

  /// One reminder at [at] (local time). [text] is fixed copy only (RULE-07).
  Future<void> scheduleAt(
    int id,
    DateTime at, {
    required String text,
    required String channelName,
  });
  Future<void> cancelAll();
}

/// flutter_local_notifications + permission_handler (BAT-03).
class SystemNotifications implements NotificationPort {
  SystemNotifications([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  static const channelId = 'daily_reminder';

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } on Object {
      // Unknown zone name: keep UTC; the reminder may shift by the offset.
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_stat_pagebloom'),
      ),
    );
    _ready = true;
  }

  static NotifyStatus _map(PermissionStatus s) {
    if (s.isGranted || s.isLimited || s.isProvisional) {
      return NotifyStatus.granted;
    }
    if (s.isPermanentlyDenied || s.isRestricted) return NotifyStatus.denied;
    return NotifyStatus.askable;
  }

  @override
  Future<NotifyStatus> status() async =>
      _map(await Permission.notification.status);

  @override
  Future<NotifyStatus> request() async =>
      _map(await Permission.notification.request());

  @override
  Future<void> openSettings() async {
    await openAppSettings();
  }

  @override
  Future<void> scheduleAt(
    int id,
    DateTime at, {
    required String text,
    required String channelName,
  }) async {
    await _init();
    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: tz.TZDateTime(
        tz.local,
        at.year,
        at.month,
        at.day,
        at.hour,
        at.minute,
      ),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(channelId, channelName),
      ),
      // Inexact: no SCHEDULE_EXACT_ALARM permission; a few minutes late is fine.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: text,
    );
  }

  @override
  Future<void> cancelAll() async {
    await _init();
    await _plugin.cancelAll();
  }
}
