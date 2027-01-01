// © 2026 G-SS CO.,LTD
// T-024: locked Dreamy pack in the Frames sheet and the SCR-16 unlock sheet.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/core/gss/screens/unlock_sheet.dart';
import 'package:pagebloom/features/templates/frames.dart';
import 'package:pagebloom/features/templates/template_picker.dart';

import '../../acceptance/a004_fn_13_test.dart' show openFrames, tapFrame;
import '../editor/editor_fakes.dart';
import '../shell/shell_test.dart' show loadBrandFont;
import '../stickers/sticker_shop_test.dart' show phone;
import 'ad_fakes.dart';

void main() {
  setUpAll(loadBrandFont);

  testWidgets('locked pack tiles and the unlock sheet', (tester) async {
    phone(tester);
    final eh = EditorHarness();
    addTearDown(eh.db.close);
    final w = AdWorld(eh.settings);
    await openFrames(tester, eh, w);
    final tile = find.byKey(TemplatePicker.frameKey(FrameFamily.neonGrid.id));
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../../docs/screens/T-024/scr07_locked.png'),
    );
    await tapFrame(tester, FrameFamily.neonGrid);
    expect(find.byType(GssUnlockSheet), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../../docs/screens/T-024/scr16_unlock.png'),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
