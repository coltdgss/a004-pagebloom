// © 2026 G-SS CO.,LTD
// A004-CR-023 phase A: the page fills the screen, tools step aside.
import 'package:flutter/rendering.dart' show RenderEditable;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/editor/block_list.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';
import 'package:pagebloom/data/page_blocks.dart';
import 'package:pagebloom/data/repos/entry_repository.dart';
import 'package:pagebloom/features/page/page_render.dart';
import 'package:pagebloom/features/templates/frames.dart';
import 'package:pagebloom/features/templates/template_picker.dart';
import 'package:pagebloom/app/app.dart';

import '../today/today_fakes.dart' show testNow;

import '../shell/shell_test.dart' show loadBrandFont;
import 'editor_fakes.dart';
import 'chrome_helpers.dart';

void main() {
  setUpAll(loadBrandFont);

  void screen(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  bool shown(WidgetTester tester, Key key) {
    final f = find.byKey(key);
    if (f.evaluate().isEmpty) return false;
    return tester.getSize(f).height > 0 &&
        tester.getRect(f).top < tester.view.physicalSize.height &&
        // A folded bar is clipped to zero height by its parent.
        tester
                .getSize(
                  find.ancestor(of: f, matching: find.byType(ClipRect)).first,
                )
                .height >
            0;
  }

  testWidgets('a picked mood folds into one chip; a tap opens the five', (
    tester,
  ) async {
    screen(tester, const Size(360, 640));
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    for (var l = 1; l <= 5; l++) {
      expect(find.byKey(EditorScreen.moodKey(l)), findsOneWidget);
    }
    await tester.tap(find.byKey(EditorScreen.moodKey(4)));
    await tester.pump();
    expect(find.byKey(EditorScreen.moodChipKey), findsOneWidget);
    expect(find.byKey(EditorScreen.moodKey(1)), findsNothing);
    await tester.tap(find.byKey(EditorScreen.moodChipKey));
    await tester.pump();
    expect(find.byKey(EditorScreen.moodKey(2)), findsOneWidget);
    await tester.tap(find.byKey(EditorScreen.moodKey(2)));
    await tester.pump();
    expect(find.byKey(EditorScreen.moodChipKey), findsOneWidget);
    await h.finish(tester);
  });

  testWidgets('scrolling down hides the tools; CR-029: only the faded '
      'buttons bring them back', (
    tester,
  ) async {
    screen(tester, const Size(360, 640));
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    await tester.tap(find.byKey(EditorScreen.moodKey(3)));
    await tester.enterText(
      find.byKey(EditorScreen.textKey),
      List.filled(60, 'A long line').join('\n'),
    );
    await tester.pumpAndSettle();
    // Following the cursor is not a user scroll: the tools stay.
    expect(shown(tester, EditorScreen.toolbarKey), isTrue);
    await tester.dragFrom(const Offset(8, 300), const Offset(0, 250));
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(8, 400), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(shown(tester, EditorScreen.toolbarKey), isFalse);
    expect(shown(tester, EditorScreen.moodRowKey), isFalse);
    // A004-CR-029: Save folds into the top button with the rest.
    expect(find.byKey(EditorScreen.saveKey).hitTestable(), findsNothing);
    expect(find.byKey(EditorScreen.topToggleKey).hitTestable(), findsOneWidget);
    // Scrolling back up no longer brings the tools back.
    await tester.dragFrom(const Offset(8, 300), const Offset(0, 120));
    await tester.pumpAndSettle();
    expect(shown(tester, EditorScreen.toolbarKey), isFalse);
    await tester.tap(find.byKey(EditorScreen.bottomToggleKey));
    await tester.pumpAndSettle();
    expect(shown(tester, EditorScreen.toolbarKey), isTrue);
    await showTopTools(tester);
    expect(find.byKey(EditorScreen.saveKey).hitTestable(), findsOneWidget);
    await h.finish(tester);
  });

  testWidgets('CR-029: the mood row folds with the top bar even before a '
      'mood is picked; the top button brings it back', (tester) async {
    screen(tester, const Size(360, 640));
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    expect(shown(tester, EditorScreen.moodRowKey), isTrue);
    await tester.enterText(
      find.byKey(EditorScreen.textKey),
      List.filled(60, 'A long line').join('\n'),
    );
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(8, 300), const Offset(0, 250));
    await tester.pumpAndSettle();
    expect(shown(tester, EditorScreen.moodRowKey), isFalse);
    await showTopTools(tester);
    await tester.pumpAndSettle();
    expect(shown(tester, EditorScreen.moodRowKey), isTrue);
    await h.finish(tester);
  });

  testWidgets('focus mode: only close, focus and Save stay; it comes back', (
    tester,
  ) async {
    screen(tester, const Size(360, 640));
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    await tester.tap(find.byKey(EditorScreen.moodKey(3)));
    await tester.pump();
    expect(find.byTooltip('Focus mode'), findsOneWidget);
    await tester.tap(find.byKey(EditorScreen.focusKey));
    await tester.pumpAndSettle();
    expect(shown(tester, EditorScreen.toolbarKey), isFalse);
    expect(shown(tester, EditorScreen.moodRowKey), isFalse);
    expect(find.byKey(EditorScreen.saveKey).hitTestable(), findsOneWidget);
    expect(find.byTooltip('Show tools'), findsOneWidget);
    // Hidden tools are not read by screen readers either.
    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel('Add block'), findsNothing);
    semantics.dispose();
    await tester.tap(find.byKey(EditorScreen.focusKey));
    await tester.pumpAndSettle();
    expect(shown(tester, EditorScreen.toolbarKey), isTrue);
    await h.finish(tester);
  });

  testWidgets('a wide screen keeps lines at 680 dp or less, centred', (
    tester,
  ) async {
    screen(tester, const Size(1200, 900));
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    final r = tester.getRect(find.byKey(EditorScreen.textKey));
    expect(r.width, lessThanOrEqualTo(EditorScreen.maxLine));
    expect((r.center.dx - 600).abs(), lessThan(2));
    await h.finish(tester);
  });

  testWidgets('blocks have no box; with a screen reader every menu shows', (
    tester,
  ) async {
    screen(tester, const Size(360, 640));
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    for (final k in [BlockKind.quote, BlockKind.divider]) {
      await tester.tap(find.text('Add block'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(BlockList.addKindKey(k)));
      await tester.pumpAndSettle();
    }
    // CR-028: a new page starts with the cursor in the text, so that text is
    // the block in use and only its menu shows; the added blocks show none.
    final menus = find.byTooltip('Block options');
    expect(menus, findsOneWidget);
    final boxes = find.descendant(
      of: find.byType(BlockList),
      matching: find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration! as BoxDecoration).color != null,
      ),
    );
    expect(boxes, findsNothing);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pump();
    expect(menus, findsNWidgets(3));
    await h.finish(tester);
  });

  testWidgets('Android check 13/12: a scroll that starts at the top hides '
      'the tools', (tester) async {
    screen(tester, const Size(360, 640));
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    await tester.tap(find.byKey(EditorScreen.moodKey(3)));
    await tester.enterText(
      find.byKey(EditorScreen.textKey),
      List.filled(60, 'A long line').join('\n'),
    );
    await tester.pumpAndSettle();
    // Back to the very top first, then one slow scroll down.
    await tester.dragFrom(const Offset(8, 300), const Offset(0, 3000));
    await tester.pumpAndSettle();
    // A004-CR-029: touching the page folded the bars; open the toolbar again.
    await showBottomTools(tester);
    expect(shown(tester, EditorScreen.toolbarKey), isTrue);
    final g = await tester.startGesture(const Offset(8, 400));
    for (var i = 0; i < 10; i++) {
      await g.moveBy(const Offset(0, -12));
      await tester.pump(const Duration(milliseconds: 30));
    }
    await g.up();
    await tester.pumpAndSettle();
    expect(shown(tester, EditorScreen.toolbarKey), isFalse);
    await h.finish(tester);
  });

  testWidgets('Android check 13/12: on the Notebook frame each line of text '
      'sits on a rule, in the Editor and in Page view', (tester) async {
    screen(tester, const Size(360, 640));
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    await tester.tap(find.byKey(EditorScreen.moodKey(3)));
    await tester.tap(find.text('Frames'));
    await tester.pumpAndSettle();
    final tile = find.byKey(TemplatePicker.frameKey('notebook'));
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(TemplatePicker.doneKey));
    await tester.pumpAndSettle();
    final gap = FrameFamily.notebook.ruleGap(360)!;
    final field = tester.widget<TextField>(find.byKey(EditorScreen.textKey));
    final style = field.style!;
    expect(style.fontSize! * style.height!, closeTo(gap, .01));
    // Rules start where the text starts.
    final rulesTop = tester.getTopLeft(find.byKey(EditorScreen.rulesKey)).dy;
    final textTop = tester.getTopLeft(find.byKey(EditorScreen.textKey)).dy;
    expect((rulesTop - textTop).abs(), lessThan(1));
    // The rendered line height equals the gap: 3 lines are 3 gaps tall.
    await tester.enterText(find.byKey(EditorScreen.textKey), 'One\nTwo\nThree');
    await tester.pump();
    final editable = tester.allRenderObjects
        .whereType<RenderEditable>()
        .firstWhere((r) => r.text?.toPlainText() == 'One\nTwo\nThree');
    final line1 = editable.getLocalRectForCaret(const TextPosition(offset: 0));
    final line3 = editable.getLocalRectForCaret(const TextPosition(offset: 8));
    expect(line3.top - line1.top, closeTo(2 * gap, 1));
    await expectLater(
      find.byType(EditorScreen),
      matchesGoldenFile('../../../docs/screens/CR-023/scr06_notebook.png'),
    );
    await h.finish(tester);

    // Page view uses the same line height.
    final id = await EntryWriter(h.db, clock: () => testNow).create(
      const EntryDraft(
        mode: 'personal',
        mood: 3,
        localDate: '2026-12-12',
        body: 'One\nTwo lines of words on the rules\nThree',
        frameId: 'notebook',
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
    await expectLater(
      find.byType(PageRender),
      matchesGoldenFile('../../../docs/screens/CR-023/scr09_notebook.png'),
    );
    final text = tester.widget<Text>(find.textContaining('Two lines'));
    expect(text.style!.fontSize! * text.style!.height!, closeTo(gap, .01));
    // Emulator recheck 13/12: a long page is ruled under every line.
    final long = await EntryWriter(h.db, clock: () => testNow).create(
      EntryDraft(
        mode: 'personal',
        mood: 3,
        localDate: '2026-12-11',
        body: List.generate(40, (i) => 'Line ${i + 1}').join('\n'),
        frameId: 'notebook',
      ),
    );
    final longData = (await tester.runAsync(
      () => PageData.load(h.reader, long),
    ))!;
    await tester.pumpWidget(
      PagebloomApp(
        home: Scaffold(
          body: ListView(children: [PageRender(data: longData)]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final rules = find.descendant(
      of: find.byType(PageRender),
      matching: find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is RulesPainter,
      ),
    );
    final last = find.textContaining('Line 40');
    await tester.ensureVisible(last);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(rules).bottom,
      greaterThan(tester.getRect(last).bottom),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
