// © 2026 G-SS CO.,LTD
// A004-CR-057 ITEM-SCR13-24: the line-art room the user colours in.
import 'dart:convert';
import 'dart:ui' show PictureRecorder;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/room/room_builder_screen.dart';
import 'package:pagebloom/features/room/room_furniture.dart';
import 'package:pagebloom/features/room/room_ink.dart';
import 'package:pagebloom/features/room/room_model.dart';
import 'package:pagebloom/features/room/room_painter.dart';
import 'package:pagebloom/features/settings/settings_screen.dart';
import 'package:pagebloom/features/styles/diary_style.dart';
import 'package:pagebloom/theme/appearance.dart';

import '../settings/settings_fakes.dart';
import '../shell/shell_test.dart' show loadBrandFont;

void main() {
  setUpAll(loadBrandFont);

  setUp(() {
    MyRoom.layout.value = RoomLayout.starter(RoomStart.home);
    MyRoom.recent.value = const [];
    MyRoom.arranged = false;
  });

  test('A004-CR-057: the style and every crayon are saved and read back', () {
    final base = RoomLayout.starter(RoomStart.classroom);
    final pieces = [...base.pieces];
    pieces[2] = pieces[2].withTint(4);
    final l = base
        .copyWith(pieces: pieces)
        .withLook(lineArt: true)
        .withPartTint(RoomPart.floor, 10)
        .withPartTint(RoomPart.wallLeft, 6);
    final json = jsonDecode(l.encode()) as Map;
    expect(json['ink'], isTrue);
    expect(json['paint'], {'floor': 10, 'wallLeft': 6});
    expect(RoomLayout.decode(l.encode()), l);
    // The eraser takes a colour off; a coloured room keeps its old format.
    expect(l.withPartTint(RoomPart.floor, null).tints.keys, [
      RoomPart.wallLeft,
    ]);
    expect(jsonDecode(base.encode()), isNot(contains('ink')));
    // Odd crayons are dropped, never break the room.
    final odd = RoomLayout.decode(
      '{"v":2,"start":"home","ink":true,"paint":{"floor":99,"wallRight":1},'
      '"items":[{"id":"sofa","x":0.5,"y":0.5,"c":-3}]}',
    );
    expect(odd.lineArt, isTrue);
    expect(odd.tints, {RoomPart.wallRight: 1});
    expect(odd.pieces.single.tint, isNull);
  });

  test('A004-CR-057: a tap finds the wall or floor under it; ink keeps the '
      'crayon\'s light and shade', () {
    const s = Size(400, 400);
    final g = IsoRoom(s);
    expect(roomPartAt(s, g.project(.5, .5, 0)), RoomPart.floor);
    expect(roomPartAt(s, g.project(0, .5, .4)), RoomPart.wallLeft);
    expect(roomPartAt(s, g.project(.5, 0, .4)), RoomPart.wallRight);
    expect(roomPartAt(s, const Offset(2, 2)), isNull);
    // CR-058: the colour-it-in room is seen from inside, in perspective.
    final pv = IsoRoom(s, inside: true);
    for (final (pt, part) in [
      ((.6, .7, 0.0), RoomPart.floor),
      ((0.0, .5, .4), RoomPart.wallLeft),
      ((.5, 0.0, .4), RoomPart.wallRight),
      ((.5, .1, .8), RoomPart.ceiling),
    ]) {
      expect(
        roomPartAt(s, pv.project(pt.$1, pt.$2, pt.$3), inside: true),
        part,
      );
    }
    // Nearer is bigger.
    expect(pv.unitAt(.9, .9, 0), greaterThan(pv.unitAt(.1, .1, 0)));
    // A drag in perspective still keeps a piece on the floor.
    final sofa = RoomLayout.starter(RoomStart.home).pieces
        .firstWhere((p) => p.id == 'sofa');
    final moved = roomDrag(sofa, const Offset(0, -60), s, inside: true);
    expect(moved.x + moved.y, lessThan(sofa.x + sofa.y));
    expect(RoomLayout.place(moved), moved);
    final rec = PictureRecorder();
    final ink = InkCanvas(Canvas(rec));
    expect(ink.tone(const Color(0xFF8A5E3C)), const Color(0xFFFFFFFF));
    ink.fill = roomCrayons[7];
    final light = ink.tone(const Color(0xFFEEEEEE));
    final dark = ink.tone(const Color(0xFF333333));
    expect(light.computeLuminance(), greaterThan(dark.computeLuminance()));
    rec.endRecording().dispose();
  });

  test('A004-CR-059: the hand-drawn room is softer and fuller: puffy '
      'cushions, leafy plants, a teddy and a pile of books', () {
    expect(
      furnitureOn(RoomShelf.decor).map((f) => f.id),
      containsAll(['teddy', 'bookStack']),
    );
    for (final s in RoomStart.values) {
      expect(RoomLayout.starter(s).pieces.length, greaterThanOrEqualTo(11));
    }
    // A plant grows leaves wider than its pot only in the hand-drawn room.
    const size = Size(400, 400);
    const plant = RoomPiece('plant', x: .5, y: .5);
    final soft = roomPieceRect(plant, size, inside: true);
    final pot = IsoRoom(size, inside: true).unitAt(.5, .5, 0) * .08;
    expect(soft.width, greaterThan(pot * 1.5));
  });

  testWidgets('A004-CR-057 ITEM-SCR13-24: switch to Colour it in, pick a '
      'crayon, colour a piece, the floor and a wall; the eraser and Undo '
      'take colour off', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = SettingsHarness();
    addTearDown(h.db.close);
    MyRoom.arranged = true;
    final a = await tester.runAsync(() => Appearance.load(h.settings));
    await h.pumpSettings(
      tester,
      appearance: a,
      writingDesk: WritingDeskSetting(WritingDesk.room),
    );
    await tester.scrollUntilVisible(
      find.byKey(SettingsScreen.myRoomRowKey),
      100,
    );
    await tester.pump();
    await tester.tap(find.byKey(SettingsScreen.myRoomRowKey));
    await tester.pumpAndSettle();
    expect(find.byType(RoomBuilderScreen), findsOneWidget);

    await tester.ensureVisible(find.byKey(RoomBuilderScreen.lookLineKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(RoomBuilderScreen.lookLineKey));
    await tester.pumpAndSettle();
    expect(MyRoom.layout.value.lineArt, isTrue);
    // Wall and floor paints give way to the crayons.
    expect(find.byKey(RoomBuilderScreen.wallKey(0)), findsNothing);
    expect(find.byKey(RoomBuilderScreen.moveKey), findsOneWidget);

    await tester.ensureVisible(find.byKey(RoomBuilderScreen.crayonKey(7)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(RoomBuilderScreen.crayonKey(7)));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(RoomBuilderScreen.canvasKey));
    await tester.pumpAndSettle();
    expect(
      find.text('Tap a wall, the floor or a piece to colour it.'),
      findsOneWidget,
    );

    final canvas = find.byKey(RoomBuilderScreen.canvasKey);
    final box = tester.getRect(canvas);
    final g = IsoRoom(box.size, inside: true);
    // A bare spot on the floor (no piece over it).
    Offset? bare;
    for (var u = .98; u > .3 && bare == null; u -= .04) {
      for (var v = .98; v > .3; v -= .04) {
        final at = g.project(u, v, 0);
        if (roomHit(MyRoom.layout.value, box.size, at) == null &&
            roomPartAt(box.size, at, inside: true) == RoomPart.floor) {
          bare = at;
          break;
        }
      }
    }
    expect(bare, isNotNull);
    // The sofa.
    final room = MyRoom.layout.value;
    final sofa = room.pieces.indexWhere((p) => p.id == 'sofa');
    final r = roomPieceRect(room.pieces[sofa], box.size, inside: true);
    Offset? on;
    for (var y = r.top + 2; y < r.bottom && on == null; y += 3) {
      for (var x = r.left + 2; x < r.right; x += 3) {
        if (roomHit(room, box.size, Offset(x, y)) == sofa) {
          on = Offset(x, y);
          break;
        }
      }
    }
    await tester.tapAt(box.topLeft + on!);
    await tester.pump();
    expect(MyRoom.layout.value.pieces[sofa].tint, 7);
    // No piece is selected while colouring.
    expect(find.byKey(RoomBuilderScreen.flipKey), findsNothing);

    // The bare floor near the front corner, and the right wall up high.
    await tester.tapAt(box.topLeft + bare!);
    await tester.pump();
    expect(MyRoom.layout.value.tints[RoomPart.floor], 7);
    await tester.ensureVisible(find.byKey(RoomBuilderScreen.crayonKey(2)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(RoomBuilderScreen.crayonKey(2)));
    await tester.pump();
    await tester.tapAt(box.topLeft + g.project(.12, 0, .74));
    await tester.pump();
    expect(MyRoom.layout.value.tints[RoomPart.wallRight], 2);
    await expectLater(
      find.byType(RoomBuilderScreen),
      matchesGoldenFile('../../../docs/screens/CR-057/room_colour_in.png'),
    );

    await tester.ensureVisible(find.byKey(RoomBuilderScreen.eraserKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(RoomBuilderScreen.eraserKey));
    await tester.pump();
    await tester.tapAt(box.topLeft + bare);
    await tester.pump();
    expect(MyRoom.layout.value.tints.containsKey(RoomPart.floor), isFalse);
    await tester.tap(find.byKey(RoomBuilderScreen.undoKey));
    await tester.pump();
    expect(MyRoom.layout.value.tints[RoomPart.floor], 7);

    // Move puts the hand back: a tap selects a piece again.
    await tester.ensureVisible(find.byKey(RoomBuilderScreen.moveKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(RoomBuilderScreen.moveKey));
    await tester.pump();
    await tester.tapAt(box.topLeft + on);
    await tester.pump();
    expect(find.byKey(RoomBuilderScreen.flipKey), findsOneWidget);

    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump();
    }
    final kept = RoomLayout.decode(
      await tester.runAsync<String?>(() => h.settings.read(MyRoom.key)),
    );
    expect(kept.lineArt, isTrue);
    expect(kept.pieces[sofa].tint, 7);
    expect(kept.tints[RoomPart.wallRight], 2);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
