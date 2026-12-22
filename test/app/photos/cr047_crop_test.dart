// © 2026 G-SS CO.,LTD
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';
import 'package:pagebloom/features/photos/photo_crop.dart';
import 'package:pagebloom/features/photos/photo_grid.dart';
import 'package:pagebloom/features/profile/profile_screen.dart';

import '../profile/profile_fakes.dart';
import 'photo_fakes.dart';

/// 200 x 100: left half red, right half blue.
Uint8List twoHalves() {
  final i = img.Image(width: 200, height: 100);
  img.fillRect(
    i,
    x1: 0,
    y1: 0,
    x2: 99,
    y2: 99,
    color: img.ColorRgb8(220, 40, 60),
  );
  img.fillRect(
    i,
    x1: 100,
    y1: 0,
    x2: 199,
    y2: 99,
    color: img.ColorRgb8(40, 80, 220),
  );
  return img.encodePng(i);
}

img.Image decode(Uint8List b) => img.decodeImage(b)!;

void phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Opens [PhotoCropScreen] for [bytes] and returns what Done gives back.
Future<CropArea?> Function() pumpCrop(
  WidgetTester tester,
  Uint8List bytes,
  int w,
  int h,
  CropKind kind,
) {
  CropArea? result;
  var done = false;
  Future<void> ready() async {
    await tester.pumpWidget(
      PagebloomApp(
        home: Builder(
          builder: (ctx) => Scaffold(
            body: TextButton(
              key: const ValueKey('open'),
              onPressed: () async {
                result = await Navigator.of(ctx).push<CropArea>(
                  MaterialPageRoute(
                    builder: (_) => PhotoCropScreen(
                      bytes: bytes,
                      width: w,
                      height: h,
                      kind: kind,
                    ),
                  ),
                );
                done = true;
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('open')));
    await tester.pumpAndSettle();
  }

  return () async {
    if (!done && find.byType(PhotoCropScreen).evaluate().isEmpty) await ready();
    return done ? result : null;
  };
}

void main() {
  test('A004-CR-047 cropPhoto cuts the chosen part, turned upright, as JPEG '
      'without metadata', () {
    final left = decode(
      cropPhoto(twoHalves(), const CropArea(Rect.fromLTWH(0, 0, .5, 1)))!,
    );
    expect((left.width, left.height), (100, 100));
    final px = left.getPixel(50, 50);
    expect(px.r, greaterThan(180));
    expect(px.b, lessThan(110));
    // A quarter turn: 100 x 200, the red half is now on top.
    final top = decode(
      cropPhoto(
        twoHalves(),
        const CropArea(Rect.fromLTWH(0, 0, 1, .5), quarterTurns: 1),
      )!,
    );
    expect((top.width, top.height), (100, 100));
    expect(top.getPixel(50, 50).r, greaterThan(180));
    expect(cropPhoto(Uint8List.fromList([1, 2, 3]), CropArea.whole), isNull);
    final ready = preparePhoto(twoHalves(), maxSide: 120)!;
    expect((ready.width, ready.height), (120, 60));
    expect(decode(ready.bytes).exif.isEmpty, isTrue);
  });

  testWidgets('ITEM-SCR14-05: avatar frame is square; dragging the photo '
      'chooses which part stays', (tester) async {
    phone(tester);
    final run = pumpCrop(tester, twoHalves(), 200, 100, CropKind.avatar);
    await run();
    expect(
      find.byKey(PhotoCropScreen.aspectKey(CropAspect.original)),
      findsNothing,
    );
    final state = tester.state<PhotoCropScreenState>(
      find.byType(PhotoCropScreen),
    );
    // Square frame over a 2:1 photo: the middle half.
    expect(state.area.rect.left, closeTo(.25, .01));
    expect(state.area.rect.width, closeTo(.5, .01));
    // Drag the photo right: the frame moves to the red left half.
    await tester.dragFrom(
      tester.getCenter(find.byKey(PhotoCropScreen.frameKey)),
      const Offset(400, 0),
    );
    await tester.pumpAndSettle();
    expect(state.area.rect.left, closeTo(0, .01));
    await tester.runAsync(() async {
      final e = find.byType(Image).evaluate().single;
      await precacheImage((e.widget as Image).image, e);
    });
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(PhotoCropScreen),
      matchesGoldenFile('../../../docs/screens/CR-047/scr14_crop_avatar.png'),
    );
    await tester.tap(find.byKey(PhotoCropScreen.doneKey));
    await tester.pumpAndSettle();
    final area = await run();
    expect(area!.rect.left, closeTo(0, .01));
    expect(area.rect.width, closeTo(.5, .01));
  });

  testWidgets('ITEM-SCR06-41: page photo frame shapes, rotate and reset', (
    tester,
  ) async {
    phone(tester);
    final run = pumpCrop(tester, twoHalves(), 200, 100, CropKind.page);
    await run();
    final state = tester.state<PhotoCropScreenState>(
      find.byType(PhotoCropScreen),
    );
    expect(state.area.rect, const Rect.fromLTWH(0, 0, 1, 1)); // Original
    await tester.ensureVisible(
      find.byKey(PhotoCropScreen.aspectKey(CropAspect.portrait)),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(PhotoCropScreen.aspectKey(CropAspect.portrait)),
    );
    await tester.pumpAndSettle();
    expect(state.area.rect.width, closeTo(.375, .01)); // 3:4 of a 2:1 photo
    await tester.tap(find.byKey(PhotoCropScreen.rotateKey));
    await tester.pumpAndSettle();
    expect(state.area.quarterTurns, 1);
    await tester.tap(find.byKey(PhotoCropScreen.resetKey));
    await tester.pumpAndSettle();
    expect(state.area.quarterTurns, 0);
    await tester.runAsync(() async {
      final e = find.byType(Image).evaluate().single;
      await precacheImage((e.widget as Image).image, e);
    });
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(PhotoCropScreen),
      matchesGoldenFile('../../../docs/screens/CR-047/scr06_crop_page.png'),
    );
  });

  testWidgets('ITEM-SCR14-05: Profile crops the picked photo before it becomes '
      'the avatar; cancelling the crop changes nothing', (tester) async {
    phone(tester);
    final h = ProfileHarness();
    addTearDown(h.db.close);
    await h.service.skipWelcome();
    final p = (await h.repo.read())!;
    final kinds = <CropKind>[];
    Uint8List? cut;
    await tester.pumpWidget(
      PagebloomApp(
        home: ProfileScreen(
          service: h.service,
          photos: h.photos,
          initial: p,
          cropper: (_, bytes, kind) async {
            kinds.add(kind);
            return cut;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    h.photos.next = twoHalves();
    await tester.tap(find.byKey(ProfileScreen.photoKey));
    await tester.pumpAndSettle();
    expect(kinds, [CropKind.avatar]);
    expect(h.media.files, isEmpty); // cancelled: nothing stored
    cut = cropPhoto(twoHalves(), const CropArea(Rect.fromLTWH(0, 0, .5, 1)));
    await tester.tap(find.byKey(ProfileScreen.photoKey));
    await tester.pumpAndSettle();
    expect(h.media.files, hasLength(1));
    final avatar = decode(h.media.files.values.single);
    expect((avatar.width, avatar.height), (512, 512));
    expect(avatar.getPixel(256, 256).r, greaterThan(180)); // only the red part
  });

  testWidgets('ITEM-SCR06-41: one new page photo opens the crop at once; the '
      'cut replaces it in place, and the sheet offers Crop photo again', (
    tester,
  ) async {
    phone(tester);
    final h = PhotoHarness();
    addTearDown(h.db.close);
    final calls = <CropKind>[];
    h.source.next = [twoHalves()];
    await h.pumpEditor(
      tester,
      h.editor(
        photos: h.pagePhotos,
        cropper: (_, bytes, kind) async {
          calls.add(kind);
          return cropPhoto(bytes, const CropArea(Rect.fromLTWH(0, 0, .5, 1)));
        },
      ),
    );
    await tester.tap(find.text('Photo'));
    await tester.pumpAndSettle();
    expect(calls, [CropKind.page]);
    expect(h.media.files, hasLength(1)); // the uncut file was dropped
    final first = decode(h.media.files.values.single);
    expect(first.width, first.height); // 2:1 cut in half = square
    await tester.ensureVisible(find.byKey(PhotoGrid.slotKey(0)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(PhotoGrid.slotKey(0)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(EditorScreen.photoCropKey));
    await tester.pumpAndSettle();
    expect(calls, hasLength(2));
    expect(h.media.files, hasLength(1));
    final second = decode(h.media.files.values.single);
    expect(second.width * 2, closeTo(second.height, 2));
  });
}
