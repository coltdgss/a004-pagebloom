// © 2026 G-SS CO.,LTD
// A004-T-008: SCR-05 Today, SVC-06 streak (RULE-02, SK-010), states and screenshots.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/data/db/app_database.dart';
import 'package:pagebloom/data/repos/entry_repository.dart';
import 'package:pagebloom/features/insights/streak.dart';
import 'package:pagebloom/features/today/today_screen.dart';

import '../shell/shell_test.dart' show loadBrandFont;
import 'today_fakes.dart';

/// Reader whose today query fails once, to show MSG-E-11 and Retry.
class FailingOnceReader extends EntryReader {
  FailingOnceReader(super.db);
  int calls = 0;
  @override
  Stream<List<EntryRow>> watchByLocalDate(String localDate) {
    calls++;
    if (calls == 1) return Stream.error(StateError('read failed'));
    return super.watchByLocalDate(localDate);
  }
}

void main() {
  setUpAll(loadBrandFont);

  group('computeStreak (SVC-06)', () {
    final today = DateTime(2026, 12, 12);
    List<String> ago(List<int> days) => [
      for (final d in days) localDateKey(DateTime(2026, 12, 12 - d)),
    ];

    test('no pages: no streak', () {
      expect(computeStreak([], today), Streak.none);
    });
    test('today not written yet does not break the streak', () {
      expect(computeStreak(ago([1, 2, 3]), today), const Streak(3));
    });
    test('consecutive days including today', () {
      expect(computeStreak(ago([0, 1, 2]), today), const Streak(3));
    });
    test('one missed day is forgiven and flagged', () {
      expect(
        computeStreak(ago([0, 2, 3]), today),
        const Streak(3, skipUsed: true),
      );
    });
    test('two missed days in a row end the streak', () {
      expect(computeStreak(ago([0, 3, 4]), today), const Streak(1));
    });
    test('two misses within 7 days: only the newest is forgiven', () {
      // pages 0,2,4,5 → miss at 1 forgiven, miss at 3 is within 7 days → stop.
      expect(
        computeStreak(ago([0, 2, 4, 5]), today),
        const Streak(2, skipUsed: true),
      );
    });
    test('misses 7 days apart are both forgiven; old skip not flagged', () {
      final days = [for (var d = 7; d <= 20; d++) d]
        ..remove(9)
        ..remove(16);
      expect(
        computeStreak(ago([0, 1, 2, 3, 4, 5, 6, ...days]), today).days,
        19,
      );
      expect(
        computeStreak(ago([0, 1, 2, 3, 4, 5, 6, ...days]), today).skipUsed,
        isFalse,
      );
    });
    test('last page 3 days ago: no streak', () {
      expect(computeStreak(ago([3, 4]), today), Streak.none);
    });
    test('crosses a month boundary', () {
      final dec1 = DateTime(2026, 12, 1);
      expect(
        computeStreak(['2026-12-01', '2026-11-30', '2026-11-29'], dec1),
        const Streak(3),
      );
    });
  });

  void phone(
    WidgetTester tester, {
    Brightness b = Brightness.light,
    double scale = 1,
  }) {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.platformBrightnessTestValue = b;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
  }

  testWidgets('empty state: greeting without name, no streak chip', (
    tester,
  ) async {
    phone(tester);
    final h = TodayHarness();
    addTearDown(h.db.close);
    await h.pump(tester);
    expect(find.text('Hi there'), findsOneWidget);
    expect(find.byKey(TodayScreen.emptyKey), findsOneWidget);
    expect(find.text('Your page for today is waiting.'), findsOneWidget);
    expect(find.byKey(TodayScreen.streakKey), findsNothing);
    await expectLater(
      find.byType(TodayScreen),
      matchesGoldenFile('../../../docs/screens/T-008/scr05_empty_light.png'),
    );
    await h.finish(tester);
  });

  testWidgets('with data: cards newest first, mood word, open card', (
    tester,
  ) async {
    phone(tester, b: Brightness.dark);
    final h = TodayHarness();
    addTearDown(h.db.close);
    final p = await h.service.completeWelcome(
      (await h.service.skipWelcome()).copyWith(displayName: 'Mai'),
    );
    await h.addPage(daysAgo: 1);
    final early = await h.addPage(hour: 8, mood: 2, body: 'Slow start\nmore');
    final late = await h.addPage(
      hour: 9,
      mood: 5,
      mode: 'work',
      body: 'Shipped it',
    );
    await h.pump(tester, profile: p);
    expect(find.text('Hi, Mai'), findsOneWidget);
    expect(find.text('2-day streak'), findsOneWidget);
    expect(find.text('1 skip day used'), findsNothing);
    final yLate = tester.getTopLeft(find.byKey(TodayScreen.cardKey(late))).dy;
    final yEarly = tester.getTopLeft(find.byKey(TodayScreen.cardKey(early))).dy;
    expect(yLate, lessThan(yEarly));
    expect(find.text('Great'), findsOneWidget); // work 5
    expect(find.text('Low'), findsOneWidget); // personal 2
    expect(find.text('Slow start'), findsOneWidget);
    expect(find.text('more'), findsNothing);
    await expectLater(
      find.byType(TodayScreen),
      matchesGoldenFile('../../../docs/screens/T-008/scr05_data_dark.png'),
    );
    await tester.tap(find.byKey(TodayScreen.cardKey(early)));
    expect(h.opened, [early]);
    await h.finish(tester);
  });

  testWidgets('New page uses the switch mode, double tap opens one editor', (
    tester,
  ) async {
    phone(tester);
    final h = TodayHarness();
    addTearDown(h.db.close);
    await h.pump(tester);
    await tester.tap(find.byKey(TodayScreen.modeKey('work')));
    await tester.pumpAndSettle();
    expect((await h.repo.read())!.mainMode, 'work');
    await tester.tap(find.byKey(TodayScreen.newPageKey));
    await tester.tap(find.byKey(TodayScreen.newPageKey));
    expect(h.newPages, ['work']);
    await h.finish(tester);
  });

  testWidgets('error state shows MSG-E-11 and Retry reloads', (tester) async {
    phone(tester);
    final h = TodayHarness();
    addTearDown(h.db.close);
    final reader = FailingOnceReader(h.db);
    final p = await h.service.skipWelcome();
    await tester.pumpWidget(
      PagebloomApp(
        home: TodayScreen(
          profile: p,
          profiles: h.service,
          entries: reader,
          settings: h.settings,
          analytics: h.analytics,
          clock: () => testNow,
          onNewPage: (_) {},
          onOpenEntry: (_) {},
          onOpenProfile: (_) async => null,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("Couldn't load your pages. Try again."), findsOneWidget);
    await expectLater(
      find.byType(TodayScreen),
      matchesGoldenFile('../../../docs/screens/T-008/scr05_error_light.png'),
    );
    await tester.tap(find.byKey(TodayScreen.retryKey));
    await tester.pumpAndSettle();
    expect(find.byKey(TodayScreen.emptyKey), findsOneWidget);
    await h.finish(tester);
  });

  testWidgets('loading shows skeleton cards', (tester) async {
    phone(tester);
    final h = TodayHarness();
    addTearDown(h.db.close);
    final p = await h.service.skipWelcome();
    final never = StreamController<List<EntryRow>>();
    addTearDown(never.close);
    await tester.pumpWidget(
      PagebloomApp(
        home: TodayScreen(
          profile: p,
          profiles: h.service,
          entries: _PendingReader(h.db, never.stream),
          settings: h.settings,
          analytics: h.analytics,
          clock: () => testNow,
          onNewPage: (_) {},
          onOpenEntry: (_) {},
          onOpenProfile: (_) async => null,
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(TodayScreen.loadingKey), findsOneWidget);
    await h.finish(tester);
  });

  testWidgets('200% font: greeting wraps, nothing overflows', (tester) async {
    phone(tester, scale: 2);
    final h = TodayHarness();
    addTearDown(h.db.close);
    final p = await h.service.completeWelcome(
      (await h.service.skipWelcome()).copyWith(displayName: 'Alexandria'),
    );
    await h.addPage(body: 'A long first line that should be cut off nicely');
    await h.pump(tester, profile: p);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(TodayScreen),
      matchesGoldenFile('../../../docs/screens/T-008/scr05_data_light_200.png'),
    );
    await h.finish(tester);
  });
}

class _PendingReader extends EntryReader {
  _PendingReader(super.db, this._s);
  final Stream<List<EntryRow>> _s;
  @override
  Stream<List<EntryRow>> watchByLocalDate(String localDate) => _s;
}
