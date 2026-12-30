// © 2026 G-SS CO.,LTD
// A004-CR-056 ITEM-SCR13-24: My room, built from furniture, behind the page.
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';
import 'package:pagebloom/features/room/room_builder_screen.dart';
import 'package:pagebloom/features/room/room_furniture.dart';
import 'package:pagebloom/features/room/room_model.dart';
import 'package:pagebloom/features/room/room_painter.dart';
import 'package:pagebloom/features/settings/settings_screen.dart';
import 'package:pagebloom/features/styles/desk_paper.dart';
import 'package:pagebloom/features/styles/diary_style.dart';
import 'package:pagebloom/theme/appearance.dart';

import '../cr035_styles_test.dart' show loadHandFont;
import '../editor/editor_fakes.dart';
import '../settings/settings_fakes.dart';
import '../shell/shell_test.dart' show loadBrandFont;

void main() {
  setUpAll(() async {
    await loadBrandFont();
    await loadHandFont();
  });

  setUp(() {
    MyRoom.layout.value = RoomLayout.starter(RoomStart.home);
    MyRoom.arranged = false;
  });

  test('A004-CR-056: the room is saved as JSON and read back the same', () {
    final l = RoomLayout.starter(RoomStart.workspace)
        .copyWith(wall: 5, floor: 4);
    final back = RoomLayout.decode(l.encode());
    expect(back, l);
    // Bad data never breaks the page: it falls back to the Home start.
    expect(RoomLayout.decode('not json'), RoomLayout.starter(RoomStart.home));
    expect(RoomLayout.decode('[1,2]'), RoomLayout.starter(RoomStart.home));
    // Unknown pieces are skipped, odd colours fall back, sizes stay 0..2.
    final odd = RoomLayout.decode(
      '{"v":1,"start":"classroom","wall":99,"floor":-1,"items":['
      '{"id":"spaceship","x":0.5,"y":0.5},'
      '{"id":"globe","x":0.5,"y":0.8,"s":9,"f":true}]}',
    );
    expect(odd.start, RoomStart.classroom);
    expect(odd.wall, 0);
    expect(odd.floor, 0);
    expect(odd.pieces, hasLength(1));
    expect(odd.pieces.single.size, 2);
    expect(odd.pieces.single.flipped, isTrue);
    // At most 40 pieces are kept.
    final many = [
      for (var i = 0; i < 60; i++) {'id': 'plant', 'x': .5, 'y': .8},
    ];
    final big = RoomLayout.decode(
      RoomLayout.starter(RoomStart.home)
          .copyWith(pieces: const [])
          .encode()
          .replaceFirst('"items":[]', '"items":${jsonEncode(many)}'),
    );
    expect(big.pieces, hasLength(RoomLayout.maxPieces));
  });

  test('A004-CR-056: wall pieces stay on the wall, floor pieces on the '
      'floor', () {
    final win = RoomLayout.place(const RoomPiece('window', x: 1.4, y: .95));
    expect(win.x, lessThanOrEqualTo(.96));
    expect(win.y, lessThan(RoomLayout.horizon));
    final sofa = RoomLayout.place(const RoomPiece('sofa', x: -1, y: .1));
    expect(sofa.x, greaterThanOrEqualTo(.04));
    expect(sofa.y, greaterThan(RoomLayout.horizon));
    // Every piece has a name, a shelf and a sensible shape.
    for (final f in furniture) {
      expect(f.width, inExclusiveRange(0, 1), reason: f.id);
      expect(f.aspect, inExclusiveRange(0, 4), reason: f.id);
    }
    for (final s in RoomShelf.values) {
      expect(furnitureOn(s).length, greaterThanOrEqualTo(6), reason: s.name);
    }
    // Farther floor pieces are drawn smaller (depth).
    const size = Size(300, 400);
    final back = roomPieceRect(const RoomPiece('sofa', x: .5, y: .64), size);
    final front = roomPieceRect(const RoomPiece('sofa', x: .5, y: .96), size);
    expect(back.width, lessThan(front.width));
  });

  test('A004-CR-056: words on the room stay readable (>= 4.5:1)', () {
    final ink = DeskLook.of(DiaryStyle.classic, WritingDesk.room)!.ink;
    double ratio(Color a, Color b) {
      final la = a.computeLuminance(), lb = b.computeLuminance();
      return (math.max(la, lb) + .05) / (math.min(la, lb) + .05);
    }

    // The darkest things in a room: the night-ink wall, black furniture,
    // the blackboard.
    for (final under in const [
      Color(0xFF3A4660),
      Color(0xFF2B2A33),
      Color(0xFF2F4A3C),
      Color(0xFF000000),
    ]) {
      final page = Color.alphaBlend(DeskLook.roomVeil, under);
      expect(ratio(ink, page), greaterThan(4.5), reason: '$under');
    }
    // Calm Night veils the room as it veils light paper.
    final night = DeskLook.of(
      DiaryStyle.classic,
      WritingDesk.room,
      night: true,
    )!;
    expect(night.veiled, isTrue);
    final nightPage = Color.alphaBlend(
      DeskLook.veil,
      Color.alphaBlend(DeskLook.roomVeil, const Color(0xFFF1E4D0)),
    );
    expect(ratio(night.ink, nightPage), greaterThan(4.5));
  });

  testWidgets('A004-CR-056 ITEM-SCR13-24: picking My room opens the builder; '
      'starts, colours, furniture, tools and Undo all save at once', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = SettingsHarness();
    addTearDown(h.db.close);
    final desk = WritingDeskSetting();
    final a = await tester.runAsync(() => Appearance.load(h.settings));
    await h.pumpSettings(tester, appearance: a, writingDesk: desk);
    expect(find.byKey(SettingsScreen.myRoomRowKey), findsNothing);
    await tester.scrollUntilVisible(
      find.byKey(SettingsScreen.writingDeskRowKey),
      100,
    );
    await tester.pump();
    await tester.tap(find.byKey(SettingsScreen.writingDeskRowKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(SettingsScreen.writingDeskKey('room')));
    await tester.pumpAndSettle();
    expect(desk.value, WritingDesk.room);
    expect(find.byType(RoomBuilderScreen), findsOneWidget);
    expect(find.byKey(RoomBuilderScreen.hintKey), findsOneWidget);
    await _settle(tester);
    expect(MyRoom.arranged, isTrue);
    expect(await _stored(tester, h), RoomLayout.starter(RoomStart.home));
    await expectLater(
      find.byType(RoomBuilderScreen),
      matchesGoldenFile('../../../docs/screens/CR-056/room_builder_home.png'),
    );

    // A start replaces the room; the toast offers Undo for 10 s.
    await tester.tap(find.byKey(RoomBuilderScreen.startKey('classroom')));
    await tester.pumpAndSettle();
    expect(MyRoom.layout.value.start, RoomStart.classroom);
    expect(find.text('Room set to Classroom'), findsOneWidget);
    final snack = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(snack.duration, const Duration(seconds: 10));
    await _settle(tester);
    expect((await _stored(tester, h)).start, RoomStart.classroom);
    ScaffoldMessenger.of(tester.element(find.byType(RoomBuilderScreen)))
        .hideCurrentSnackBar();
    await tester.pumpAndSettle();

    // Colours.
    await tester.ensureVisible(find.byKey(RoomBuilderScreen.wallKey(3)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(RoomBuilderScreen.wallKey(3)));
    await tester.pump();
    expect(MyRoom.layout.value.wall, 3);

    // Furniture: the Work shelf, add a printer; it is selected.
    await tester.ensureVisible(find.byKey(RoomBuilderScreen.shelfKey('work')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(RoomBuilderScreen.shelfKey('work')));
    await tester.pumpAndSettle();
    expect(find.byKey(RoomBuilderScreen.pieceKey('workDesk')), findsOneWidget);
    expect(find.byKey(RoomBuilderScreen.pieceKey('sofa')), findsNothing);
    final before = MyRoom.layout.value.pieces.length;
    await tester.ensureVisible(
      find.byKey(RoomBuilderScreen.pieceKey('printer')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(RoomBuilderScreen.pieceKey('printer')));
    await tester.pumpAndSettle();
    expect(MyRoom.layout.value.pieces.length, before + 1);
    expect(MyRoom.layout.value.pieces.last.id, 'printer');
    expect(find.byKey(RoomBuilderScreen.flipKey), findsOneWidget);

    // Tools on the selected piece.
    await tester.tap(find.byKey(RoomBuilderScreen.flipKey));
    await tester.pump();
    expect(MyRoom.layout.value.pieces.last.flipped, isTrue);
    await tester.tap(find.byKey(RoomBuilderScreen.sizeKey));
    await tester.pump();
    expect(MyRoom.layout.value.pieces.last.size, 2);

    // Drag the printer up: a floor piece keeps its feet on the floor.
    final canvas = find.byKey(RoomBuilderScreen.canvasKey);
    final box = tester.getRect(canvas);
    final p = MyRoom.layout.value.pieces.last;
    final r = roomPieceRect(p, box.size).shift(box.topLeft);
    await tester.dragFrom(r.center, const Offset(-40, -300));
    await tester.pumpAndSettle();
    final moved = MyRoom.layout.value.pieces.last;
    expect(moved.id, 'printer');
    expect(moved.x, lessThan(p.x));
    expect(moved.y, greaterThan(RoomLayout.horizon));

    await tester.tap(find.byKey(RoomBuilderScreen.removeKey));
    await tester.pump();
    expect(MyRoom.layout.value.pieces.length, before);
    expect(find.byKey(RoomBuilderScreen.hintKey), findsOneWidget);

    // Undo walks back: the printer returns where it was dragged.
    await tester.tap(find.byKey(RoomBuilderScreen.undoKey));
    await tester.pump();
    expect(MyRoom.layout.value.pieces.last, moved);
    await _settle(tester);
    final kept = (await _stored(tester, h)).pieces.last;
    expect(kept.id, 'printer');
    expect(kept.x, closeTo(moved.x, 1e-3));
    expect(kept.y, closeTo(moved.y, 1e-3));
    expect(kept.flipped, isTrue);

    // Back in Settings the My room row opens the builder again.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(SettingsScreen.myRoomRowKey), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('A004-CR-056: the page is written inside the room, on a paper '
      'veil', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    MyRoom.layout.value = RoomLayout.starter(RoomStart.home);
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(
      tester,
      h.editor(
        style: DiaryStyleSetting(),
        desk: WritingDeskSetting(WritingDesk.room),
      ),
    );
    await tester.enterText(
      find.byKey(EditorScreen.textKey),
      'Moved the sofa under the window. The room feels like mine now.',
    );
    await tester.pumpAndSettle();
    expect(find.byType(DeskPaper), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(DeskPaper),
        matching: find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is RoomBackdropPainter,
        ),
      ),
      findsOneWidget,
    );
    await expectLater(
      find.byType(EditorScreen),
      matchesGoldenFile('../../../docs/screens/CR-056/editor_my_room.png'),
    );
  });
}

Future<RoomLayout> _stored(WidgetTester tester, SettingsHarness h) async =>
    RoomLayout.decode(
      await tester.runAsync<String?>(() => h.settings.read(MyRoom.key)),
    );

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump();
  }
}
