// © 2026 G-SS CO.,LTD
// A004-CR-023 phase A: the page fills the screen, tools step aside.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/editor/block_list.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';
import 'package:pagebloom/data/page_blocks.dart';

import '../shell/shell_test.dart' show loadBrandFont;
import 'editor_fakes.dart';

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

  testWidgets('scrolling down hides the tools, scrolling up brings them back', (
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
    // Save never hides.
    expect(find.byKey(EditorScreen.saveKey).hitTestable(), findsOneWidget);
    await tester.dragFrom(const Offset(8, 300), const Offset(0, 120));
    await tester.pumpAndSettle();
    expect(shown(tester, EditorScreen.toolbarKey), isTrue);
    await h.finish(tester);
  });

  testWidgets('the mood row never hides while no mood is picked', (
    tester,
  ) async {
    screen(tester, const Size(360, 640));
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    await tester.enterText(
      find.byKey(EditorScreen.textKey),
      List.filled(60, 'A long line').join('\n'),
    );
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(8, 300), const Offset(0, 250));
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(8, 400), const Offset(0, -200));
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
    final menus = find.byTooltip('Block options');
    expect(menus, findsNothing);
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
}
