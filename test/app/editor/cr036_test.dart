// © 2026 G-SS CO.,LTD
import 'package:pagebloom/data/repos/entry_repository.dart';
// A004-CR-036: helper row under the active block (Duplicate, Bullets,
// Numbers, Checklist), cute bullet icons with a default, Enter behaviour.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/data/page_blocks.dart';
import 'package:pagebloom/features/editor/block_list.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';
import 'package:pagebloom/features/editor/list_markers.dart';
import 'package:pagebloom/features/page/page_render.dart';

import '../shell/shell_test.dart' show loadBrandFont;
import 'blocks_test.dart' show phone;
import 'chrome_helpers.dart';
import 'editor_fakes.dart';

Finder _rows(String hint) => find.byWidgetPredicate(
  (w) => w is TextField && w.decoration?.hintText == hint,
);

bool _focused(WidgetTester tester, Finder field) => tester
    .widget<EditableText>(
      find.descendant(of: field, matching: find.byType(EditableText)),
    )
    .focusNode
    .hasFocus;

/// CR-042: block tools sit in one dropdown; open it, then tap the item.
Future<void> _chip(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(BlockList.listMenuKey));
  await tester.pump();
  await tester.tap(find.byKey(BlockList.listMenuKey));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
}

Future<void> _submit(WidgetTester tester) async {
  await tester.pump();
  await tester.testTextInput.receiveAction(TextInputAction.next);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadBrandFont);

  test('bullet and numbered lists round trip and read as plain text', () {
    final blocks = [
      const PageBlock(
        id: 'a',
        kind: BlockKind.bullets,
        marker: 'heart',
        items: [CheckItem('Tea'), CheckItem(' '), CheckItem('Rain')],
      ),
      const PageBlock(
        id: 'b',
        kind: BlockKind.numbers,
        items: [CheckItem('Wake'), CheckItem('Walk')],
      ),
    ];
    final back = PageBlocks.decode(PageBlocks.encode(blocks));
    expect(back.first.marker, 'heart');
    expect(back.first.isList, isTrue);
    expect(back[1].kind, BlockKind.numbers);
    expect(PageBlocks.plainText(back), '• Tea\n• Rain\n\n1. Wake\n2. Walk');
    expect(ListMarker.fromId('nope'), ListMarker.dot);
    expect(ListMarker.fromId('cloud'), ListMarker.cloud);
  });

  testWidgets(
    'the active block shows the helper row; Bullets starts a list under the '
    'lead, Enter adds a line, Enter on an empty line leaves the list',
    (tester) async {
      phone(tester);
      final h = EditorHarness();
      addTearDown(h.db.close);
      final bullet = ValueNotifier(ListMarker.star);
      await h.pumpEditor(tester, h.editor(bullet: bullet));
      await tester.tap(find.byKey(EditorScreen.moodKey(4)));
      await tester.enterText(find.byKey(EditorScreen.textKey), 'Today');
      await tester.pump();
      expect(find.byKey(BlockList.helperKey('lead')), findsOneWidget);
      expect(find.byKey(BlockList.listMenuKey), findsOneWidget);

      await _chip(tester, BlockList.toBulletsKey);
      await tester.pumpAndSettle();
      // The lead stays text; a star list (the default) starts under it.
      expect(find.byType(MarkerIcon), findsWidgets);
      final row = _rows('List item');
      expect(row, findsOneWidget);
      // The cursor went to the new line.
      expect(_focused(tester, row), isTrue);
      await tester.enterText(row, 'Tea');
      await _submit(tester);
      expect(row, findsNWidgets(2));
      await tester.enterText(row.last, 'Rain');
      await _submit(tester);
      expect(row, findsNWidgets(3));
      // Empty last line + Enter: the line goes, a text block follows.
      await _submit(tester);
      expect(row, findsNWidgets(2));
      expect(_rows('Keep writing…'), findsOneWidget);

      await tapSave(tester);
      await tester.pumpAndSettle();
      final saved = (await h.reader.byLocalDate('2026-12-12')).single;
      final blocks = PageBlocks.decode(saved.blocksJson!);
      final list = blocks.firstWhere((b) => b.kind == BlockKind.bullets);
      expect(list.marker, 'star');
      expect(list.items.map((i) => i.text), ['Tea', 'Rain']);
      expect(saved.body, 'Today\n\n• Tea\n• Rain');
      await h.finish(tester);
    },
  );

  testWidgets(
    'tap a bullet to pick a cute icon and make it the default; Numbers and '
    'Checklist convert the list; tapping the lit chip turns it back to text',
    (tester) async {
      phone(tester);
      final h = EditorHarness();
      addTearDown(h.db.close);
      final bullet = ValueNotifier(ListMarker.dot);
      ListMarker? saved;
      await h.pumpEditor(
        tester,
        h.editor(bullet: bullet, onDefaultBullet: (m) => saved = m),
      );
      await tester.enterText(find.byKey(EditorScreen.textKey), 'Plans');
      await tester.pump();
      await _chip(tester, BlockList.toBulletsKey);
      await tester.pumpAndSettle();
      await tester.enterText(_rows('List item'), 'Picnic');
      await _submit(tester);
      await tester.enterText(_rows('List item').last, 'Call Mai');
      await tester.pump();

      final listId = (tester.widget(find.byType(BlockList)) as BlockList).blocks
          .firstWhere((b) => b.kind == BlockKind.bullets)
          .id;
      await tester.tap(find.byKey(BlockList.bulletKey(listId, 0)));
      await tester.pumpAndSettle();
      expect(find.text('Bullet style'), findsOneWidget);
      await tester.tap(find.byKey(BlockList.markerDefaultKey));
      await tester.pump();
      await tester.tap(find.byKey(BlockList.markerKey(ListMarker.heart)));
      await tester.pumpAndSettle();
      expect(saved, ListMarker.heart);
      expect(find.text('New lists will start with this icon.'), findsOneWidget);
      final icons = tester.widgetList<MarkerIcon>(
        find.descendant(
          of: find.byKey(BlockList.rowKey(listId, 0)),
          matching: find.byType(MarkerIcon),
        ),
      );
      expect(icons.single.marker, ListMarker.heart);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(EditorScreen),
        matchesGoldenFile('../../../docs/screens/CR-036/scr06_bullets.png'),
      );

      // Numbers keeps the lines.
      await _chip(tester, BlockList.toNumbersKey);
      await tester.pumpAndSettle();
      for (final (j, n) in ['1.', '2.'].indexed) {
        expect(
          find.descendant(
            of: find.byKey(BlockList.rowKey(listId, j)),
            matching: find.text(n),
          ),
          findsOneWidget,
        );
      }
      await expectLater(
        find.byType(EditorScreen),
        matchesGoldenFile('../../../docs/screens/CR-036/scr06_numbers.png'),
      );
      await _chip(tester, BlockList.toChecklistKey);
      await tester.pumpAndSettle();
      expect(find.byKey(BlockList.checkKey(listId, 1)), findsOneWidget);
      // Text in the menu turns the list back into text, one line each.
      await _chip(tester, BlockList.toTextKey);
      await tester.pumpAndSettle();
      final text = tester.widget<TextField>(
        find.byKey(BlockList.fieldKey(listId)),
      );
      expect(text.controller!.text, 'Picnic\nCall Mai');

      // Duplicate puts the same block right below.
      await _chip(tester, BlockList.duplicateKey);
      await tester.pumpAndSettle();
      final blocks =
          (tester.widget(find.byType(BlockList)) as BlockList).blocks;
      expect(blocks.length, 3);
      expect(blocks[2].text, 'Picnic\nCall Mai');
      expect(blocks[2].id, isNot(listId));
      await h.finish(tester);
    },
  );

  testWidgets('page view draws the bullet icons and numbers', (tester) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    final blocks = [
      const PageBlock(id: 'lead', kind: BlockKind.text, text: 'Sunday'),
      const PageBlock(
        id: 'a',
        kind: BlockKind.bullets,
        marker: 'flower',
        items: [CheckItem('Market'), CheckItem('Bake bread')],
      ),
      const PageBlock(
        id: 'b',
        kind: BlockKind.numbers,
        items: [CheckItem('Rest'), CheckItem('Read')],
      ),
    ];
    final id = await h.writer.create(
      EntryDraft(
        mode: 'personal',
        mood: 4,
        localDate: '2026-12-12',
        body: PageBlocks.plainText(blocks),
        blocksJson: PageBlocks.encode(blocks),
      ),
    );
    final data = (await tester.runAsync(() => PageData.load(h.reader, id)))!;
    await tester.pumpWidget(
      PagebloomApp(
        home: Scaffold(
          body: SizedBox(width: 360, child: PageRender(data: data)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Market'), findsOneWidget);
    expect(find.text('2.'), findsOneWidget);
    expect(
      tester
          .widgetList<MarkerIcon>(find.byType(MarkerIcon))
          .map((m) => m.marker),
      [ListMarker.flower, ListMarker.flower],
    );
    await expectLater(
      find.byType(PageRender),
      matchesGoldenFile('../../../docs/screens/CR-036/scr09_lists.png'),
    );
    await tester.pumpWidget(const SizedBox());
  });
}
