// © 2026 G-SS CO.,LTD
// A004-CR-038: scrapbook page. Sticker tray under the page (drag up to
// place, tap to add, drag a placed sticker back to put it away), polaroid
// photos with washi tape in the paper styles, spiral holes on Bullet paper.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';
import 'package:pagebloom/features/photos/photo_grid.dart';
import 'package:pagebloom/features/stickers/sticker_tray.dart';
import 'package:pagebloom/features/styles/desk_paper.dart';
import 'package:pagebloom/features/styles/diary_style.dart';

import '../photos/photo_editor_test.dart' show decodeImages;
import '../photos/photo_fakes.dart';
import '../shell/shell_test.dart' show loadBrandFont;
import '../stickers/sticker_fakes.dart';
import 'chrome_helpers.dart';
import 'editor_fakes.dart';

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Finder get _placed => find.descendant(
  of: find.byKey(EditorScreen.stickerLayerKey),
  matching: find.byType(RawGestureDetector),
);

Future<void> _loadHand() async {
  final bytes = File('assets/fonts/Caveat-SemiBold.ttf').readAsBytesSync();
  await (FontLoader(
    handFont,
  )..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
}

void main() {
  setUpAll(() async {
    await loadBrandFont();
    await _loadHand();
  });

  testWidgets(
    'Stickers opens a tray under the page: a tile dragged up lands where it '
    'was let go, a tap adds one, a placed sticker dragged back onto the tray '
    'is put away',
    (tester) async {
      _phone(tester);
      final eh = EditorHarness();
      addTearDown(eh.db.close);
      final h = ShopHarness();
      await eh.pumpEditor(tester, eh.editor(stickers: h.shop));
      await tester.tap(find.byKey(EditorScreen.moodKey(4)));
      await tester.tap(find.text('Stickers'));
      await tester.pumpAndSettle();
      expect(find.byKey(StickerTray.trayKey), findsOneWidget);
      final toast = find.byKey(StickerTray.tileKey('goofy.toast'));
      expect(toast, findsOneWidget);
      await expectLater(
        find.byType(EditorScreen),
        matchesGoldenFile('../../../docs/screens/CR-038/scr06_tray.png'),
      );

      // Drag the toast up onto the page and let go at (180, 260).
      final g = await tester.startGesture(tester.getCenter(toast));
      await g.moveBy(const Offset(0, -30));
      await tester.pump();
      await g.moveTo(const Offset(180, 260));
      await tester.pump();
      await g.up();
      await tester.pumpAndSettle();
      expect(_placed, findsOneWidget);
      final at = tester.getCenter(_placed.first);
      expect((at - const Offset(180, 260)).distance, lessThan(60));

      // A tap on a tile adds another below the words.
      await tester.tap(toast);
      await tester.pumpAndSettle();
      expect(_placed, findsNWidgets(2));

      // Drag the new sticker back onto the tray: it is put away.
      final tray = tester.getCenter(find.byKey(StickerTray.trayKey));
      final d = await tester.startGesture(tester.getCenter(_placed.last));
      await d.moveBy(const Offset(0, 20));
      await tester.pump();
      await d.moveTo(tray);
      await tester.pump();
      expect(find.text('Let go to put it away'), findsOneWidget);
      await d.up();
      await tester.pumpAndSettle();
      expect(_placed, findsOneWidget);
      expect(find.text('Sticker put away'), findsOneWidget);

      await tester.tap(find.byKey(StickerTray.closeKey));
      await tester.pumpAndSettle();
      expect(find.byKey(StickerTray.trayKey), findsNothing);
      await tapSave(tester);
      await tester.pumpAndSettle();
      final row = (await eh.reader.byLocalDate('2026-12-12')).single;
      final saved = jsonDecode(row.stickerJson!) as List;
      expect(saved, hasLength(1));
      expect(row.stickerJson, contains('goofy.toast'));
      await eh.finish(tester);
    },
  );

  testWidgets('paper styles show photos as taped polaroids with a caption', (
    tester,
  ) async {
    _phone(tester);
    PhotoGrid.polaroids.value = true;
    addTearDown(() => PhotoGrid.polaroids.value = false);
    await tester.pumpWidget(
      PagebloomApp(
        home: Scaffold(
          backgroundColor: const Color(0xFFF6F1E7),
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: PhotoGrid(
              photos: [smallPhoto(1), smallPhoto(3)],
              captions: const ['Summit at dawn', null],
            ),
          ),
        ),
      ),
    );
    await decodeImages(tester);
    expect(find.byKey(PhotoGrid.polaroidKey(0)), findsOneWidget);
    expect(find.byKey(PhotoGrid.polaroidKey(1)), findsOneWidget);
    expect(find.text('Summit at dawn'), findsOneWidget);
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('../../../docs/screens/CR-038/scr06_polaroids.png'),
    );
  });

  testWidgets('Bullet paper has spiral holes down the left edge', (
    tester,
  ) async {
    _phone(tester);
    await tester.pumpWidget(
      PagebloomApp(
        home: Scaffold(
          body: SizedBox(
            width: 360,
            height: 480,
            child: DeskPaper(
              look: DeskLook.of(DiaryStyle.bullet, WritingDesk.paper)!,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(DeskPaper),
      matchesGoldenFile('../../../docs/screens/CR-038/bullet_spiral.png'),
    );
  });
}
