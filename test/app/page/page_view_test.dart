// © 2026 G-SS CO.,LTD
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/data/page_blocks.dart';
import 'package:pagebloom/features/export/export_service.dart';
import 'package:pagebloom/features/export/share_preview.dart';
import 'package:pagebloom/features/page/page_view_screen.dart';
import 'package:pagebloom/features/tree/branch_dialogs.dart';

import '../shell/shell_test.dart' show loadBrandFont;
import '../stickers/sticker_shop_test.dart' show phone;
import 'page_fakes.dart';

void main() {
  setUpAll(loadBrandFont);

  testWidgets('page view: mood, date, text, voice; screenshot', (tester) async {
    phone(tester);
    final h = PageHarness();
    addTearDown(h.db.close);
    final id = await h.addRich();
    await h.pumpPage(tester, id);
    expect(find.text('Picnic by the lake with Lan.'), findsOneWidget);
    expect(find.text('voice 0:32'), findsOneWidget);
    expect(find.text('Good'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../../docs/screens/T-014/scr09_page.png'),
    );
    await h.finish(tester);
  });

  testWidgets('Move to branch: pick a branch or make one (FN-27)', (
    tester,
  ) async {
    phone(tester);
    final h = PageHarness();
    addTearDown(h.db.close);
    final id = await h.addRich();
    final work = await h.branches.create('Work');
    await h.pumpPage(tester, id);
    await tester.tap(find.byKey(PageViewScreen.moveKey));
    await tester.pumpAndSettle();
    expect(find.text('Move to branch'), findsWidgets);
    await tester.tap(find.byKey(BranchKeys.pick(work)));
    await tester.pumpAndSettle();
    expect((await h.reader.byId(id))!.branchId, work);
    // New branch from the sheet: the page goes straight into it.
    await tester.tap(find.byKey(PageViewScreen.moveKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(BranchKeys.newInSheet));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(BranchKeys.nameField), 'Trips');
    await tester.tap(find.byKey(BranchKeys.save));
    await tester.pumpAndSettle();
    final trips = (await h.branches.all()).firstWhere((b) => b.name == 'Trips');
    expect((await h.reader.byId(id))!.branchId, trips.id);
    await h.finish(tester);
  });

  testWidgets('work page with sections and a checklist', (tester) async {
    phone(tester);
    final h = PageHarness();
    addTearDown(h.db.close);
    final blocks = PageBlocks.encode(const [
      PageBlock(id: 'lead', kind: BlockKind.text, text: 'Sprint review'),
      PageBlock(id: 'h', kind: BlockKind.heading, text: 'Tasks'),
      PageBlock(
        id: 'c',
        kind: BlockKind.checklist,
        items: [CheckItem('Ship T-014', done: true), CheckItem('Write notes')],
      ),
    ]);
    final id = await h.addRich(
      mode: 'work',
      frameId: null,
      colour: null,
      voiceMs: 0,
      body: 'Sprint review',
      blocksJson: blocks,
    );
    await h.pumpPage(tester, id);
    expect(find.text('Tasks'), findsOneWidget);
    expect(find.text('Ship T-014'), findsOneWidget);
    expect(find.text('Productive'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../../docs/screens/T-014/scr09_work.png'),
    );
    await h.finish(tester);
  });

  testWidgets('share preview: shapes, square 1080x1080, story 9:16', (
    tester,
  ) async {
    phone(tester);
    final h = PageHarness();
    addTearDown(h.db.close);
    final id = await h.addRich();
    await h.pumpPage(tester, id);
    await tester.tap(find.byKey(PageViewScreen.shareKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(SharePreview.shapeKey(CropShape.square)));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../../docs/screens/T-014/scr09_share_square.png'),
    );
    await h.confirm(tester);
    final sq = img.decodePng(h.share.calls.last.single)!;
    expect((sq.width, sq.height), (1080, 1080));

    await h.shareNow(tester, shape: CropShape.story);
    final story = img.decodePng(h.share.calls.last.single)!;
    expect(story.width, 1080);
    expect((story.height / story.width - 16 / 9).abs(), lessThan(0.02));
    await h.finish(tester);
  });

  testWidgets('free shape: the corner handle resizes the frame', (
    tester,
  ) async {
    phone(tester);
    final h = PageHarness();
    addTearDown(h.db.close);
    final id = await h.addRich();
    await h.pumpPage(tester, id);
    await tester.tap(find.byKey(PageViewScreen.shareKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(SharePreview.shapeKey(CropShape.free)));
    await tester.pumpAndSettle();
    final before = tester.getSize(find.byKey(SharePreview.frameKey));
    await tester.drag(
      find.byKey(SharePreview.handleKey),
      const Offset(-60, -80),
    );
    await tester.pumpAndSettle();
    final after = tester.getSize(find.byKey(SharePreview.frameKey));
    expect(after.width, lessThan(before.width));
    expect(after.height, lessThan(before.height));
    expect(tester.getSize(find.byKey(SharePreview.handleKey)).width, 48);
    await h.confirm(tester);
    final png = img.decodePng(h.share.calls.single.single)!;
    expect(png.width, 1080);
    await h.finish(tester);
  });

  testWidgets('dismissed share sheet: no interstitial hook; double tap = one', (
    tester,
  ) async {
    phone(tester);
    final h = PageHarness()..share.pick = false;
    addTearDown(h.db.close);
    final id = await h.addRich();
    await h.pumpPage(tester, id);
    await tester.tap(find.byKey(PageViewScreen.shareKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(SharePreview.confirmKey));
    await tester.tap(find.byKey(SharePreview.confirmKey), warnIfMissed: false);
    await h.confirm(tester);
    expect(h.share.calls, hasLength(1));
    expect(h.shared, isEmpty);
    await h.finish(tester);
  });

  testWidgets('a page taller than 4000 px is split', (tester) async {
    phone(tester);
    final h = PageHarness();
    addTearDown(h.db.close);
    final long = List.filled(
      160,
      'A long day, written line by line.',
    ).join('\n');
    final id = await h.addRich(
      frameId: null,
      colour: null,
      voiceMs: 0,
      body: long,
    );
    await h.pumpPage(tester, id);
    await h.shareNow(tester);
    final pngs = h.share.calls.single;
    expect(pngs.length, greaterThan(1));
    for (final p in pngs) {
      final d = img.decodePng(p)!;
      expect(d.width, 1080);
      expect(d.height, lessThanOrEqualTo(ExportService.maxHeight));
    }
    await h.finish(tester);
  });

  testWidgets('move to Trash after MSG-W-03; Cancel keeps it', (tester) async {
    phone(tester);
    final h = PageHarness();
    addTearDown(h.db.close);
    final id = await h.addRich();
    await h.pumpPage(tester, id);
    await tester.tap(find.byKey(PageViewScreen.trashKey));
    await tester.pumpAndSettle();
    expect(
      find.text('Move this page to Trash? You can restore it for 30 days.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect((await h.reader.byId(id))!.deletedAt, isNull);
    await tester.tap(find.byKey(PageViewScreen.trashKey));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Move to Trash'));
    await tester.pumpAndSettle();
    expect((await h.reader.byId(id))!.deletedAt, isNotNull);
    expect(find.byType(PageViewScreen), findsNothing);
    await h.finish(tester);
  });

  testWidgets('deleted elsewhere: MSG-E-14 and back; Edit opens the editor', (
    tester,
  ) async {
    phone(tester);
    final h = PageHarness();
    addTearDown(h.db.close);
    final id = await h.addRich();
    await h.pumpPage(tester, id);
    await tester.tap(find.byKey(PageViewScreen.editKey));
    await tester.pump();
    expect(h.edited, [id]);
    await h.writer.moveToTrash(id);
    await tester.pumpAndSettle();
    expect(find.text('This page was deleted.'), findsOneWidget);
    expect(find.byType(PageViewScreen), findsNothing);
    await h.finish(tester);
  });
}
