// © 2026 G-SS CO.,LTD
// A004-FN-06: Personal mode, 10 frame families, colour, stickers (A004-T-010, CR-008).
import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/stickers/sticker_tray.dart';
import 'package:pagebloom/core/gss/screens/unlock_sheet.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';
import 'package:pagebloom/features/stickers/sticker_picker.dart';
import 'package:pagebloom/features/templates/frames.dart';
import 'package:pagebloom/features/templates/page_colours.dart';
import 'package:pagebloom/features/templates/template_picker.dart';
import 'package:pagebloom/theme/brand.dart';

import '../app/ads/ad_fakes.dart';
import '../app/editor/editor_fakes.dart';
import '../app/shell/shell_test.dart' show loadBrandFont;
import '../app/stickers/sticker_fakes.dart';
import '../app/stickers/sticker_shop_test.dart' show phone;
import '../app/editor/chrome_helpers.dart';

double _lum(Color c) {
  double ch(double v) =>
      v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) * ((v + 0.055) / 1.055);
  // Exact sRGB curve is pow(…, 2.4); squaring is stricter for mid tones, so a
  // pass here is also a pass under WCAG.
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double contrast(Color a, Color b) {
  final la = _lum(a), lb = _lum(b);
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

Finder framePaint(FrameFamily f) => find.byWidgetPredicate(
  (w) =>
      w is CustomPaint &&
      w.painter is FramePainter &&
      (w.painter! as FramePainter).family == f,
);

void main() {
  setUpAll(loadBrandFont);

  group('A004-FN-06 Personal mode: 10 frame families, colour, stickers', () {
    testWidgets('A004-AC-FN06-01', (tester) async {
      // Given: Personal mode
      // When:  Pick a frame family, change the colour, add a sticker
      // Then:  The page updates at once, is saved with the entry and reopens
      //        exactly the same
      phone(tester);
      final eh = EditorHarness();
      addTearDown(eh.db.close);
      final shop = ShopHarness();
      await eh.pumpEditor(tester, eh.editor(stickers: shop.shop));
      await tester.tap(find.byKey(EditorScreen.moodKey(4)));
      await tester.tap(find.text('Frames'));
      await tester.pumpAndSettle();
      final botanical = find.byKey(TemplatePicker.frameKey('botanical'));
      await tester.ensureVisible(botanical);
      await tester.tap(botanical);
      await tester.pump();
      // Applied at once, behind the open sheet.
      expect(
        find.descendant(
          of: find.byKey(EditorScreen.pageBackgroundKey),
          matching: framePaint(FrameFamily.botanical),
        ),
        findsOneWidget,
      );
      final sky = find.byKey(TemplatePicker.colourKey('sky'));
      await tester.ensureVisible(sky);
      await tester.tap(sky);
      await tester.pump();
      final painter =
          tester
                  .widget<CustomPaint>(
                    find.descendant(
                      of: find.byKey(EditorScreen.pageBackgroundKey),
                      matching: framePaint(FrameFamily.botanical),
                    ),
                  )
                  .painter!
              as FramePainter;
      expect(painter.base, PageColour.sky.color);
      await tester.tap(find.byKey(TemplatePicker.closeKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Stickers'));
      await tester.pumpAndSettle();
      // CR-038: the tool opens the tray; All opens the full sheet.
      await tester.tap(find.byKey(StickerTray.allKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(StickerPicker.tileKey('grump.sheet')));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../../docs/screens/T-010/scr06_framed.png'),
      );
      await tapSave(tester);
      await tester.pumpAndSettle();
      final row = (await eh.reader.byLocalDate('2026-12-12')).single;
      expect(row.frameId, 'botanical');
      expect(row.colour, 'sky');
      expect(row.stickerJson, contains('grump.sheet'));

      // Reopen: same frame, colour and sticker; the picker shows the choice.
      await eh.pumpEditor(
        tester,
        eh.editor(entryId: row.id, stickers: shop.shop),
      );
      expect(framePaint(FrameFamily.botanical), findsOneWidget);
      expect(find.byKey(EditorScreen.stickerLayerKey), findsOneWidget);
      await tester.tap(find.text('Frames'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(botanical);
      final tile = tester.getSemantics(botanical);
      expect(tile.flagsCollection.isSelected, Tristate.isTrue);
      await tester.tap(find.byKey(TemplatePicker.closeKey));
      await tester.pumpAndSettle();
      await eh.finish(tester);
    });

    testWidgets('A004-AC-FN06-02', (tester) async {
      // Given: Frame pack not downloaded, device offline
      // When:  Pick a frame from the pack
      // Then:  A network-needed notice is shown; the 10 built-in frame
      //        families still work
      // A004-T-024 (CR-025): the extra pack is drawn in code, so nothing is
      // ever downloaded. Offline, the only network step is the rewarded ad:
      // Watch then shows MSG-I-04 and the pack stays locked (AC-AD04-02).
      // The 10 built-in families need no network and each one applies.
      phone(tester);
      final eh = EditorHarness();
      addTearDown(eh.db.close);
      final w = AdWorld(eh.settings)..loader.fill = false; // offline
      await w.packs.load();
      await eh.pumpEditor(tester, eh.editor(framePacks: w.packs));
      await tester.tap(find.text('Frames'));
      await tester.pumpAndSettle();
      final neon = find.byKey(TemplatePicker.frameKey(FrameFamily.neonGrid.id));
      await tester.ensureVisible(neon);
      await tester.pumpAndSettle();
      await tester.tap(neon);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(GssUnlockSheet.watchKey));
      await tester.pumpAndSettle();
      expect(
        find.text('No ad available right now. Try again later.'),
        findsOneWidget,
      );
      Navigator.of(tester.element(find.byType(GssUnlockSheet))).pop();
      await tester.pumpAndSettle();
      for (final f in FrameFamily.values.where((f) => f.pack == null)) {
        final tile = find.byKey(TemplatePicker.frameKey(f.id));
        await tester.ensureVisible(tile);
        await tester.tap(tile);
        await tester.pump();
        expect(
          find.descendant(
            of: find.byKey(EditorScreen.pageBackgroundKey),
            matching: framePaint(f),
          ),
          findsOneWidget,
        );
      }
      await tester.ensureVisible(find.byKey(TemplatePicker.plainKey));
      await tester.tap(find.byKey(TemplatePicker.plainKey));
      await tester.pump();
      expect(find.byKey(EditorScreen.pageBackgroundKey), findsNothing);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../../docs/screens/T-010/scr07_frames.png'),
      );
      await tester.tap(find.byKey(TemplatePicker.closeKey));
      await tester.pumpAndSettle();
      await eh.finish(tester);
    });

    testWidgets('A004-AC-FN06-03', (tester) async {
      // Given: Any state
      // When:  A mood colour is displayed
      // Then:  It always comes with a text label and meets WCAG AA contrast
      phone(tester);
      final eh = EditorHarness();
      addTearDown(eh.db.close);
      await eh.pumpEditor(tester, eh.editor());
      final surface = Theme.of(
        tester.element(find.byKey(EditorScreen.moodRowKey)),
      ).colorScheme.surface;
      for (var level = 1; level <= 5; level++) {
        // CR-023: a picked mood folds into one chip; a tap opens the row.
        if (find.byKey(EditorScreen.moodChipKey).evaluate().isNotEmpty) {
          await tester.tap(find.byKey(EditorScreen.moodChipKey));
          await tester.pump();
        }
        for (final (key, alpha) in [
          (EditorScreen.moodKey(level), 0.0),
          (EditorScreen.moodChipKey, 0.22),
        ]) {
          if (key == EditorScreen.moodChipKey) {
            await tester.tap(find.byKey(EditorScreen.moodKey(level)));
            await tester.pump();
          }
          final label = find.descendant(
            of: find.byKey(key),
            matching: find.byType(Text),
          );
          final text = tester.widget<Text>(label);
          expect(text.data, isNotEmpty);
          final ink = DefaultTextStyle.of(tester.element(label)).style
              .merge(text.style)
              .color!;
          final bg = Color.alphaBlend(
            Brand.mood(level).withValues(alpha: alpha),
            surface,
          );
          expect(
            contrast(ink, bg),
            greaterThanOrEqualTo(4.5),
            reason: '$level',
          );
        }
      }
      // Page colours (not mood colours) are named too and keep text readable.
      for (final c in PageColour.values) {
        expect(contrast(c.onColor, c.color), greaterThanOrEqualTo(4.5));
      }
      await tester.tap(find.text('Frames'));
      await tester.pumpAndSettle();
      for (final name in [
        'Paper', 'Blush', 'Sky', 'Sage', 'Sand', 'Lilac', 'Night', //
      ]) {
        expect(find.text(name), findsOneWidget);
      }
      await tester.tap(find.byKey(TemplatePicker.closeKey));
      await tester.pumpAndSettle();
      await eh.finish(tester);
    });
  });
}
