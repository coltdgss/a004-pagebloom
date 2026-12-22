// © 2026 G-SS CO.,LTD
// A004-T-021: FN-11 daily reminder (SVC-08, BAT-03) and SCR-20 pre-prompt.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/core/gss/screens/permission_prompt.dart';
import 'package:pagebloom/features/reminder/notification_ports.dart';
import 'package:pagebloom/features/reminder/reminder_service.dart';
import 'package:pagebloom/features/settings/settings_screen.dart';
import 'package:pagebloom/core/gss/screens/jelly_switch.dart';

import '../shell/shell_test.dart' show loadBrandFont;
import 'reminder_fakes.dart';

const reminderLines = [
  "Time for today's page",
  'A minute for your page?',
  'How was today? Jot one line.',
  'Your page is waiting for you.',
  'One small note before bed?',
];

void main() {
  setUpAll(loadBrandFont);

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  group('ReminderService', () {
    testWidgets('arms today and the next 7 days with fixed text only', (
      tester,
    ) async {
      final h = ReminderHarness();
      addTearDown(h.db.close);
      await h.addPage(daysAgo: 1, body: 'my secret day');
      await h.reminder.enable(const TimeOfDay(hour: 20, minute: 0));

      expect(await h.settings.read(ReminderService.timeKey), '20:00');
      final s = h.notifications.scheduled;
      expect(s, hasLength(8));
      expect(s.first.at, at(0, 20));
      expect(s.last.at, at(7, 20));
      // CR-028: fixed lines that rotate by day, never diary content.
      expect({for (final n in s) n.text}.length, greaterThan(1));
      for (final n in s) {
        expect(reminderLines, contains(n.text));
        expect(n.text.contains('secret'), isFalse);
        expect(n.channelName, 'Daily reminder');
      }
    });

    testWidgets('skips today once a page exists or the time has passed', (
      tester,
    ) async {
      final h = ReminderHarness();
      addTearDown(h.db.close);
      await h.reminder.enable(const TimeOfDay(hour: 9, minute: 30));
      expect(h.notifications.scheduled.first.at, at(1, 9, 30)); // 10:00 now

      await h.reminder.enable(const TimeOfDay(hour: 21, minute: 0));
      expect(h.notifications.scheduled.first.at, at(0, 21));
      await h.addPage();
      await h.reminder.rearm();
      expect(h.notifications.scheduled, hasLength(7));
      expect(h.notifications.scheduled.first.at, at(1, 21));
    });

    testWidgets('no permission or off: nothing armed', (tester) async {
      final h = ReminderHarness(state: NotifyStatus.denied);
      addTearDown(h.db.close);
      await h.reminder.enable(const TimeOfDay(hour: 20, minute: 0));
      expect(h.notifications.scheduled, isEmpty);

      h.notifications.state = NotifyStatus.granted;
      await h.reminder.rearm();
      expect(h.notifications.scheduled, isNotEmpty);
      await h.reminder.disable();
      expect(h.notifications.scheduled, isEmpty);
      expect(await h.settings.read(ReminderService.timeKey), isNull);
      expect(await h.reminder.time(), isNull);
    });

    test('time parsing rejects junk', () {
      expect(
        ReminderService.parse('7:05'),
        const TimeOfDay(hour: 7, minute: 5),
      );
      expect(ReminderService.parse('24:00'), isNull);
      expect(ReminderService.parse('ab'), isNull);
      expect(
        ReminderService.format(const TimeOfDay(hour: 7, minute: 5)),
        '07:05',
      );
    });
  });

  group('Settings reminder row and SCR-20', () {
    testWidgets('granted: pick a time, row shows it; switch off clears', (
      tester,
    ) async {
      phone(tester);
      final h = ReminderHarness();
      addTearDown(h.db.close);
      await h.service.skipWelcome();
      await h.pumpReminder(tester);

      await tester.scrollUntilVisible(find.text('Daily reminder'), 100);
      await tester.pumpAndSettle();
      expect(find.text('Habits'), findsOneWidget);
      await tester.tap(find.text('Daily reminder'));
      await tester.pumpAndSettle();
      expect(h.picks, 1);
      expect(find.text('8:00 PM'), findsOneWidget);
      expect(find.byType(GssPermissionPrompt), findsNothing);
      expect(h.notifications.scheduled, hasLength(8));
      await expectLater(
        find.byType(SettingsScreen),
        matchesGoldenFile('../../../docs/screens/T-021/scr13_reminder_on.png'),
      );

      await tester.tap(
        find.descendant(
          of: find.byKey(SettingsScreen.reminderKey),
          matching: find.byType(GssJellySwitch),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('8:00 PM'), findsNothing);
      expect(h.notifications.scheduled, isEmpty);
      expect(await h.reminder.time(), isNull);
      await finish(tester);
    });

    testWidgets('cancelled picker keeps the reminder off', (tester) async {
      phone(tester);
      final h = ReminderHarness()..pick = null;
      addTearDown(h.db.close);
      await h.service.skipWelcome();
      await h.pumpReminder(tester);
      await tester.scrollUntilVisible(find.text('Daily reminder'), 100);
      await tester.tap(find.text('Daily reminder'));
      await tester.pumpAndSettle();
      expect(await h.reminder.time(), isNull);
      expect(h.notifications.scheduled, isEmpty);
      await finish(tester);
    });

    testWidgets('askable: pre-prompt first, Allow opens the system prompt', (
      tester,
    ) async {
      phone(tester);
      final h = ReminderHarness(
        state: NotifyStatus.askable,
        afterRequest: NotifyStatus.granted,
      );
      addTearDown(h.db.close);
      await h.service.skipWelcome();
      await h.pumpReminder(tester);
      await tester.scrollUntilVisible(find.text('Daily reminder'), 100);
      await tester.tap(find.text('Daily reminder'));
      await tester.pumpAndSettle();

      expect(find.text('Get a gentle nudge at 8:00 PM'), findsOneWidget);
      expect(
        find.text('Only the time is shown, never your pages.'),
        findsOneWidget,
      );
      expect(h.notifications.requests, 0); // nothing asked before our screen
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../../../docs/screens/T-021/scr20_preprompt.png'),
      );
      await tester.tap(find.byKey(GssPermissionPrompt.allowKey));
      await tester.pumpAndSettle();
      expect(h.notifications.requests, 1);
      expect(find.text('8:00 PM'), findsOneWidget);
      expect(h.notifications.scheduled, hasLength(8));
      await finish(tester);
    });

    testWidgets('askable: Not now keeps the reminder off, no system prompt', (
      tester,
    ) async {
      phone(tester);
      final h = ReminderHarness(state: NotifyStatus.askable);
      addTearDown(h.db.close);
      await h.service.skipWelcome();
      await h.pumpReminder(tester);
      await tester.scrollUntilVisible(find.text('Daily reminder'), 100);
      await tester.tap(find.text('Daily reminder'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(GssPermissionPrompt.notNowKey));
      await tester.pumpAndSettle();
      expect(h.notifications.requests, 0);
      expect(await h.reminder.time(), isNull);
      expect(find.text('8:00 PM'), findsNothing);
      await finish(tester);
    });

    testWidgets('denied: MSG-I-07 with Open settings, reminder stays off', (
      tester,
    ) async {
      phone(tester);
      final h = ReminderHarness(state: NotifyStatus.denied);
      addTearDown(h.db.close);
      await h.service.skipWelcome();
      await h.pumpReminder(tester);
      await tester.scrollUntilVisible(find.text('Daily reminder'), 100);
      await tester.tap(find.text('Daily reminder'));
      await tester.pumpAndSettle();
      expect(
        find.text('Turn on notifications in Settings to get reminders.'),
        findsOneWidget,
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../../../docs/screens/T-021/scr20_denied.png'),
      );
      await tester.tap(find.text('Open settings'));
      await tester.pumpAndSettle();
      expect(h.notifications.settingsOpened, 1);
      expect(await h.reminder.time(), isNull);
      // The rest of Settings still works.
      expect(find.text('Trash'), findsOneWidget);
      await finish(tester);
    });
  });
}
