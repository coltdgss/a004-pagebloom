// © 2026 G-SS CO.,LTD
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/reminder/notification_ports.dart';
import 'package:pagebloom/features/reminder/reminder_service.dart';

import '../settings/settings_fakes.dart';
import '../today/today_fakes.dart';

/// One scheduled notification as the system would show it.
class Scheduled {
  Scheduled(this.id, this.at, this.text, this.channelName);
  final int id;
  final DateTime at;
  final String text;
  final String channelName;
}

/// Records what the app asks of the notification system.
class FakeNotifications implements NotificationPort {
  FakeNotifications({this.state = NotifyStatus.granted, this.afterRequest});

  NotifyStatus state;

  /// What the system prompt returns; null keeps [state].
  NotifyStatus? afterRequest;
  final scheduled = <Scheduled>[];
  int requests = 0;
  int settingsOpened = 0;

  @override
  Future<NotifyStatus> status() async => state;

  @override
  Future<NotifyStatus> request() async {
    requests++;
    if (afterRequest != null) state = afterRequest!;
    return state;
  }

  @override
  Future<void> openSettings() async => settingsOpened++;

  @override
  Future<void> scheduleAt(
    int id,
    DateTime at, {
    required String text,
    required String channelName,
  }) async => scheduled.add(Scheduled(id, at, text, channelName));

  @override
  Future<void> cancelAll() async => scheduled.clear();
}

/// Settings with a reminder service on fake notifications.
class ReminderHarness extends SettingsHarness {
  ReminderHarness({
    NotifyStatus state = NotifyStatus.granted,
    this.afterRequest,
  }) : notifications = FakeNotifications(
         state: state,
         afterRequest: afterRequest,
       );

  final NotifyStatus? afterRequest;
  final FakeNotifications notifications;
  late final reminder = ReminderService(
    settings: settings,
    entries: reader,
    notifications: notifications,
    clock: () => now,
  );

  /// The time the user picks in the dial; null = cancel.
  TimeOfDay? pick = const TimeOfDay(hour: 20, minute: 0);
  int picks = 0;

  Future<void> pumpReminder(WidgetTester tester) => pumpSettings(
    tester,
    reminder: reminder,
    pickTime: (_, _) async {
      picks++;
      return pick;
    },
  );
}

DateTime at(int dayOffset, int hour, [int minute = 0]) => DateTime(
  testNow.year,
  testNow.month,
  testNow.day + dayOffset,
  hour,
  minute,
);
