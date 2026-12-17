// © 2026 G-SS CO.,LTD
// A004-T-031: page blocks, drag to reorder, sticker layer (CR-016).
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/data/page_blocks.dart';
import 'package:pagebloom/data/repos/entry_repository.dart';
import 'package:pagebloom/features/editor/block_list.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';
import 'package:pagebloom/features/editor/sticker_layer.dart';

import '../shell/shell_test.dart' show loadBrandFont;
import '../today/today_fakes.dart' show testNow;
import 'editor_fakes.dart';
import 'chrome_helpers.dart';

void phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> addBlock(WidgetTester tester, BlockKind k) async {
  await showBottomTools(tester);
  await tester.tap(find.text('Add block'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(BlockList.addKindKey(k)));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadBrandFont);

  group('PageBlocks', () {
    test(
      'encode/decode round trip, plain text in order, unknown kinds kept',
      () {
        final blocks = [
          const PageBlock(id: 'a', kind: BlockKind.quote, text: ' Be kind '),
          const PageBlock(id: 'b', kind: BlockKind.text, text: 'Walked home'),
          const PageBlock(id: 'c', kind: BlockKind.divider),
          const PageBlock(
            id: 'd',
            kind: BlockKind.checklist,
            items: [CheckItem('Milk', done: true), CheckItem('')],
          ),
          const PageBlock(id: 'e', kind: BlockKind.voice, mediaId: 'm1'),
        ];
        final back = PageBlocks.decode(PageBlocks.encode(blocks));
        expect(back.map((b) => b.kind), blocks.map((b) => b.kind));
        expect(back[3].items, blocks[3].items);
        expect(back[4].mediaId, 'm1');
        expect(PageBlocks.plainText(back), 'Be kind\n\nWalked home\n\nMilk');
        final future = PageBlocks.decode('{"v":9,"b":[{"id":"z","k":"poll"}]}');
        expect(future.single.kind, BlockKind.text);
        expect(future.single.id, 'z');
        expect(PageBlocks.move(blocks, 0, 2).map((b) => b.id), [
          'b',
          'c',
          'a',
          'd',
          'e',
        ]);
      },
    );

    test('legacy pages read as one text block plus media', () {
      final b = PageBlocks.load(
        blocksJson: null,
        body: 'Old page',
        media: [(id: 'p', kind: 'scan'), (id: 'v', kind: 'voice')],
      );
      expect(b.map((x) => x.kind), [
        BlockKind.text,
        BlockKind.photo,
        BlockKind.voice,
      ]);
      expect(b.first.text, 'Old page');
    });

    test('sticker placements clamp and round trip', () {
      const s = StickerPlacement(id: '1', stickerId: 'cat');
      final moved = s.copyWith(x: 1.4, y: -1, scale: 9, rotation: 7);
      expect(moved.x, 1);
      expect(moved.y, 0);
      expect(moved.scale, StickerPlacement.maxScale);
      expect(moved.rotation, closeTo(7 - 2 * math.pi, 1e-9));
      final back = StickerPlacement.decode(StickerPlacement.encode([moved]));
      expect(back.single.stickerId, 'cat');
      expect(StickerPlacement.decode(null), isEmpty);
      // CR-022: y is in page widths and may go far down a long page.
      expect(s.copyWith(y: 3.5).y, 3.5);
      // Pages saved before CR-022 kept y as a fraction of a 3:4 page.
      final old = StickerPlacement.decode('[{"id":"a","s":"cat","y":0.3}]');
      expect(old.single.y, closeTo(0.4, 1e-9));
    });
  });

  testWidgets(
    'add a quote, move it up, save: order and body follow the blocks',
    (tester) async {
      phone(tester);
      final h = EditorHarness();
      addTearDown(h.db.close);
      await h.pumpEditor(tester, h.editor());
      // One block looks like a plain page: no block menus.
      expect(find.byKey(BlockList.menuKey('lead')), findsNothing);
      await tester.tap(find.byKey(EditorScreen.moodKey(4)));
      await tester.enterText(find.byKey(EditorScreen.textKey), 'Walked home');
      await addBlock(tester, BlockKind.quote);
      await addBlock(tester, BlockKind.checklist);
      final quote = find.byWidgetPredicate(
        (w) =>
            w is TextField && w.decoration?.hintText == 'A line worth keeping',
      );
      await tester.enterText(quote, 'Be kind');
      await tester.enterText(
        find.byWidgetPredicate(
          (w) => w is TextField && w.decoration?.hintText == 'List item',
        ),
        'Milk',
      );
      await tester.pump();
      await expectLater(
        find.byType(EditorScreen),
        matchesGoldenFile('../../../docs/screens/T-031/scr06_blocks.png'),
      );
      // Move the quote (2nd block) up with the menu, no drag needed.
      final menus = find.byWidgetPredicate(
        (w) => w is IconButton && w.tooltip == 'Block options',
      );
      // CR-023: only the block in use (the list, typed last) has a menu.
      expect(menus, findsOneWidget);
      await tester.tap(quote);
      await tester.pump();
      expect(menus, findsOneWidget);
      await tester.tap(menus);
      await tester.pumpAndSettle();
      expect(find.byKey(BlockList.removeKey), findsOneWidget);
      await tester.tap(find.byKey(BlockList.moveUpKey));
      await tester.pumpAndSettle();
      // The lead block cannot be removed.
      await tester.tap(find.byKey(EditorScreen.textKey));
      await tester.pump();
      await tester.tap(menus);
      await tester.pumpAndSettle();
      expect(find.byKey(BlockList.removeKey), findsNothing);
      await tester.tapAt(const Offset(180, 40));
      await tester.pumpAndSettle();

      await tapSave(tester);
      await tester.pumpAndSettle();
      final row = (await h.reader.byLocalDate('2026-12-12')).single;
      final saved = PageBlocks.decode(row.blocksJson!);
      expect(saved.map((b) => b.kind), [
        BlockKind.quote,
        BlockKind.text,
        BlockKind.checklist,
      ]);
      expect(saved[2].items.first.text, 'Milk');
      expect(row.body, 'Be kind\n\nWalked home\n\nMilk');

      // Reopen: same order, the lead text is editable as before.
      await h.pumpEditor(tester, h.editor(entryId: row.id));
      expect(find.text('Be kind'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(EditorScreen.textKey))
            .controller!
            .text,
        'Walked home',
      );
      await h.finish(tester);
    },
  );

  testWidgets('remove a block; a legacy page keeps its media on save', (
    tester,
  ) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    final id = await EntryWriter(h.db, clock: () => testNow).create(
      const EntryDraft(
        mode: 'personal',
        mood: 3,
        localDate: '2026-12-12',
        body: 'Before blocks',
        addMedia: [
          NewMedia(
            kind: 'voice',
            fileName: 'v.bin',
            bytes: 9,
            durationMs: 4000,
          ),
        ],
      ),
    );
    await h.pumpEditor(tester, h.editor(entryId: id));
    await addBlock(tester, BlockKind.divider);
    final menus = find.byWidgetPredicate(
      (w) => w is IconButton && w.tooltip == 'Block options',
    );
    // CR-023: a touch on the divider shows its menu.
    expect(menus, findsNothing);
    await tester.tap(
      find.descendant(
        of: find.byType(BlockList),
        matching: find.byType(Divider),
      ),
    );
    await tester.pump();
    await tester.tap(menus.last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(BlockList.removeKey));
    await tester.pumpAndSettle();
    expect(menus, findsNothing);
    await addBlock(tester, BlockKind.text);
    await tapSave(tester);
    await tester.pumpAndSettle();
    final row = (await h.reader.byId(id))!;
    final saved = PageBlocks.decode(row.blocksJson!);
    expect(saved.map((b) => b.kind), [
      BlockKind.text,
      BlockKind.voice,
      BlockKind.text,
    ]);
    expect((await h.reader.media(id)).single.kind, 'voice');
    expect(row.body, 'Before blocks');
    await h.finish(tester);
  });

  testWidgets('sticker layer: drag moves, long-press removes', (tester) async {
    phone(tester);
    var stickers = [
      const StickerPlacement(id: 's1', stickerId: 'x', x: 0.5, y: 0.5),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, set) => SizedBox(
            width: 360,
            height: 640,
            child: StickerLayer(
              stickers: stickers,
              builder: (_) => const ColoredBox(
                color: Colors.pink,
                child: SizedBox.square(dimension: 10),
              ),
              onChanged: (s) => set(() => stickers = s),
            ),
          ),
        ),
      ),
    );
    await tester.drag(
      find.byKey(StickerLayer.stickerKey('s1')),
      const Offset(36, 64),
    );
    await tester.pumpAndSettle();
    expect(stickers.single.x, greaterThan(0.55));
    expect(stickers.single.y, greaterThan(0.55));
    await tester.longPress(find.byKey(StickerLayer.stickerKey('s1')));
    await tester.pumpAndSettle();
    expect(stickers, isEmpty);
  });
}
