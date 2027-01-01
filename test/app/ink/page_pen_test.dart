// © 2026 G-SS CO.,LTD
// A004-CR-023 phase B: page pen layer (pen, highlighter, erasers, lasso,
// Undo/Redo, two-finger zoom), storage next to the blocks, Page view.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show Offset, PointerDeviceKind;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/data/page_blocks.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';
import 'package:pagebloom/features/editor/pen_bar.dart';
import 'package:pagebloom/features/ink/page_ink_ops.dart';
import 'package:pagebloom/features/ink/ink_palette.dart';
import 'package:pagebloom/features/ink/page_pen_layer.dart';
import 'package:pagebloom/features/page/page_render.dart';

import '../editor/editor_fakes.dart';
import '../shell/shell_test.dart' show loadBrandFont;
import '../editor/chrome_helpers.dart';

InkStroke line(double y, {double x0 = .1, double x1 = .9, int n = 9}) =>
    InkStroke([
      for (var i = 0; i < n; i++) InkPoint(x0 + (x1 - x0) * i / (n - 1), y),
    ]);

void main() {
  setUpAll(loadBrandFont);

  group('storage', () {
    test('pen layer sits next to the blocks and round-trips', () {
      const blocks = [PageBlock(id: 'a', kind: BlockKind.text, text: 'Hi')];
      final pen = [
        line(.5),
        InkStroke(
          const [InkPoint(.2, 1.7), InkPoint(.4, 1.8)],
          pen: InkPen.pink,
          tool: InkTool.highlighter,
        ),
      ];
      final json = PageBlocks.encode(blocks, pen: pen);
      expect(PageBlocks.decode(json).single.text, 'Hi');
      final back = PageBlocks.decodePen(json);
      expect(back, hasLength(2));
      expect(back[1].tool, InkTool.highlighter);
      expect(back[1].pen, InkPen.pink);
      expect(back[1].points.last.y, closeTo(1.8, 1e-4));
    });

    test('pages saved before CR-023 have no pen layer and stay the same', () {
      const blocks = [PageBlock(id: 'a', kind: BlockKind.text, text: 'Old')];
      final old = PageBlocks.encode(blocks);
      expect(jsonDecode(old), isNot(contains('p')));
      expect(PageBlocks.decodePen(old), isEmpty);
      expect(PageBlocks.decodePen(null), isEmpty);
      expect(PageBlocks.decodePen('not json'), isEmpty);
      // An empty layer writes nothing extra.
      expect(PageBlocks.encode(blocks, pen: const []), old);
    });
  });

  group('geometry', () {
    test('stroke eraser removes whole lines it touches', () {
      final all = [line(.2), line(.6)];
      final out = eraseStrokes(all, const Offset(.5, .2), .02);
      expect(out, hasLength(1));
      expect(out.single.points.first.y, .6);
      expect(identical(eraseStrokes(all, const Offset(.5, 2), .02), all), true);
    });

    test('area eraser cuts a line in two', () {
      final out = eraseArea([line(.2)], const Offset(.5, .2), .06);
      expect(out, hasLength(2));
      expect(out.first.points.last.x, lessThan(.5));
      expect(out.last.points.first.x, greaterThan(.5));
    });

    test('lasso picks lines mostly inside; move and resize stay on page', () {
      final all = [line(.2, x0: .2, x1: .4), line(.8)];
      final picked = lassoSelect(all, const [
        Offset(.1, .1),
        Offset(.5, .1),
        Offset(.5, .3),
        Offset(.1, .3),
      ]);
      expect(picked, {0});
      final moved = transformChosen(all, picked, delta: const Offset(.9, -1));
      expect(moved[0].points.last.x, 1.0);
      expect(moved[0].points.first.y, 0);
      expect(identical(moved[1], all[1]), isTrue);
      final big = transformChosen(
        all,
        picked,
        scale: 2,
        origin: const Offset(.2, .2),
      );
      expect(big[0].points.last.x, closeTo(.6, 1e-9));
    });
  });

  group('editor', () {
    void phone(WidgetTester tester) {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    Future<void> drag(
      WidgetTester tester,
      Offset from,
      List<Offset> path, {
      PointerDeviceKind kind = PointerDeviceKind.touch,
    }) async {
      final g = await tester.startGesture(from, kind: kind);
      for (final p in path) {
        await g.moveTo(p);
        await tester.pump();
      }
      await g.up();
      await tester.pump();
    }

    Future<void> drawLine(WidgetTester tester, double y) => drag(
      tester,
      Offset(60, y),
      [for (var x = 80.0; x <= 300; x += 20) Offset(x, y)],
    );

    List<InkStroke> strokes(WidgetTester tester) =>
        tester.widget<PagePenLayer>(find.byType(PagePenLayer)).strokes;

    Future<EditorHarness> open(WidgetTester tester) async {
      phone(tester);
      final h = EditorHarness();
      addTearDown(h.db.close);
      await h.pumpEditor(tester, h.editor());
      await tester.tap(find.byKey(EditorScreen.moodKey(4)));
      await tester.enterText(find.byKey(EditorScreen.textKey), 'Walked home');
      await tester.pump();
      await tester.tap(find.text('Pen'));
      await tester.pumpAndSettle();
      expect(find.byKey(EditorScreen.penBarKey), findsOneWidget);
      expect(find.byKey(EditorScreen.toolbarKey), findsNothing);
      return h;
    }

    testWidgets('draw on the page, Done, Save: the drawing is kept and the '
        'words are unchanged', (tester) async {
      final h = await open(tester);
      await drawLine(tester, 300);
      expect(strokes(tester), hasLength(1));
      await expectLater(
        find.byType(EditorScreen),
        matchesGoldenFile('../../../docs/screens/CR-023/scr06_pen.png'),
      );
      await tester.tap(find.byKey(PenBar.doneKey));
      await tester.pumpAndSettle();
      expect(find.byKey(EditorScreen.toolbarKey), findsOneWidget);
      await tapSave(tester);
      await tester.pumpAndSettle();
      final row = (await h.reader.byLocalDate('2026-12-12')).single;
      expect(row.body, 'Walked home');
      final pen = PageBlocks.decodePen(row.blocksJson);
      expect(pen, hasLength(1));
      // y is in page widths from the page top, x a fraction of the width.
      expect(pen.single.points.first.x, closeTo(60 / 360, .01));

      // Page view draws the same lines and names them for screen readers.
      final data = (await tester.runAsync(
        () => PageData.load(h.reader, row.id),
      ))!;
      expect(data.pen, hasLength(1));
      await tester.pumpWidget(
        PagebloomApp(
          home: Scaffold(
            body: ListView(children: [PageRender(data: data)]),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final semantics = tester.ensureSemantics();
      await tester.pump();
      expect(
        find.bySemanticsLabel('Drawing on the page, 1 lines'),
        findsOneWidget,
      );
      semantics.dispose();
      await h.finish(tester);
    });

    testWidgets('stroke eraser, Undo and Redo', (tester) async {
      final h = await open(tester);
      await drawLine(tester, 280);
      await drawLine(tester, 360);
      expect(strokes(tester), hasLength(2));
      await tester.tap(find.byKey(PenBar.toolKey('eraser')));
      await tester.pump();
      expect(find.text('Whole lines'), findsOneWidget);
      await drag(tester, const Offset(150, 280), const [Offset(160, 282)]);
      expect(strokes(tester), hasLength(1));
      await tester.tap(find.byKey(PenBar.undoKey));
      await tester.pump();
      expect(strokes(tester), hasLength(2));
      await tester.tap(find.byKey(PenBar.redoKey));
      await tester.pump();
      expect(strokes(tester), hasLength(1));
      await h.finish(tester);
    });

    testWidgets('a second tap on Eraser erases only part of a line', (
      tester,
    ) async {
      final h = await open(tester);
      await drawLine(tester, 300);
      await tester.tap(find.byKey(PenBar.toolKey('eraser')));
      await tester.pump();
      await tester.tap(find.byKey(PenBar.toolKey('eraser')));
      await tester.pump();
      expect(find.text('Part of line'), findsOneWidget);
      await drag(tester, const Offset(180, 290), const [Offset(180, 310)]);
      expect(strokes(tester), hasLength(2));
      await h.finish(tester);
    });

    testWidgets('lasso: circle a line, drag it, resize it, delete it', (
      tester,
    ) async {
      final h = await open(tester);
      await drawLine(tester, 300);
      await tester.tap(find.byKey(PenBar.toolKey('lasso')));
      await tester.pump();
      await drag(tester, const Offset(40, 270), const [
        Offset(330, 270),
        Offset(330, 330),
        Offset(40, 330),
        Offset(40, 272),
      ]);
      expect(find.byKey(PenBar.deleteKey), findsOneWidget);
      final y0 = strokes(tester).single.points.first.y;
      await drag(tester, const Offset(150, 300), const [Offset(150, 340)]);
      final y1 = strokes(tester).single.points.first.y;
      expect((y1 - y0) * 360, closeTo(40, 1));
      final before = strokes(tester).single.points;
      final width0 = before.last.x - before.first.x;
      // The round handle at the bottom right corner scales the selection.
      final origin = tester.getTopLeft(find.byType(PagePenLayer));
      final handle =
          origin + Offset(before.last.x * 360 + 12, before.last.y * 360 + 12);
      await drag(tester, handle, [handle - const Offset(60, 0)]);
      final after = strokes(tester).single.points;
      expect(after.last.x - after.first.x, lessThan(width0));
      await tester.tap(find.byKey(PenBar.deleteKey));
      await tester.pump();
      expect(strokes(tester), isEmpty);
      await tester.tap(find.byKey(PenBar.undoKey));
      await tester.pump();
      expect(strokes(tester), hasLength(1));
      await h.finish(tester);
    });

    testWidgets('two fingers never draw; pinch zooms and the chip resets', (
      tester,
    ) async {
      final h = await open(tester);
      final a = await tester.startGesture(const Offset(150, 300));
      await tester.pump();
      final b = await tester.startGesture(const Offset(210, 300));
      await tester.pump();
      for (var i = 1; i <= 5; i++) {
        await a.moveTo(Offset(150 - 10.0 * i, 300));
        await b.moveTo(Offset(210 + 10.0 * i, 300));
        await tester.pump();
      }
      await a.up();
      await b.up();
      await tester.pumpAndSettle();
      expect(strokes(tester), isEmpty);
      expect(find.byKey(PenBar.zoomKey), findsOneWidget);
      await tester.tap(find.byKey(PenBar.zoomKey));
      await tester.pump();
      expect(find.byKey(PenBar.zoomKey), findsNothing);
      await h.finish(tester);
    });

    testWidgets('after a stylus, a finger (palm) does not draw', (
      tester,
    ) async {
      final h = await open(tester);
      await drag(tester, const Offset(60, 300), const [
        Offset(200, 300),
      ], kind: PointerDeviceKind.stylus);
      await drawLine(tester, 360);
      expect(strokes(tester), hasLength(1));
      await h.finish(tester);
    });

    testWidgets('back in pen mode leaves pen mode, not the page', (
      tester,
    ) async {
      final h = await open(tester);
      await drawLine(tester, 300);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(EditorScreen), findsOneWidget);
      expect(find.byKey(EditorScreen.toolbarKey), findsOneWidget);
      expect(strokes(tester), hasLength(1));
      await h.finish(tester);
    });

    testWidgets('A004-CR-050 ITEM-SCR06-40: 16 colours in one grid; the pen '
        'and the highlighter keep their own colour', (tester) async {
      await open(tester);
      await tester.tap(find.byKey(PenBar.colourKey));
      await tester.pumpAndSettle();
      for (final p in InkPen.values) {
        expect(find.byKey(InkPalette.swatchKey(p)), findsOneWidget);
      }
      await expectLater(
        find.byType(InkPalette),
        matchesGoldenFile('../../../docs/screens/CR-050/scr06_pen_colours.png'),
      );
      await tester.tap(find.byKey(InkPalette.swatchKey(InkPen.teal)));
      await tester.pumpAndSettle();
      await drawLine(tester, 300);
      expect(strokes(tester).last.pen, InkPen.teal);

      await tester.tap(find.byKey(PenBar.toolKey('highlighter')));
      await tester.pump();
      await tester.tap(find.byKey(PenBar.colourKey));
      await tester.pumpAndSettle();
      // The highlighter starts yellow, not the pen's teal.
      final yellow = tester.widget<InkSwatch>(
        find.descendant(
          of: find.byKey(InkPalette.swatchKey(InkPen.yellow)),
          matching: find.byType(InkSwatch),
        ),
      );
      expect(yellow.selected, isTrue);
      await tester.tap(find.byKey(InkPalette.swatchKey(InkPen.lavender)));
      await tester.pumpAndSettle();
      await drawLine(tester, 360);
      expect(strokes(tester).last.pen, InkPen.lavender);
      expect(strokes(tester).last.tool, InkTool.highlighter);

      await tester.tap(find.byKey(PenBar.toolKey('pen')));
      await tester.pump();
      await drawLine(tester, 420);
      expect(strokes(tester).last.pen, InkPen.teal);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('A004-CR-050 ITEM-SCR06-40: hold still at the end and a rough '
        'circle becomes a neat one; without the hold it stays as drawn', (
      tester,
    ) async {
      await open(tester);
      const c = Offset(180, 330);
      final path = [
        for (var i = 1; i <= 40; i++)
          c +
              Offset.fromDirection(
                -math.pi / 2 + i * 2 * math.pi / 40,
                60 + (i % 3) * 2.0,
              ),
      ];
      // No hold: the line is kept as drawn.
      await drag(tester, c + const Offset(0, -60), path);
      final raw = strokes(tester).last;
      expect(raw.points.length, path.length + 1);

      // Hold: wait at the end before lifting.
      final g = await tester.startGesture(c + const Offset(0, -60));
      for (final p in path) {
        await g.moveTo(p);
        await tester.pump();
      }
      await tester.pump(penHoldTime + const Duration(milliseconds: 50));
      await g.up();
      await tester.pump();
      final neat = strokes(tester).last;
      expect(strokes(tester), hasLength(2));
      final w = tester.getSize(find.byType(PagePenLayer)).width;
      final centre = Offset(
        neat.points.map((p) => p.x).reduce((a, b) => a + b) /
            neat.points.length,
        neat.points.map((p) => p.y).reduce((a, b) => a + b) /
            neat.points.length,
      );
      final r = [
        for (final p in neat.points) (Offset(p.x, p.y) - centre).distance * w,
      ];
      final spread = r.reduce(math.max) - r.reduce(math.min);
      expect(spread, lessThan(2.5), reason: 'all points on one circle');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('pen bar at 200% font: no overflow, Done in view', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final h = await open(tester);
      expect(tester.takeException(), isNull);
      expect(find.byKey(PenBar.doneKey).hitTestable(), findsOneWidget);
      await tester.tap(find.byKey(PenBar.doneKey));
      await tester.pumpAndSettle();
      expect(find.byKey(EditorScreen.penBarKey), findsNothing);
      await h.finish(tester);
    });
  });
}
