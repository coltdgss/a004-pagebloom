// © 2026 G-SS CO.,LTD
// A004-T-015: SCR-10 History, search, tag filter, paging, states, screenshots.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/data/repos/entry_repository.dart';
import 'package:pagebloom/features/entries/entry_card.dart';
import 'package:pagebloom/features/history/history_screen.dart';

import '../shell/shell_test.dart' show loadBrandFont;
import '../today/today_fakes.dart';
import 'history_fakes.dart';

void main() {
  setUpAll(loadBrandFont);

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

  testWidgets(
    'empty: No pages yet + Write your first page, no search, no ads',
    (tester) async {
      phone(tester);
      final h = HistoryHarness();
      addTearDown(h.db.close);
      await h.pumpHistory(tester, withAds: true);
      expect(find.text('No pages yet'), findsOneWidget);
      expect(find.byKey(HistoryScreen.searchKey), findsNothing);
      expect(h.ads, isEmpty);
      await expectLater(
        find.byType(HistoryScreen),
        matchesGoldenFile('../../../docs/screens/T-015/scr10_empty_light.png'),
      );
      await tester.tap(find.byKey(HistoryScreen.firstPageKey));
      expect(h.firstPageTaps, 1);
      await h.finish(tester);
    },
  );

  testWidgets('list: day headers newest first, top tags, open a card', (
    tester,
  ) async {
    phone(tester, b: Brightness.dark);
    final h = HistoryHarness();
    addTearDown(h.db.close);
    final a = await h.page(0, 'Coffee with Minh #friends', tags: ['friends']);
    await h.page(1, 'Long run by the lake #run', tags: ['run']);
    await h.page(
      1,
      'Read two chapters #books #run',
      tags: ['books', 'run'],
      hour: 21,
    );
    await h.page(3, 'Rainy day at home');
    await h.pumpHistory(tester);
    expect(find.text('Sat, Dec 12'), findsOneWidget);
    expect(find.text('Fri, Dec 11'), findsOneWidget);
    final y12 = tester
        .getTopLeft(find.byKey(HistoryScreen.dayKey('2026-12-12')))
        .dy;
    final y11 = tester
        .getTopLeft(find.byKey(HistoryScreen.dayKey('2026-12-11')))
        .dy;
    expect(y12, lessThan(y11));
    // Top tag first: run (2 uses).
    final xRun = tester.getTopLeft(find.byKey(HistoryScreen.tagKey('run'))).dx;
    final xBooks = tester
        .getTopLeft(find.byKey(HistoryScreen.tagKey('books')))
        .dx;
    expect(xRun, lessThan(xBooks));
    await expectLater(
      find.byType(HistoryScreen),
      matchesGoldenFile('../../../docs/screens/T-015/scr10_list_dark.png'),
    );
    await tester.tap(find.byKey(EntryCard.cardKey(a)));
    expect(h.opened, [a]);
    await h.finish(tester);
  });

  testWidgets('search: 2+ characters, body or tag, debounce; clear', (
    tester,
  ) async {
    phone(tester);
    final h = HistoryHarness();
    addTearDown(h.db.close);
    await h.page(0, 'Coffee with Minh', tags: ['friends']);
    await h.page(1, 'Lake run 50%_done');
    await h.pumpHistory(tester);
    await tester.enterText(find.byKey(HistoryScreen.searchKey), 'c');
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(EntryCard), findsNWidgets(2)); // 1 char: no filter
    await tester.enterText(find.byKey(HistoryScreen.searchKey), 'COFFEE');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(EntryCard), findsNWidgets(2)); // still debouncing
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.byType(EntryCard), findsOneWidget);
    await tester.enterText(find.byKey(HistoryScreen.searchKey), 'friend');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Coffee with Minh'), findsOneWidget); // tag match
    await tester.enterText(find.byKey(HistoryScreen.searchKey), '%_');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Lake run 50%_done'), findsOneWidget); // wildcards literal
    await tester.enterText(find.byKey(HistoryScreen.searchKey), 'zebra');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('No pages match'), findsOneWidget);
    await expectLater(
      find.byType(HistoryScreen),
      matchesGoldenFile('../../../docs/screens/T-015/scr10_nomatch_light.png'),
    );
    await tester.tap(find.byKey(HistoryScreen.clearKey));
    await tester.pumpAndSettle();
    expect(find.byType(EntryCard), findsNWidgets(2));
    await h.finish(tester);
  });

  testWidgets('tag chip filters; tapping it again shows all', (tester) async {
    phone(tester);
    final h = HistoryHarness();
    addTearDown(h.db.close);
    await h.page(0, 'one', tags: ['run']);
    await h.page(1, 'two');
    await h.pumpHistory(tester);
    await tester.tap(find.byKey(HistoryScreen.tagKey('run')));
    await tester.pumpAndSettle();
    expect(find.byType(EntryCard), findsOneWidget);
    await tester.tap(find.byKey(HistoryScreen.tagKey('run')));
    await tester.pumpAndSettle();
    expect(find.byType(EntryCard), findsNWidgets(2));
    await h.finish(tester);
  });

  testWidgets('ad slot after every 8th entry; paging loads more', (
    tester,
  ) async {
    phone(tester);
    final h = HistoryHarness();
    addTearDown(h.db.close);
    for (var i = 0; i < 20; i++) {
      await h.page(i, 'page $i');
    }
    await h.pumpHistory(tester, withAds: true, pageSize: 10);
    expect(h.ads, [1]); // 10 shown → one ad after #8
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -3000));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(h.ads.toSet(), {1, 2});
    expect(find.text('page 19'), findsOneWidget);
    await h.finish(tester);
  });

  testWidgets('a page deleted elsewhere disappears', (tester) async {
    phone(tester);
    final h = HistoryHarness();
    addTearDown(h.db.close);
    final id = await h.page(0, 'gone soon');
    await h.page(1, 'stays');
    await h.pumpHistory(tester);
    await EntryWriter(h.db, clock: () => testNow).moveToTrash(id);
    await tester.pumpAndSettle();
    expect(find.text('gone soon'), findsNothing);
    expect(find.text('stays'), findsOneWidget);
    await h.finish(tester);
  });

  testWidgets('200% font: no overflow', (tester) async {
    phone(tester, scale: 2);
    final h = HistoryHarness();
    addTearDown(h.db.close);
    await h.page(
      0,
      'A long first line to wrap at large text sizes',
      tags: ['walk'],
    );
    await h.pumpHistory(tester);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(HistoryScreen),
      matchesGoldenFile('../../../docs/screens/T-015/scr10_list_light_200.png'),
    );
    await h.finish(tester);
  });
}
