// © 2026 G-SS CO.,LTD
// A004-T-009: SCR-06 Editor rules, states and screenshots.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/data/repos/entry_repository.dart';
import 'package:pagebloom/features/editor/draft_store.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';
import 'package:pagebloom/features/editor/past_date_picker.dart';
import 'package:pagebloom/features/editor/tags.dart';

import '../shell/shell_test.dart' show loadBrandFont;
import '../today/today_fakes.dart' show testNow;
import 'editor_fakes.dart';

class FailingWriter extends EntryWriter {
  FailingWriter(super.db);
  @override
  Future<String> create(EntryDraft d) => Future.error(StateError('disk full'));
}

void main() {
  setUpAll(loadBrandFont);

  group('tags', () {
    test('parses #words, unicode, de-duplicates case-insensitively', () {
      expect(parseTags('Hi #work and #Café, #work again #WORK').tags, [
        'work',
        'Café',
      ]);
    });
    test('ignores # inside words and lone #', () {
      expect(parseTags('a#b # c#').tags, isEmpty);
    });
    test('11th tag is not added and flags the limit', () {
      final text = List.generate(11, (i) => '#t$i').join(' ');
      final p = parseTags(text);
      expect(p.tags, hasLength(10));
      expect(p.tags.last, 't9');
      expect(p.overLimit, isTrue);
    });
    test('removeTag drops every occurrence and tidies spaces', () {
      expect(
        removeTag('Run #gym today #GYM ok #gymnast', 'gym'),
        'Run today ok #gymnast',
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

  testWidgets('new page: moods by mode, placeholder, screenshot', (
    tester,
  ) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor(mode: 'work'));
    for (final w in ['Drained', 'Stuck', 'Steady', 'Productive', 'Great']) {
      expect(find.text(w), findsOneWidget);
    }
    // CR-028: a new page asks a morning question (10:00) instead of the
    // generic placeholder; Another prompt moves to the next one.
    expect(find.text('What are you looking forward to today?'), findsOneWidget);
    expect(find.byKey(EditorScreen.anotherPromptKey), findsOneWidget);
    expect(find.text('Sat, Dec 12 · 10:00 AM'), findsOneWidget);
    await expectLater(
      find.byType(EditorScreen),
      matchesGoldenFile('../../../docs/screens/T-009/scr06_new_light.png'),
    );
    await h.finish(tester);
  });

  testWidgets('tags become chips, ✕ removes the tag, saved with the page', (
    tester,
  ) async {
    phone(tester, b: Brightness.dark);
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    await tester.tap(find.byKey(EditorScreen.moodKey(5)));
    await tester.enterText(
      find.byKey(EditorScreen.textKey),
      'Picnic with Lan #friends #sun #park',
    );
    await tester.pump();
    expect(find.byKey(EditorScreen.tagKey('sun')), findsOneWidget);
    await expectLater(
      find.byType(EditorScreen),
      matchesGoldenFile('../../../docs/screens/T-009/scr06_editing_dark.png'),
    );
    // The chip's delete button (✕).
    tester
        .widget<InputChip>(find.byKey(EditorScreen.tagKey('park')))
        .onDeleted!();
    await tester.pump();
    expect(find.byKey(EditorScreen.tagKey('park')), findsNothing);
    await tester.tap(find.byKey(EditorScreen.saveKey));
    await tester.pumpAndSettle();
    final row = (await h.reader.byLocalDate('2026-12-12')).single;
    expect(row.body, 'Picnic with Lan #friends #sun');
    expect(await h.reader.tags(row.id), ['friends', 'sun']);
    await h.finish(tester);
  });

  testWidgets('11th tag shows MSG tagLimit', (tester) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    await tester.enterText(
      find.byKey(EditorScreen.textKey),
      List.generate(11, (i) => '#t$i').join(' '),
    );
    await tester.pump();
    expect(find.text('Up to 10 tags per page.'), findsOneWidget);
    expect(find.byKey(EditorScreen.tagKey('t10')), findsNothing);
    await h.finish(tester);
  });

  testWidgets('counter appears from 9,500 characters; 10,000 is the limit', (
    tester,
  ) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    await tester.enterText(find.byKey(EditorScreen.textKey), 'a' * 9499);
    await tester.pump();
    expect(find.byKey(EditorScreen.counterKey), findsNothing);
    await tester.enterText(find.byKey(EditorScreen.textKey), 'a' * 10050);
    await tester.pump();
    final field = tester.widget<TextField>(find.byKey(EditorScreen.textKey));
    expect(field.controller!.text.length, 10000);
    expect(find.byKey(EditorScreen.counterKey), findsOneWidget);
    await h.finish(tester);
  });

  testWidgets('close with changes asks MSG-W-02; Keep editing stays', (
    tester,
  ) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    await tester.enterText(find.byKey(EditorScreen.textKey), 'half a thought');
    await tester.tap(find.byKey(EditorScreen.closeKey));
    await tester.pumpAndSettle();
    expect(
      find.text('Discard this page? Your changes will be lost.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.byType(EditorScreen), findsOneWidget);
    await tester.tap(find.byKey(EditorScreen.closeKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byType(EditorScreen), findsNothing);
    expect(await h.drafts.read(), isNull);
    await h.finish(tester);
  });

  testWidgets('close without changes leaves at once', (tester) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    await tester.tap(find.byKey(EditorScreen.closeKey));
    await tester.pumpAndSettle();
    expect(find.byType(EditorScreen), findsNothing);
    await h.finish(tester);
  });

  testWidgets('autosave every 2 s; reopening restores the draft with Undo', (
    tester,
  ) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    await tester.tap(find.byKey(EditorScreen.moodKey(2)));
    await tester.enterText(find.byKey(EditorScreen.textKey), 'kept safe');
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    final d = await h.drafts.read();
    expect(d!.body, 'kept safe');
    expect(d.mood, 2);
    // Simulate the app being killed: a fresh editor opens.
    await h.pumpEditor(tester, h.editor());
    await tester.pump();
    expect(find.text('Draft restored'), findsOneWidget);
    expect(find.text('kept safe'), findsOneWidget);
    await expectLater(
      find.byType(EditorScreen),
      matchesGoldenFile('../../../docs/screens/T-009/scr06_draft_light.png'),
    );
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('kept safe'), findsNothing);
    expect(await h.drafts.read(), isNull);
    await h.finish(tester);
  });

  testWidgets('save error shows MSG-E-12 and keeps the draft', (tester) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor(writer: FailingWriter(h.db)));
    await tester.tap(find.byKey(EditorScreen.moodKey(3)));
    await tester.enterText(find.byKey(EditorScreen.textKey), 'do not lose me');
    await tester.tap(find.byKey(EditorScreen.saveKey));
    await tester.pumpAndSettle();
    expect(
      find.text(
        "Couldn't save. Free up some space and try again. Your draft is kept.",
      ),
      findsOneWidget,
    );
    expect(find.byType(EditorScreen), findsOneWidget);
    expect((await h.drafts.read())!.body, 'do not lose me');
    await expectLater(
      find.byType(EditorScreen),
      matchesGoldenFile('../../../docs/screens/T-009/scr06_error_light.png'),
    );
    await h.finish(tester);
  });

  testWidgets('editing an existing page updates it; back-dated date kept', (
    tester,
  ) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    final id = await h.addPage(daysAgo: 3, mood: 1, body: 'old text');
    await h.pumpEditor(tester, h.editor(entryId: id));
    expect(find.text('old text'), findsOneWidget);
    await tester.enterText(find.byKey(EditorScreen.textKey), 'new text');
    await tester.tap(find.byKey(EditorScreen.saveKey));
    await tester.pumpAndSettle();
    final row = (await h.reader.byId(id))!;
    expect(row.body, 'new text');
    expect(row.localDate, '2026-12-09');
    expect(row.mood, 1);
    await h.finish(tester);
  });

  testWidgets('date picker back-dates a new page (past only)', (tester) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    await tester.tap(find.byKey(EditorScreen.dateKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(PastDatePicker.dayKey(13))); // future: disabled
    await tester.pump();
    expect(find.byType(PastDatePicker), findsOneWidget);
    await expectLater(
      find.byType(Dialog),
      matchesGoldenFile('../../../docs/screens/T-009/scr06_date_light.png'),
    );
    await tester.tap(find.byKey(PastDatePicker.dayKey(10)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(EditorScreen.moodKey(4)));
    await tester.tap(find.byKey(EditorScreen.saveKey));
    await tester.pumpAndSettle();
    final rows = await h.reader.byLocalDate('2026-12-10');
    expect(rows, hasLength(1));
    expect(rows.single.createdAt.toLocal().hour, testNow.hour);
    await h.finish(tester);
  });

  testWidgets('200% font: no overflow', (tester) async {
    phone(tester, scale: 2);
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(EditorScreen),
      matchesGoldenFile('../../../docs/screens/T-009/scr06_new_light_200.png'),
    );
    await h.finish(tester);
  });

  test('draft JSON round trip and broken JSON is dropped', () {
    final d = EditorDraft(
      mode: 'work',
      body: 'x',
      createdAt: DateTime(2026, 12, 1, 8),
      mood: 3,
    );
    final back = EditorDraft.fromJson(
      '{"mode":"work","body":"x","createdAt":"${d.createdAt.toIso8601String()}","mood":3,"entryId":null}',
    )!;
    expect(back.mood, 3);
    expect(back.createdAt, d.createdAt);
    expect(EditorDraft.fromJson('{oops'), isNull);
  });
}
