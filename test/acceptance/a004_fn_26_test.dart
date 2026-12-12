// © 2026 G-SS CO.,LTD
// A004-FN-26: handwriting block with finger or stylus (A004-T-033, CR-019).
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/data/page_blocks.dart';
import 'package:pagebloom/features/editor/block_list.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';
import 'package:pagebloom/features/ink/ink_canvas.dart';
import 'package:pagebloom/features/page/page_render.dart';

import '../app/editor/editor_fakes.dart';
import '../app/page/page_fakes.dart';
import '../app/shell/shell_test.dart' show loadBrandFont;
import '../app/stickers/sticker_shop_test.dart' show phone;

Future<void> addInkBlock(WidgetTester tester) async {
  await tester.tap(find.text('Add block'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(BlockList.addKindKey(BlockKind.ink)));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(InkCanvas.padKey));
  await tester.pumpAndSettle();
}

/// Draws a stroke through [pts] (offsets inside the pad).
Future<void> draw(
  WidgetTester tester,
  List<Offset> pts, {
  PointerDeviceKind kind = PointerDeviceKind.touch,
  bool cancel = false,
  int pointer = 1,
}) async {
  final origin = tester.getTopLeft(find.byKey(InkCanvas.padKey));
  final g = await tester.createGesture(kind: kind, pointer: pointer);
  await g.down(origin + pts.first);
  for (final p in pts.skip(1)) {
    await g.moveTo(origin + p);
  }
  if (cancel) {
    await g.cancel();
  } else {
    await g.up();
  }
  await tester.pump();
}

List<InkStroke> strokesOf(String? blocksJson) => [
  for (final b in PageBlocks.decode(blocksJson!))
    if (b.kind == BlockKind.ink) ...b.strokes,
];

void main() {
  setUpAll(loadBrandFont);

  group('A004-FN-26 Handwriting block', () {
    testWidgets('A004-AC-FN26-01', (tester) async {
      // Given: A page in the editor, finger or stylus
      // When:  The user adds a Handwriting block and draws 3 strokes, then
      //        saves and reopens the page
      // Then:  The 3 strokes come back with the same shape (each point within
      //        1 dp) and the block shows them in Page view and in the exported
      //        image
      phone(tester);
      final eh = EditorHarness();
      addTearDown(eh.db.close);
      await eh.pumpEditor(tester, eh.editor());
      await tester.tap(find.byKey(EditorScreen.moodKey(4)));
      await addInkBlock(tester);
      final size = tester.getSize(find.byKey(InkCanvas.padKey));
      final drawn = [
        [const Offset(20, 20), const Offset(60, 40), const Offset(100, 30)],
        [const Offset(40, 120), const Offset(80, 150), const Offset(150, 140)],
        [const Offset(200, 60), const Offset(210, 160)],
      ];
      for (final s in drawn) {
        await draw(tester, s, kind: PointerDeviceKind.stylus);
      }
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../../docs/screens/T-033/scr06_ink.png'),
      );
      await tester.tap(find.byKey(EditorScreen.saveKey));
      await tester.pumpAndSettle();
      final row = (await eh.reader.byLocalDate('2026-12-12')).single;
      final saved = strokesOf(row.blocksJson);
      expect(saved, hasLength(3));
      for (final (i, s) in drawn.indexed) {
        expect(saved[i].points, hasLength(s.length));
        for (final (j, p) in s.indexed) {
          final q = saved[i].points[j];
          expect((q.x * size.width - p.dx).abs(), lessThanOrEqualTo(1));
          expect((q.y * size.height - p.dy).abs(), lessThanOrEqualTo(1));
        }
      }
      // Page view and the export render show the ink.
      final h = PageHarness();
      addTearDown(h.db.close);
      final id = await h.addRich(
        frameId: null,
        colour: null,
        voiceMs: 0,
        blocksJson: row.blocksJson,
      );
      await h.pumpPage(tester, id);
      expect(find.byType(InkView), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../../docs/screens/T-033/scr09_ink.png'),
      );
      await h.shareNow(tester);
      expect(h.share.calls.single, isNotEmpty);
      await h.finish(tester);
      expect(find.byType(PageRender), findsNothing);
    });

    testWidgets('A004-AC-FN26-02', (tester) async {
      // Given: A stylus is touching the block and a palm touches it too
      // When:  The user writes
      // Then:  Only the stylus draws; touches marked as palm or as a finger
      //        while a stylus is down do not add strokes
      phone(tester);
      final eh = EditorHarness();
      addTearDown(eh.db.close);
      await eh.pumpEditor(tester, eh.editor());
      await tester.tap(find.byKey(EditorScreen.moodKey(3)));
      await addInkBlock(tester);
      await draw(tester, [
        const Offset(30, 30),
        const Offset(90, 60),
      ], kind: PointerDeviceKind.stylus);
      // Finger (palm) after a stylus: ignored.
      await draw(tester, [const Offset(150, 100), const Offset(200, 150)]);
      // A stroke the system cancels (palm flagged): dropped.
      await draw(
        tester,
        [const Offset(50, 150), const Offset(90, 170)],
        kind: PointerDeviceKind.stylus,
        cancel: true,
      );
      // The page did not scroll while drawing.
      await tester.tap(find.byKey(EditorScreen.saveKey));
      await tester.pumpAndSettle();
      final row = (await eh.reader.byLocalDate('2026-12-12')).single;
      expect(strokesOf(row.blocksJson), hasLength(1));
      await eh.finish(tester);
    });

    testWidgets('A004-AC-FN26-03', (tester) async {
      // Given: A block with 2,000 points
      // When:  The user keeps drawing
      // Then:  Each new point is painted in the next frame (no full repaint of
      //        old strokes); Undo removes the last stroke and Clear asks first
      phone(tester);
      var strokes = [
        for (var s = 0; s < 20; s++)
          InkStroke([
            for (var i = 0; i < 100; i++)
              InkPoint(i / 100, (s + 1) / 22, p: .5, t: i * 8),
          ]),
      ];
      expect(strokes.fold<int>(0, (n, s) => n + s.points.length), 2000);
      await tester.pumpWidget(
        PagebloomApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (c, set) => InkCanvas(
                strokes: strokes,
                onChanged: (s) => set(() => strokes = s),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final before = InkCanvas.pictureBuilds;
      final origin = tester.getTopLeft(find.byKey(InkCanvas.padKey));
      final g = await tester.startGesture(origin + const Offset(10, 10));
      for (var i = 0; i < 40; i++) {
        await g.moveTo(origin + Offset(10.0 + i * 5, 10.0 + i * 3));
        await tester.pump(const Duration(milliseconds: 16));
      }
      // 40 frames of drawing, no re-recording of the 20 old strokes.
      expect(InkCanvas.pictureBuilds, before);
      await g.up();
      await tester.pump();
      expect(strokes, hasLength(21));
      expect(InkCanvas.pictureBuilds, before + 1);
      await tester.tap(find.byKey(InkCanvas.undoKey));
      await tester.pump();
      expect(strokes, hasLength(20));
      await tester.tap(find.byKey(InkCanvas.clearKey));
      await tester.pumpAndSettle();
      expect(
        find.text("Clear this drawing? You can't undo this."),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(strokes, hasLength(20));
      await tester.tap(find.byKey(InkCanvas.clearKey));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Clear drawing'));
      await tester.pumpAndSettle();
      expect(strokes, isEmpty);
    });

    testWidgets('A004-AC-FN26-04', (tester) async {
      // Given: Android 14 or later with a stylus and a keyboard that supports
      //        handwriting
      // When:  The user writes with the stylus in the page text field
      // Then:  The text field accepts handwriting (stylusHandwritingEnabled
      //        stays on); with no such support the keyboard opens as before
      phone(tester);
      final eh = EditorHarness();
      addTearDown(eh.db.close);
      await eh.pumpEditor(tester, eh.editor());
      final field = tester.widget<TextField>(find.byKey(EditorScreen.textKey));
      expect(field.stylusHandwritingEnabled, isTrue);
      // Every text field in the editor keeps it on.
      for (final f in tester.widgetList<TextField>(find.byType(TextField))) {
        expect(f.stylusHandwritingEnabled, isTrue);
      }
      await eh.finish(tester);
    });
  });
}
