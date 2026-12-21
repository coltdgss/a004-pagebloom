// © 2026 G-SS CO.,LTD
// A004-CR-043: a photo taken out of the collage moves, turns and scales like
// a sticker; Remove on its frame puts it back in the collage.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pagebloom/data/page_blocks.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';
import 'package:pagebloom/features/editor/sticker_layer.dart';
import 'package:pagebloom/features/photos/free_photo.dart';
import 'package:pagebloom/features/photos/photo_grid.dart';

import '../editor/chrome_helpers.dart';
import '../shell/shell_test.dart' show loadBrandFont;
import 'photo_editor_test.dart' show decodeImages, phone, show;
import 'photo_fakes.dart';

void main() {
  setUpAll(loadBrandFont);

  test('free photo ids', () {
    expect(isFreePhoto('photo:m1'), isTrue);
    expect(freePhotoMedia('photo:m1'), 'm1');
    expect(freePhotoMedia('goofy.toast'), isNull);
    expect(freePhotoIds(['photo:a', 'paper.sunny', 'photo:b']), {'a', 'b'});
  });

  testWidgets('Move freely: the photo leaves the collage, scales and turns '
      'with the corner handle, is saved, and Remove puts it back', (
    tester,
  ) async {
    phone(tester);
    final h = PhotoHarness();
    addTearDown(h.db.close);
    h.source.next = [smallPhoto(1), smallPhoto(2)];
    await h.pumpEditor(tester, h.editor(photos: h.pagePhotos));
    await tester.tap(find.byKey(EditorScreen.moodKey(4)));
    await tester.enterText(find.byKey(EditorScreen.textKey), 'Beach day');
    await tester.tap(find.text('Photo'));
    await tester.pumpAndSettle();
    expect(find.byKey(PhotoGrid.slotKey(1)), findsOneWidget);

    await show(tester, find.byKey(PhotoGrid.slotKey(0)));
    await tester.tap(find.byKey(PhotoGrid.slotKey(0)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(EditorScreen.photoFreeKey));
    await tester.pumpAndSettle();

    // One photo left in the collage; the other sits on the page.
    expect(find.byKey(PhotoGrid.slotKey(1)), findsNothing);
    expect(find.byKey(PhotoGrid.slotKey(0)), findsOneWidget);
    // The photo and its soft shadow copy.
    expect(find.byType(FreePhotoView), findsNWidgets(2));
    final layer = tester.widget<StickerLayer>(find.byType(StickerLayer));
    final placed = layer.stickers.single;
    expect(isFreePhoto(placed.stickerId), isTrue);

    final photo = find.byKey(StickerLayer.stickerKey(placed.id));
    // Let the "Drag to move" hint go.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(photo);
    await tester.pumpAndSettle();
    expect(find.byKey(StickerLayer.handleKey), findsOneWidget);
    await decodeImages(tester);
    await expectLater(
      find.byType(EditorScreen),
      matchesGoldenFile('../../../docs/screens/CR-043/scr06_free_photo.png'),
    );

    // The corner handle scales it down and turns it.
    final handle = tester.getCenter(find.byKey(StickerLayer.handleKey));
    final centre = tester.getCenter(photo);
    final from = handle - centre;
    final to = Offset(
      from.distance * .7 * math.cos(from.direction + math.pi / 8),
      from.distance * .7 * math.sin(from.direction + math.pi / 8),
    );
    final g = await tester.startGesture(handle);
    await g.moveTo(centre + from * .9);
    await g.moveTo(centre + to);
    await g.up();
    await tester.pumpAndSettle();
    final moved = tester
        .widget<StickerLayer>(find.byType(StickerLayer))
        .stickers
        .single;
    expect(moved.scale, lessThan(placed.scale));
    expect(moved.rotation, isNot(closeTo(placed.rotation, 0.01)));

    await tapSave(tester);
    await tester.pumpAndSettle();
    final e = (await h.db.select(h.db.entries).get()).single;
    final saved = StickerPlacement.decode(e.stickerJson).single;
    expect(saved.stickerId, startsWith(freePhotoPrefix));
    expect(await h.reader.media(e.id), hasLength(2));
  });

  testWidgets('Remove on a free photo puts it back in the collage', (
    tester,
  ) async {
    phone(tester);
    final h = PhotoHarness();
    addTearDown(h.db.close);
    h.source.next = [smallPhoto(1), smallPhoto(2)];
    await h.pumpEditor(tester, h.editor(photos: h.pagePhotos));
    await tester.tap(find.byKey(EditorScreen.moodKey(4)));
    await tester.enterText(find.byKey(EditorScreen.textKey), 'Beach day');
    await tester.tap(find.text('Photo'));
    await tester.pumpAndSettle();
    await show(tester, find.byKey(PhotoGrid.slotKey(1)));
    await tester.tap(find.byKey(PhotoGrid.slotKey(1)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(EditorScreen.photoFreeKey));
    await tester.pumpAndSettle();
    final id = tester
        .widget<StickerLayer>(find.byType(StickerLayer))
        .stickers
        .single
        .id;
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(StickerLayer.stickerKey(id)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(StickerLayer.deleteKey));
    await tester.pumpAndSettle();
    expect(find.byType(FreePhotoView), findsNothing);
    expect(find.text('Photo back in the collage'), findsOneWidget);
    expect(find.byKey(PhotoGrid.slotKey(1)), findsOneWidget);
    expect(h.media.files, hasLength(2));
  });
}
