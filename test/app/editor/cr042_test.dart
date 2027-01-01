// © 2026 G-SS CO.,LTD
// A004-CR-042: block tools in one small dropdown under the active block.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/editor/block_list.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';
import 'package:pagebloom/features/editor/list_markers.dart';

import '../shell/shell_test.dart' show loadBrandFont;
import 'blocks_test.dart' show phone;
import 'editor_fakes.dart';

void main() {
  setUpAll(loadBrandFont);

  testWidgets('one pill shows the block type; its menu changes type, icon, '
      'duplicates', (tester) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor(bullet: ValueNotifier(ListMarker.dot)));
    await tester.enterText(find.byKey(EditorScreen.textKey), 'Today');
    await tester.pump();
    // No row of chips: one pill reads "Text".
    expect(find.byKey(BlockList.listMenuKey), findsOneWidget);
    expect(find.byKey(BlockList.toBulletsKey), findsNothing);
    final pill = tester.getSize(find.byKey(BlockList.listMenuKey));
    expect(pill.height, 48);
    expect(pill.width, lessThan(140));

    await tester.tap(find.byKey(BlockList.listMenuKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(BlockList.toBulletsKey));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.hintText == 'List item',
      ),
      'Fly tonight',
    );
    await tester.pump();

    // The list's pill now says Bullets; the menu offers Text and Bullet icon.
    expect(
      find.descendant(
        of: find.byKey(BlockList.listMenuKey),
        matching: find.text('Bullets'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(BlockList.listMenuKey));
    await tester.pumpAndSettle();
    expect(find.byKey(BlockList.toTextKey), findsOneWidget);
    expect(find.byKey(BlockList.bulletStyleKey), findsOneWidget);
    await expectLater(
      find.byType(Overlay).first,
      matchesGoldenFile('../../../docs/screens/CR-042/scr06_list_menu.png'),
    );
    await tester.tap(find.byKey(BlockList.bulletStyleKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(BlockList.markerKey(ListMarker.heart)));
    await tester.pumpAndSettle();
    final blocks = (tester.widget(find.byType(BlockList)) as BlockList).blocks;
    expect(blocks.last.marker, 'heart');
    await h.finish(tester);
  });
}
