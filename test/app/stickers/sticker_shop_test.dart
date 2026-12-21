// © 2026 G-SS CO.,LTD
// A004-T-032: sticker unlocks, gift choice, one upgrade offer (CR-017/018).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/stickers/sticker_tray.dart';
import 'package:pagebloom/core/gss/ports.dart';
import 'package:pagebloom/core/gss/stickers/sticker_shop.dart';
import 'package:pagebloom/core/gss/stickers/sticker_wallet.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';
import 'package:pagebloom/features/stickers/sticker_picker.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/core/gss/stickers/character_stickers.dart';
import 'package:pagebloom/features/entries/entry_card.dart';
import 'package:pagebloom/features/page/page_render.dart';

import '../editor/editor_fakes.dart';
import '../shell/shell_test.dart' show loadBrandFont;
import 'sticker_fakes.dart';
import '../editor/chrome_helpers.dart';

void phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> pumpPicker(WidgetTester tester, StickerShop shop) async {
  await tester.pumpWidget(
    PagebloomApp(
      home: Builder(
        builder: (ctx) => Scaffold(
          body: Center(
            child: TextButton(
              key: const ValueKey('open'),
              onPressed: () => showStickerPicker(ctx, shop),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.byKey(const ValueKey('open')));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadBrandFont);

  group('wallet and shop', () {
    test('3 free stickers per pack; nothing else owned at start', () {
      final h = ShopHarness();
      expect(h.wallet.collected, 6);
      expect(h.wallet.owns('goofy.toast'), isTrue);
      expect(h.wallet.owns('goofy.cloud'), isFalse);
      expect(h.wallet.ownsAll, isFalse);
    });

    test(
      'rewarded unlock: 3 a day, resets the next day, kept on disk',
      () async {
        final h = ShopHarness();
        for (final id in ['goofy.cloud', 'goofy.egg', 'goofy.potato']) {
          expect(await h.shop.watchToUnlock(id), isTrue);
        }
        expect(h.wallet.rewardsLeft(h.now), 0);
        expect(await h.shop.watchToUnlock('goofy.frog'), isFalse);
        expect(h.ads.shown, 3);
        expect((await h.shop.choicesFor('goofy.frog')).watch, isFalse);
        h.now = h.now.add(const Duration(days: 1));
        expect(h.wallet.rewardsLeft(h.now), 3);

        final again = StickerWallet(h.kv, h.wallet.catalog);
        await again.load();
        expect(again.owns('goofy.potato'), isTrue);
        expect(again.collected, 9);
      },
    );

    test('a skipped video unlocks nothing', () async {
      final h = ShopHarness()..ads.earn = false;
      expect(await h.shop.watchToUnlock('goofy.cloud'), isFalse);
      expect(h.wallet.owns('goofy.cloud'), isFalse);
    });

    test('under 13: no locked stickers, no prices, no buying', () async {
      final h = ShopHarness(gates: ShopGates.none);
      expect(h.shop.showLocked, isFalse);
      final c = await h.shop.choicesFor('goofy.cloud');
      expect(c.any, isFalse);
      expect(await h.shop.buyPack('goofy_buds'), StorePurchaseResult.failed);
      expect(await h.shop.watchToUnlock('goofy.cloud'), isFalse);
      expect(h.store.bought, isEmpty);
      expect(h.ads.shown, 0);
    });

    test(
      'buy a pack: gift of up to 3 from other packs, then one offer',
      () async {
        final h = ShopHarness();
        final c = await h.shop.choicesFor('goofy.cloud');
        expect(c.packPrice, r'$1.99');
        expect(
          await h.shop.buyPack('goofy_buds'),
          StorePurchaseResult.purchased,
        );
        expect(h.store.bought, ['pagebloom.stk_goofy_buds']);
        expect(h.wallet.ownsPack('goofy_buds'), isTrue);
        expect(h.wallet.pendingGiftFor, 'goofy_buds');
        final gifts = h.wallet.giftOptionsFor('goofy_buds');
        expect(gifts.length, lessThanOrEqualTo(3));
        expect(gifts.every((g) => g.packId != 'goofy_buds'), isTrue);
        await h.wallet.chooseGift(gifts.first);
        expect(h.wallet.pendingGiftFor, isNull);
        expect(gifts.first.stickerIds.every(h.wallet.owns), isTrue);
        // The chosen gift is not offered again.
        expect(
          h.wallet.giftOptionsFor('goofy_buds'),
          isNot(contains(gifts.first)),
        );

        final offer = await h.shop.upgradeOffer();
        expect(offer!.productId, 'pagebloom.stk_all_packs');
        expect(await h.shop.buyBundle(), StorePurchaseResult.purchased);
        expect(h.wallet.ownsAll, isTrue);
        expect(await h.shop.upgradeOffer(), isNull);
      },
    );

    test('pending and failed purchases grant nothing', () async {
      final h = ShopHarness()..store.next = StorePurchaseResult.pending;
      await h.shop.buyPack('grumplings');
      expect(h.wallet.ownsPack('grumplings'), isFalse);
      h.store.next = StorePurchaseResult.failed;
      await h.shop.buyPack('grumplings');
      expect(h.wallet.ownsPack('grumplings'), isFalse);
    });

    test('restore on a new phone: packs come back, no new gift', () async {
      final h = ShopHarness()..store.ownedIds = {'pagebloom.stk_grumplings'};
      await h.shop.restore();
      expect(h.wallet.ownsPack('grumplings'), isTrue);
      expect(h.wallet.pendingGiftFor, isNull);
    });
  });

  group('picker', () {
    testWidgets('free and locked tiles, progress, golden', (tester) async {
      phone(tester);
      final h = ShopHarness();
      await pumpPicker(tester, h.shop);
      expect(find.text('6 of 24 collected'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r', locked$')), findsWidgets);
      expect(find.bySemanticsLabel('Toast'), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../../../docs/screens/T-032/sticker_picker.png'),
      );
    });

    testWidgets('locked -> buy -> pick a gift -> exactly one offer', (
      tester,
    ) async {
      phone(tester);
      final h = ShopHarness();
      await pumpPicker(tester, h.shop);
      await tester.tap(find.byKey(StickerPicker.tileKey('goofy.cloud')));
      await tester.pumpAndSettle();
      expect(find.byKey(StickerPicker.watchKey), findsOneWidget);
      expect(find.text(r'Get the whole pack · $1.99'), findsOneWidget);
      await tester.tap(find.byKey(StickerPicker.buyKey));
      await tester.pumpAndSettle();
      expect(find.text('Pick a free gift'), findsOneWidget);
      await tester.tap(find.byKey(StickerPicker.giftKey('grumplings_a')));
      await tester.pumpAndSettle();
      expect(find.text('Get every pack'), findsOneWidget);
      await tester.tap(find.byKey(StickerPicker.upgradeLaterKey));
      await tester.pumpAndSettle();
      // Back on the picker; no second offer.
      expect(find.text('Get every pack'), findsNothing);
      expect(find.text('Pick a free gift'), findsNothing);
      expect(find.text('19 of 24 collected'), findsOneWidget);
      expect(h.store.bought, ['pagebloom.stk_goofy_buds']);
    });

    testWidgets('watch a video unlocks the sticker', (tester) async {
      phone(tester);
      final h = ShopHarness();
      await pumpPicker(tester, h.shop);
      await tester.tap(find.byKey(StickerPicker.tileKey('goofy.cloud')));
      await tester.pumpAndSettle();
      expect(find.text('3 video unlocks left today'), findsOneWidget);
      await tester.tap(find.byKey(StickerPicker.watchKey));
      await tester.pumpAndSettle();
      expect(find.text('Sticker unlocked'), findsOneWidget);
      expect(h.wallet.owns('goofy.cloud'), isTrue);
    });

    testWidgets('store and ads offline: the sheet says so, no dead buttons', (
      tester,
    ) async {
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
      expect(find.byKey(StickerPicker.watchKey), findsNothing);
    });

    testWidgets('under 13: only owned stickers, no progress bar', (
      tester,
    ) async {
      phone(tester);
      final h = ShopHarness(gates: ShopGates.none);
      await pumpPicker(tester, h.shop);
      expect(find.bySemanticsLabel(RegExp(r', locked$')), findsNothing);
      expect(find.byKey(StickerPicker.progressKey), findsNothing);
      expect(
        find.bySemanticsLabel('Toast'),
        findsOneWidget,
      ); // free starter, named
    });

    testWidgets('CR-010 word stickers: free for every age band, named in '
        'English, a tap picks one', (tester) async {
      phone(tester);
      final h = ShopHarness(gates: ShopGates.none); // under 13 too
      await pumpPicker(tester, h.shop);
      await tester.scrollUntilVisible(find.text('Words'), 200);
      final tile = find.byKey(StickerPicker.tileKey('word.saranghae'));
      await tester.scrollUntilVisible(tile, 200);
      // CR-035: the Washi and paper section sits above the words.
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Love you, in Korean'), findsOneWidget);
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(find.byType(StickerPicker), findsNothing); // picked, sheet closed
    });
  });

  testWidgets(
    'editor: Stickers tool places a free sticker, saved with the page',
    (tester) async {
      phone(tester);
      final eh = EditorHarness();
      addTearDown(eh.db.close);
      final h = ShopHarness();
      await eh.pumpEditor(tester, eh.editor(stickers: h.shop));
      await tester.tap(find.byKey(EditorScreen.moodKey(4)));
      await tester.tap(find.text('Stickers'));
      await tester.pumpAndSettle();
      // CR-038: the tool opens the tray; All opens the full sheet.
      await tester.tap(find.byKey(StickerTray.allKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(StickerPicker.tileKey('goofy.toast')));
      await tester.pumpAndSettle();
      expect(find.byKey(EditorScreen.stickerLayerKey), findsOneWidget);
      await tapSave(tester);
      await tester.pumpAndSettle();
      final row = (await eh.reader.byLocalDate('2026-12-12')).single;
      expect(row.stickerJson, contains('goofy.toast'));
      await eh.finish(tester);
    },
  );

  testWidgets('CR-022: a sticker scrolls with the page and stays on its spot', (
    tester,
  ) async {
    phone(tester);
    final eh = EditorHarness();
    addTearDown(eh.db.close);
    final h = ShopHarness();
    await eh.pumpEditor(tester, eh.editor(stickers: h.shop));
    await tester.tap(find.byKey(EditorScreen.moodKey(4)));
    await tester.enterText(
      find.byKey(EditorScreen.textKey),
      List.filled(60, 'A long line').join('\n'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stickers'));
    await tester.pumpAndSettle();
    // CR-038: the tool opens the tray; All opens the full sheet.
    await tester.tap(find.byKey(StickerTray.allKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(StickerPicker.tileKey('goofy.toast')));
    await tester.pumpAndSettle();
    final sticker = find.descendant(
      of: find.byKey(EditorScreen.stickerLayerKey),
      matching: find.byType(RawGestureDetector),
    );
    // A004-CR-029: the first touch on the page folds the bars; let the page
    // settle into its folded size before measuring.
    await tester.dragFrom(const Offset(8, 400), const Offset(0, -1));
    await tester.pumpAndSettle();
    final before = tester.getCenter(sticker.first).dy;
    // Typing left the page scrolled to its end. Scroll back up from the
    // left edge, away from the sticker: the sticker goes down with the page.
    await tester.dragFrom(const Offset(8, 400), const Offset(0, 200));
    await tester.pumpAndSettle();
    final after = tester.getCenter(sticker.first).dy;
    expect(after - before, greaterThan(150));
    await eh.finish(tester);
  });

  testWidgets('Android check 13/12: a new sticker sits below the mood and '
      'date in Page view, and list cards show the page look', (tester) async {
    phone(tester);
    final eh = EditorHarness();
    addTearDown(eh.db.close);
    final h = ShopHarness();
    await eh.pumpEditor(tester, eh.editor(stickers: h.shop));
    await tester.tap(find.byKey(EditorScreen.moodKey(4)));
    await tester.enterText(
      find.byKey(EditorScreen.textKey),
      'Words that must stay readable\nSecond line of the page',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stickers'));
    await tester.pumpAndSettle();
    // CR-038: the tool opens the tray; All opens the full sheet.
    await tester.tap(find.byKey(StickerTray.allKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(StickerPicker.tileKey('goofy.toast')));
    await tester.pumpAndSettle();
    await tapSave(tester);
    await tester.pumpAndSettle();
    final row = (await eh.reader.byLocalDate('2026-12-12')).single;
    final data = (await tester.runAsync(
      () => PageData.load(eh.reader, row.id),
    ))!;
    await tester.pumpWidget(
      PagebloomApp(
        home: Scaffold(
          body: ListView(
            children: [
              EntryCard(entry: row),
              PageRender(data: data),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('entry.thumb')), findsOneWidget);
    final date = tester.getRect(
      find.descendant(
        of: find.byType(PageRender),
        matching: find.textContaining('2026'),
      ),
    );
    final sticker = tester.getRect(
      find
          .descendant(
            of: find.byType(PageRender),
            matching: find.byType(CharacterStickerView),
          )
          .last, // CR-037: the first copy is the sticker's shadow
    );
    expect(sticker.top, greaterThanOrEqualTo(date.bottom));
    final words = tester.getRect(
      find.descendant(
        of: find.byType(PageRender),
        matching: find.textContaining('Second line'),
      ),
    );
    // Not over the words either: the sticker sits below the text.
    expect(sticker.top, greaterThanOrEqualTo(words.bottom));
    await eh.finish(tester);
  });
}
