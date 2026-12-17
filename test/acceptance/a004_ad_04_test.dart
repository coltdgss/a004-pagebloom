// © 2026 G-SS CO.,LTD
// A004-AD-04: rewarded unlock of a frame pack (A004-T-024, SCR-16).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/core/gss/screens/unlock_sheet.dart';
import 'package:pagebloom/features/templates/frames.dart';
import 'package:pagebloom/features/templates/template_picker.dart';

import '../app/ads/ad_fakes.dart';
import '../app/editor/editor_fakes.dart';
import '../app/shell/shell_test.dart' show loadBrandFont;
import '../app/stickers/sticker_shop_test.dart' show phone;
import 'a004_fn_13_test.dart' show openFrames, tapFrame;

Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(loadBrandFont);

  group('A004-AD-04 Rewarded unlock of a frame pack', () {
    testWidgets('A004-AC-AD04-01', (tester) async {
      // Given: Age under 13
      // When:  User opens a locked pack
      // Then:  Pack is free; no ad offered (RULE-11, A004-DEC-09)
      phone(tester);
      final eh = EditorHarness();
      addTearDown(eh.db.close);
      final w = AdWorld(eh.settings)
        ..request = null
        ..u13 = true;
      await openFrames(tester, eh, w);
      expect(find.bySemanticsLabel(RegExp('locked')), findsNothing);
      await tapFrame(tester, FrameFamily.neonGrid);
      expect(find.byType(GssUnlockSheet), findsNothing);
      expect(w.loader.requests, isEmpty);
      await tester.tap(find.byKey(TemplatePicker.doneKey));
      await tester.pumpAndSettle();
      await unmount(tester);
    });

    testWidgets('A004-AC-AD04-02', (tester) async {
      // Given: No fill or offline
      // When:  User taps Watch
      // Then:  MSG-I-04, pack stays locked
      phone(tester);
      final eh = EditorHarness();
      addTearDown(eh.db.close);
      final w = AdWorld(eh.settings)..loader.fill = false;
      await openFrames(tester, eh, w);
      await tapFrame(tester, FrameFamily.pinkStage);
      await tester.tap(find.byKey(GssUnlockSheet.watchKey));
      await tester.pumpAndSettle();
      expect(
        find.text('No ad available right now. Try again later.'),
        findsOneWidget,
      );
      expect(w.packs.isOpen(FrameFamily.pinkStage), isFalse);
      expect(await eh.settings.read('frames.unlocked'), isNull);
      await unmount(tester);
    });

    testWidgets('A004-AC-AD04-03', (tester) async {
      // Given: User closes the ad before the reward
      // When:  Ad closes
      // Then:  Pack stays locked; offer stays available
      phone(tester);
      final eh = EditorHarness();
      addTearDown(eh.db.close);
      final w = AdWorld(eh.settings)..loader.earn = false;
      await openFrames(tester, eh, w);
      await tapFrame(tester, FrameFamily.neonGrid);
      await tester.tap(find.byKey(GssUnlockSheet.watchKey));
      await tester.pumpAndSettle();
      expect(w.loader.rewardedShown, 1);
      expect(w.packs.isOpen(FrameFamily.neonGrid), isFalse);
      // The sheet stays, Watch still offered; a second try can earn it.
      expect(find.byKey(GssUnlockSheet.watchKey), findsOneWidget);
      w.loader.earn = true;
      await tester.tap(find.byKey(GssUnlockSheet.watchKey));
      await tester.pumpAndSettle();
      expect(w.packs.isOpen(FrameFamily.neonGrid), isTrue);
      expect(find.byType(GssUnlockSheet), findsNothing);
      await unmount(tester);
    });
  });
}
