// © 2026 G-SS CO.,LTD
// A004-FN-07: export or share a page as an image (A004-T-014, CR-012, CR-014).
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/ads/ad_placements.dart';
import 'package:pagebloom/features/export/export_service.dart';
import 'package:pagebloom/features/export/share_preview.dart';
import 'package:pagebloom/features/page/page_render.dart';
import 'package:pagebloom/features/page/page_view_screen.dart';

import '../app/ads/ad_fakes.dart';
import '../app/page/page_fakes.dart';
import '../app/shell/shell_test.dart' show loadBrandFont;
import '../app/stickers/sticker_shop_test.dart' show phone;

/// Pixels that differ between two same-size PNGs in their bottom-right corner.
int cornerDiff(Uint8List a, Uint8List b) {
  final x = img.decodePng(a)!, y = img.decodePng(b)!;
  var n = 0;
  for (var j = (x.height * .9).floor(); j < x.height; j++) {
    for (var i = (x.width * .6).floor(); i < x.width; i++) {
      if (x.getPixel(i, j) != y.getPixel(i, j)) n++;
    }
  }
  return n;
}

void main() {
  setUpAll(loadBrandFont);

  group('A004-FN-07 Export or share a page as an image', () {
    testWidgets('A004-AC-FN07-01', (tester) async {
      // Given: A saved page
      // When:  Tap Export or Share page
      // Then:  A PNG 1080 px wide is created and the share sheet opens
      phone(tester);
      final h = PageHarness();
      addTearDown(h.db.close);
      final id = await h.addRich();
      await h.pumpPage(tester, id);
      await tester.tap(find.byKey(PageViewScreen.shareKey));
      await tester.pumpAndSettle();
      // CR-014: preview first, nothing leaves before Confirm.
      expect(find.byType(SharePreview), findsOneWidget);
      expect(h.share.calls, isEmpty);
      await h.confirm(tester);
      final png = h.share.calls.single.single;
      expect(png.sublist(1, 4), 'PNG'.codeUnits);
      expect(img.decodePng(png)!.width, 1080);
      await h.finish(tester);
    });

    testWidgets('A004-AC-FN07-02', (tester) async {
      // Given: The page has a voice note
      // When:  Export as image
      // Then:  The image shows "voice 0:32" in place of the audio; no audio
      //        file is attached
      phone(tester);
      final h = PageHarness();
      addTearDown(h.db.close);
      final id = await h.addRich(voiceMs: 32000);
      await h.pumpPage(tester, id);
      await tester.tap(find.byKey(PageViewScreen.shareKey));
      await tester.pumpAndSettle();
      // The exported render is the preview's page: it carries the label.
      expect(
        find.descendant(
          of: find.byType(SharePreview),
          matching: find.text('voice 0:32'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(SharePreview),
          matching: find.byKey(PageRender.voiceKey),
        ),
        findsOneWidget,
      );
      await h.confirm(tester);
      // Only PNGs go to the share sheet: no audio file.
      for (final f in h.share.calls.single) {
        expect(f.sublist(1, 4), 'PNG'.codeUnits);
      }
      await h.finish(tester);
    });

    testWidgets('A004-AC-FN07-03', (tester) async {
      // Given: The user has not bought Remove ads
      // When:  Export finishes and the user returns
      // Then:  An interstitial may show per RULE-05; never before the export
      //        has finished
      phone(tester);
      final h = PageHarness();
      addTearDown(h.db.close);
      final w = AdWorld(h.settings);
      final placements = AdPlacements(w.ads, w.pacing);
      final id = await h.addRich(voiceMs: 0);
      await h.pumpPage(tester, id);
      await tester.tap(find.byKey(PageViewScreen.shareKey));
      await tester.pumpAndSettle();
      // Preview open, export not done: the app has not been told to share.
      expect(h.shared, isEmpty);
      await h.confirm(tester);
      // onShared fires only after the PNG went to the share sheet.
      expect(h.share.calls, hasLength(1));
      expect(h.shared, [4]);
      expect(w.loader.interstitials, 0);
      expect(await placements.afterShare(h.shared.single), isTrue);
      expect(w.loader.interstitials, 1);
      await h.finish(tester);
    });

    testWidgets('A004-AC-FN07-04', (tester) async {
      // Given: A saved page and the small app mark switch is off (default)
      // When:  Export as image
      // Then:  The PNG has no visible mark. With the switch on, the PNG shows
      //        only the app glyph and "Pagebloom" in the bottom-right corner at
      //        3% of the short side; no ©, no company name; the choice is
      //        remembered
      phone(tester);
      final h = PageHarness();
      addTearDown(h.db.close);
      final id = await h.addRich();
      await h.pumpPage(tester, id);
      await tester.tap(find.byKey(PageViewScreen.shareKey));
      await tester.pumpAndSettle();
      expect(
        tester.widget<SwitchListTile>(find.byKey(SharePreview.markKey)).value,
        isFalse,
      );
      await h.confirm(tester);
      final plain = h.share.calls.last.single;

      await tester.tap(find.byKey(PageViewScreen.shareKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(SharePreview.markKey));
      await tester.pumpAndSettle();
      await h.confirm(tester);
      final marked = h.share.calls.last.single;
      expect(cornerDiff(plain, marked), greaterThan(50));
      // Only the corner changes: the rest of the page is identical.
      final a = img.decodePng(plain)!, b = img.decodePng(marked)!;
      var outside = 0;
      for (var j = 0; j < a.height * .85; j += 3) {
        for (var i = 0; i < a.width; i += 3) {
          if (a.getPixel(i, j) != b.getPixel(i, j)) outside++;
        }
      }
      expect(outside, 0);
      expect(await ExportSettings(h.settings).appMark(), isTrue);
      await tester.tap(find.byKey(PageViewScreen.shareKey));
      await tester.pumpAndSettle();
      expect(
        tester.widget<SwitchListTile>(find.byKey(SharePreview.markKey)).value,
        isTrue,
      );
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      await h.finish(tester);
    });

    testWidgets('A004-AC-FN07-05', (tester) async {
      // Given: Image details is on (default) and the page has a photo with GPS
      // When:  Export as image
      // Then:  The PNG metadata holds only Software "Pagebloom <version>" and
      //        CreatorTool "Pagebloom by G-SS CO.,LTD"; no GPS, no title,
      //        caption or diary text. With Image details off, none of these
      //        fields are written
      phone(tester);
      final h = PageHarness();
      addTearDown(h.db.close);
      final id = await h.addRich();
      await h.pumpPage(tester, id);
      await h.shareNow(tester);
      final on = pngText(h.share.calls.last.single);
      expect(on, {
        'Software': 'Pagebloom 1.0.0',
        'CreatorTool': 'Pagebloom by G-SS CO.,LTD',
      });
      // The page is redrawn, so camera EXIF (GPS) of a photo never carries over.
      final chunks = String.fromCharCodes(h.share.calls.last.single);
      expect(chunks.contains('eXIf'), isFalse);
      expect(chunks.contains('Picnic'), isFalse);

      await ExportSettings(h.settings).setMetadata(false);
      await h.shareNow(tester);
      expect(pngText(h.share.calls.last.single), isEmpty);
      await h.finish(tester);
    });
  });
}
