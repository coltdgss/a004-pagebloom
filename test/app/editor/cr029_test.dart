// © 2026 G-SS CO.,LTD
// A004-CR-029 (A004-DEC-25): quiet writing page, page title, exact time stamp.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';
import 'package:pagebloom/features/entries/entry_card.dart';

import '../shell/shell_test.dart' show loadBrandFont;
import '../today/today_fakes.dart' show testNow;
import 'chrome_helpers.dart';
import 'editor_fakes.dart';

void main() {
  setUpAll(loadBrandFont);

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  bool hit(Key key) => find.byKey(key).hitTestable().evaluate().isNotEmpty;

  Future<void> settleWrites(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
  }

  testWidgets('touching the page folds the top and bottom bars into two '
      'faded buttons; each button brings its bar back', (tester) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    await tester.tap(find.byKey(EditorScreen.moodKey(3)));
    await tester.pump();
    expect(hit(EditorScreen.saveKey), isTrue);
    expect(hit(EditorScreen.toolbarKey), isTrue);
    expect(find.byKey(EditorScreen.topToggleKey), findsNothing);

    await tester.tap(find.byKey(EditorScreen.textKey));
    await tester.pumpAndSettle();
    expect(hit(EditorScreen.saveKey), isFalse);
    expect(hit(EditorScreen.focusKey), isFalse);
    expect(hit(EditorScreen.moodKey(1)), isFalse);
    expect(hit(EditorScreen.toolbarKey), isFalse);
    expect(hit(EditorScreen.topToggleKey), isTrue);
    expect(hit(EditorScreen.bottomToggleKey), isTrue);
    // The page title and the date line stay at the top left.
    expect(hit(EditorScreen.titleKey), isTrue);
    expect(hit(EditorScreen.stampKey), isTrue);
    expect(hit(EditorScreen.dateKey), isTrue);
    await expectLater(
      find.byType(EditorScreen),
      matchesGoldenFile('../../../docs/screens/CR-029/scr06_quiet.png'),
    );

    await tester.tap(find.byKey(EditorScreen.topToggleKey));
    await tester.pumpAndSettle();
    expect(hit(EditorScreen.saveKey), isTrue);
    expect(find.byKey(EditorScreen.topToggleKey), findsNothing);
    await tester.tap(find.byKey(EditorScreen.bottomToggleKey));
    await tester.pumpAndSettle();
    expect(hit(EditorScreen.toolbarKey), isTrue);
    expect(find.byKey(EditorScreen.bottomToggleKey), findsNothing);
    await h.finish(tester);
  });

  testWidgets('the faded buttons have names for screen readers', (
    tester,
  ) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    await tester.tap(find.byKey(EditorScreen.moodKey(3)));
    await tester.tap(find.byKey(EditorScreen.textKey));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Show tools'), findsOneWidget);
    expect(find.byTooltip('Show toolbar'), findsOneWidget);
    await h.finish(tester);
  });

  testWidgets('Save without a mood opens the folded top bar to show the '
      'mood row', (tester) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    await tester.enterText(find.byKey(EditorScreen.textKey), 'Hello');
    await tester.tap(find.byKey(EditorScreen.textKey));
    await tester.pumpAndSettle();
    await tapSave(tester);
    await tester.pumpAndSettle();
    expect(hit(EditorScreen.moodKey(1)), isTrue);
    expect(hit(EditorScreen.saveKey), isTrue);
    await h.finish(tester);
  });

  testWidgets('page title is saved, shown on the card and found by search', (
    tester,
  ) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    await tester.tap(find.byKey(EditorScreen.moodKey(3)));
    await tester.enterText(find.byKey(EditorScreen.titleKey), '  Lake day  ');
    await tester.enterText(find.byKey(EditorScreen.textKey), 'Swam twice');
    await tester.pump();
    await tapSave(tester);
    await tester.pumpAndSettle();
    await settleWrites(tester);
    final row = (await h.reader.byLocalDate('2026-12-12')).single;
    expect(row.title, 'Lake day');
    final found = await tester.runAsync(
      () => h.reader.watchSearch(query: 'lake').first,
    );
    expect(found!.map((e) => e.id), [row.id]);
    await tester.pumpWidget(
      PagebloomApp(
        home: Scaffold(body: EntryCard(entry: row, onTap: () {})),
      ),
    );
    expect(find.text('Lake day'), findsOneWidget);
    await h.finish(tester);
  });

  testWidgets('a blank title is stored as no title', (tester) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    await tester.tap(find.byKey(EditorScreen.moodKey(3)));
    await tester.enterText(find.byKey(EditorScreen.titleKey), '   ');
    await tester.enterText(find.byKey(EditorScreen.textKey), 'Hi');
    await tester.pump();
    await tapSave(tester);
    await tester.pumpAndSettle();
    await settleWrites(tester);
    expect((await h.reader.byLocalDate('2026-12-12')).single.title, isNull);
    await h.finish(tester);
  });

  testWidgets('the tick box stamps the exact time to the hundredth of a '
      'second; unticking goes back; it is stored with the page', (
    tester,
  ) async {
    phone(tester);
    var now = testNow;
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor(clock: () => now));
    expect(find.text('Sat, Dec 12 · 10:00 AM'), findsOneWidget);

    now = DateTime(2026, 12, 12, 21, 42, 7, 538);
    await tester.tap(find.byKey(EditorScreen.stampKey));
    await tester.pump();
    expect(find.text('Sat, Dec 12 · 9:42:07.53 PM'), findsOneWidget);

    await tester.tap(find.byKey(EditorScreen.stampKey));
    await tester.pump();
    expect(find.text('Sat, Dec 12 · 10:00 AM'), findsOneWidget);

    await tester.tap(find.byKey(EditorScreen.stampKey));
    await tester.pump();
    await tester.tap(find.byKey(EditorScreen.moodKey(3)));
    await tester.enterText(find.byKey(EditorScreen.textKey), 'Late note');
    await tester.pump();
    await tapSave(tester);
    await tester.pumpAndSettle();
    await settleWrites(tester);
    final row = (await h.reader.byLocalDate('2026-12-12')).single;
    expect(row.stampedAtMs, now.millisecondsSinceEpoch);
    expect(row.createdAt, DateTime(2026, 12, 12, 21, 42, 7));
    await h.finish(tester);
  });

  test('stampLabel shows hours to hundredths of a second', () {
    expect(stampLabel(DateTime(2026, 1, 1, 0, 5, 9, 70)), '12:05:09.07 AM');
    expect(stampLabel(DateTime(2026, 1, 1, 12, 0, 0, 999)), '12:00:00.99 PM');
  });
}
