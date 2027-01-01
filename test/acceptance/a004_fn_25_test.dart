// © 2026 G-SS CO.,LTD
// A004-FN-25: sticker collection and unlocks (CR-017, CR-018, A004-T-032).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/stickers/sticker_tray.dart';
import 'package:pagebloom/core/gss/ports.dart';
import 'package:pagebloom/core/gss/stickers/sticker_shop.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';
import 'package:pagebloom/features/stickers/sticker_picker.dart';

import '../app/editor/editor_fakes.dart';
import '../app/shell/shell_test.dart' show loadBrandFont;
import '../app/stickers/sticker_fakes.dart';
import '../app/stickers/sticker_shop_test.dart' show phone, pumpPicker;
import '../app/editor/chrome_helpers.dart';

void main() {
  setUpAll(loadBrandFont);

  group('A004-FN-25 Stickers', () {
    testWidgets('A004-AC-FN25-01', (tester) async {
      // Given: a new install, age 13+
      // When:  the user opens Stickers from the editor toolbar
      // Then:  3 per pack usable, lock badges, "6 of 24 collected"; a picked
      //        sticker is placed and saved with the page
      phone(tester);
      final eh = EditorHarness();
      addTearDown(eh.db.close);
      final h = ShopHarness();
      await eh.pumpEditor(tester, eh.editor(stickers: h.shop));
      await tester.tap(find.byKey(EditorScreen.moodKey(3)));
      await tester.tap(find.text('Stickers'));
      await tester.pumpAndSettle();
      // CR-038: the tool opens the tray; All opens the full sheet.
      await tester.tap(find.byKey(StickerTray.allKey));
      await tester.pumpAndSettle();
      expect(find.text('6 of 24 collected'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(StickerPicker),
          matching: find.bySemanticsLabel('Toast'),
        ),
        findsOneWidget,
      ); // free starter, named
      expect(find.bySemanticsLabel(RegExp(r', locked$')), findsNWidgets(18));
      await tester.tap(find.byKey(StickerPicker.tileKey('grump.sheet')));
      await tester.pumpAndSettle();
      await tapSave(tester);
      await tester.pumpAndSettle();
      final row = (await eh.reader.byLocalDate('2026-12-12')).single;
      expect(row.stickerJson, contains('grump.sheet'));
      await eh.finish(tester);
    });

    test('A004-AC-FN25-02', () async {
      // Given: 13+, ads allowed, a video ready
      // When:  the user watches a video for a locked sticker
      // Then:  it unlocks; 3 a day; a skipped video unlocks nothing
      final h = ShopHarness();
      h.ads.earn = false;
      expect(await h.shop.watchToUnlock('goofy.egg'), isFalse);
      expect(h.wallet.owns('goofy.egg'), isFalse);
      h.ads.earn = true;
      for (final id in ['goofy.egg', 'goofy.frog', 'goofy.milk']) {
        expect(await h.shop.watchToUnlock(id), isTrue);
        expect(h.wallet.owns(id), isTrue);
      }
      expect(await h.shop.watchToUnlock('goofy.sock'), isFalse);
      expect(h.wallet.rewardsLeft(h.now), 0);
    });

    testWidgets('A004-AC-FN25-03', (tester) async {
      // Given: under 13 or unknown age
      // When:  the user opens Stickers
      // Then:  owned stickers only; no badges, prices, progress or video
      phone(tester);
      final h = ShopHarness(gates: ShopGates.none);
      await pumpPicker(tester, h.shop);
      expect(find.bySemanticsLabel(RegExp(r', locked$')), findsNothing);
      expect(find.byKey(StickerPicker.progressKey), findsNothing);
      expect(await h.shop.buyPack('goofy_buds'), StorePurchaseResult.failed);
      expect(h.store.bought, isEmpty);
    });

    testWidgets('A004-AC-FN25-04', (tester) async {
      // Given: 13+, store connected
      // When:  the user buys a pack
      // Then:  pack unlocks, up to 3 gifts from other packs, then exactly one
      //        upgrade offer; store prices only
      phone(tester);
      final h = ShopHarness();
      await pumpPicker(tester, h.shop);
      await tester.tap(find.byKey(StickerPicker.tileKey('grump.shroom')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(StickerPicker.buyKey));
      await tester.pumpAndSettle();
      expect(h.wallet.ownsPack('grumplings'), isTrue);
      final gifts = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('stickers.gift.'),
      );
      expect(gifts, findsNWidgets(2)); // grows to 3 as packs are added
      await tester.tap(find.byKey(StickerPicker.giftKey('goofy_buds_a')));
      await tester.pumpAndSettle();
      expect(find.text(r'Get all · $7.99'), findsOneWidget);
      await tester.tap(find.byKey(StickerPicker.upgradeLaterKey));
      await tester.pumpAndSettle();
      expect(find.text('Get every pack'), findsNothing);
      expect(h.store.bought, ['pagebloom.stk_grumplings']);
    });

    testWidgets('A004-AC-FN25-05', (tester) async {
      // Given: store/ads unavailable, or a purchase is pending/fails
      // When:  the user taps a locked sticker or buys
      // Then:  message, no dead buttons; nothing unlocked
      phone(tester);
      final h = ShopHarness()
        ..store.up = false
        ..ads.ready = false;
      await pumpPicker(tester, h.shop);
      await tester.tap(find.byKey(StickerPicker.tileKey('goofy.cloud')));
      await tester.pumpAndSettle();
      expect(
        find.text("Unlocks aren't available right now. Try again later."),
        findsOneWidget,
      );
      expect(find.byKey(StickerPicker.buyKey), findsNothing);
      final p = ShopHarness()..store.next = StorePurchaseResult.pending;
      expect(await p.shop.buyPack('goofy_buds'), StorePurchaseResult.pending);
      expect(p.wallet.ownsPack('goofy_buds'), isFalse);
    });
  });
}
