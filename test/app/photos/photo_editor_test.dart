// © 2026 G-SS CO.,LTD
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/data/repos/entry_repository.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';
import 'package:pagebloom/features/photos/photo_grid.dart';
import 'package:pagebloom/features/photos/photo_service.dart';
import 'package:pagebloom/theme/glyphs.dart';
import 'package:pagebloom/features/insights/streak.dart';

import '../page/page_fakes.dart';
import '../today/today_fakes.dart';
import 'photo_fakes.dart';

void phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Brings [f] into view clear of the tool bar (a drag also folds the tools).
Future<void> show(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.drag(
    find.byKey(EditorScreen.pageScrollKey),
    const Offset(0, -120),
  );
  await tester.pumpAndSettle();
}

/// Decodes the pictures on screen (needs real time), so goldens show them.
Future<void> decodeImages(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      await precacheImage((e.widget as Image).image, e);
    }
  });
  await tester.pumpAndSettle();
}

void main() {
  test('compressPhoto keeps a small photo small and turns big ones into '
      'JPEGs of at most 300 KB', () {
    final out = compressPhoto(bigPhoto(1, w: 1400, h: 1000))!;
    expect(out.length, lessThanOrEqualTo(PhotoService.maxBytes));
    expect(out.sublist(0, 3), [0xFF, 0xD8, 0xFF]);
    expect(compressPhoto(smallPhoto(1))!.length, lessThan(20000));
    expect(compressPhoto(utf8.encode('not a picture')), isNull);
  });

  test('PhotoGrid rows follow the count', () {
    expect(PhotoGrid.rowsFor(5).map((r) => r.$1.length), [2, 3]);
    expect(PhotoGrid.rowsFor(6).map((r) => r.$1.length), [3, 3]);
  });

  group('editor photos', () {
    Future<PhotoHarness> open(WidgetTester tester, {int count = 3}) async {
      phone(tester);
      final h = PhotoHarness();
      addTearDown(h.db.close);
      h.source.next = [for (var i = 0; i < count; i++) smallPhoto(i + 1)];
      await h.pumpEditor(tester, h.editor(photos: h.pagePhotos));
      await tester.tap(find.byKey(EditorScreen.moodKey(4)));
      await tester.enterText(find.byKey(EditorScreen.textKey), 'Beach day');
      await tester.tap(find.text('Photo'));
      await tester.pumpAndSettle();
      return h;
    }

    testWidgets('three photos make one big and two small slots', (
      tester,
    ) async {
      await open(tester);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(EditorScreen.photosKey));
      await tester.pumpAndSettle();
      await decodeImages(tester);
      await expectLater(
        find.byType(EditorScreen),
        matchesGoldenFile('../../../docs/screens/T-011/scr06_photos.png'),
      );
    });

    testWidgets('remove a new photo: its file is deleted at once', (
      tester,
    ) async {
      final h = await open(tester);
      expect(h.media.files, hasLength(3));
      await show(tester, find.byKey(PhotoGrid.slotKey(1)));
      await tester.tap(find.byKey(PhotoGrid.slotKey(1)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(EditorScreen.photoRemoveKey));
      await tester.pumpAndSettle();
      expect(find.byKey(PhotoGrid.slotKey(2)), findsNothing);
      expect(h.media.files, hasLength(2));
      expect(find.text('4 more photos fit'), findsOneWidget);
    });

    testWidgets('replace a photo keeps its place and drops the old file', (
      tester,
    ) async {
      final h = await open(tester);
      final before = h.media.files.keys.toList();
      h.source.next = [smallPhoto(9)];
      await show(tester, find.byKey(PhotoGrid.slotKey(0)));
      await tester.longPress(find.byKey(PhotoGrid.slotKey(0)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(EditorScreen.photoReplaceKey));
      await tester.pumpAndSettle();
      expect(h.source.limits.last, 1);
      expect(h.media.files.keys, isNot(contains(before.first)));
      expect(h.media.files, hasLength(3));
      await tester.tap(find.byKey(EditorScreen.saveKey));
      await tester.pumpAndSettle();
      final e = (await h.db.select(h.db.entries).get()).single;
      final media = await h.reader.media(e.id);
      final blocks = (jsonDecode(e.blocksJson!) as Map)['b'] as List;
      final ids = [
        for (final b in blocks)
          if ((b as Map)['k'] == 'photo') b['m'] as String,
      ];
      expect(ids.first, 'photo-3'); // the new one, in the first slot
      expect(ids.toSet(), {for (final m in media) m.id});
    });

    testWidgets('a draft keeps new photos; Discard deletes their files', (
      tester,
    ) async {
      final h = await open(tester, count: 2);
      await tester.pump(const Duration(seconds: 3)); // autosave
      final draft = await h.drafts.read();
      expect(draft!.photos.map((p) => p.id), ['photo-0', 'photo-1']);
      // Reopen: the draft brings the photos back.
      await h.pumpEditor(tester, h.editor(photos: h.pagePhotos));
      await tester.pumpAndSettle();
      expect(find.byKey(PhotoGrid.slotKey(1)), findsOneWidget);
      await tester.tap(find.byKey(EditorScreen.closeKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(h.media.files, isEmpty);
      expect(await h.drafts.read(), isNull);
    });

    testWidgets('removing a saved photo deletes its row and file on Save', (
      tester,
    ) async {
      phone(tester);
      final h = PhotoHarness();
      addTearDown(h.db.close);
      final a = await h.media.put(compressPhoto(smallPhoto(1))!);
      final b = await h.media.put(compressPhoto(smallPhoto(2))!);
      final id = await h.writer.create(
        EntryDraft(
          mode: 'personal',
          mood: 3,
          localDate: localDateKey(testNow),
          body: 'Two photos',
          blocksJson: jsonEncode({
            'v': 1,
            'b': [
              {'id': 't', 'k': 'text', 't': 'Two photos'},
              {'id': 'p1', 'k': 'photo', 'm': 'm1'},
              {'id': 'p2', 'k': 'photo', 'm': 'm2'},
            ],
          }),
          createdAt: testNow,
          addMedia: [
            NewMedia(id: 'm1', kind: 'photo', fileName: a, bytes: 10),
            NewMedia(id: 'm2', kind: 'photo', fileName: b, bytes: 10),
          ],
        ),
      );
      await h.pumpEditor(tester, h.editor(entryId: id, photos: h.pagePhotos));
      expect(find.byKey(PhotoGrid.slotKey(1)), findsOneWidget);
      await show(tester, find.byKey(PhotoGrid.slotKey(0)));
      await tester.tap(find.byKey(PhotoGrid.slotKey(0)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(EditorScreen.photoRemoveKey));
      await tester.pumpAndSettle();
      expect(h.media.files, hasLength(2)); // kept until Save
      await tester.tap(find.byKey(EditorScreen.saveKey));
      await tester.pumpAndSettle();
      expect((await h.reader.media(id)).single.id, 'm2');
      expect(h.media.files.keys, [b]);
    });
  });

  testWidgets('Page view lays out photos next to each other as one collage', (
    tester,
  ) async {
    phone(tester);
    final h = PageHarness();
    addTearDown(h.db.close);
    final names = [
      for (var i = 1; i <= 5; i++)
        await h.media.put(compressPhoto(smallPhoto(i))!),
    ];
    final id = await h.writer.create(
      EntryDraft(
        mode: 'personal',
        mood: 4,
        localDate: localDateKey(testNow),
        body: 'Trip',
        blocksJson: jsonEncode({
          'v': 1,
          'b': [
            {'id': 't', 'k': 'text', 't': 'Trip'},
            for (var i = 0; i < 5; i++) {'id': 'p$i', 'k': 'photo', 'm': 'm$i'},
          ],
        }),
        createdAt: testNow,
        addMedia: [
          for (var i = 0; i < 5; i++)
            NewMedia(id: 'm$i', kind: 'photo', fileName: names[i], bytes: 10),
        ],
      ),
    );
    await h.pumpPage(tester, id);
    expect(find.byType(PhotoGrid), findsOneWidget);
    expect(find.byKey(PhotoGrid.slotKey(4)), findsOneWidget);
    expect(find.bySemanticsLabel('Photo 5 of 5'), findsOneWidget);
    await decodeImages(tester);
    await expectLater(
      find.byType(Scaffold).last,
      matchesGoldenFile('../../../docs/screens/T-011/scr09_photos.png'),
    );
    await tester.pumpWidget(const SizedBox()); // stop the page's watch
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('with more than five tools the rest sit behind More', (
    tester,
  ) async {
    phone(tester);
    final h = PhotoHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(
      tester,
      h.editor(
        photos: h.pagePhotos,
        tools: [
          EditorTool((l) => 'Extra A', GssGlyph.add, () {}),
          EditorTool((l) => 'Extra B', GssGlyph.add, () {}),
        ],
      ),
    );
    // Photo, Pen, Frames, Add block, A, B = 6: four slots and More.
    expect(find.text('Photo'), findsOneWidget);
    expect(find.text('Extra B'), findsNothing);
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('Extra A'), findsOneWidget);
    expect(find.text('Extra B'), findsOneWidget);
  });

  testWidgets('Page view labels a scanned page with Scan and the date', (
    tester,
  ) async {
    phone(tester);
    final h = PageHarness();
    addTearDown(h.db.close);
    final name = await h.media.put(compressPhoto(smallPhoto(2))!);
    final id = await h.writer.create(
      EntryDraft(
        mode: 'personal',
        mood: 4,
        localDate: localDateKey(testNow),
        body: 'Notes',
        blocksJson: jsonEncode({
          'v': 1,
          'b': [
            {'id': 't', 'k': 'text', 't': 'Notes'},
            {'id': 'p', 'k': 'photo', 'm': 's1'},
          ],
        }),
        createdAt: testNow,
        addMedia: [NewMedia(id: 's1', kind: 'scan', fileName: name, bytes: 10)],
      ),
    );
    await h.pumpPage(tester, id);
    expect(find.text('Scan · Dec 12'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            w.properties.label == 'Photo 1 of 1, Scan · Dec 12',
      ),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
