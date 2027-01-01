// © 2026 G-SS CO.,LTD
// A004-CR-060 ITEM-SCR13-24: find pieces fast in the My room tray.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/room/room_builder_screen.dart';
import 'package:pagebloom/features/room/room_furniture.dart';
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
    MyRoom.arranged = true;
  });

  test('A004-CR-060: the recent list keeps known pieces only, newest first, '
      'no repeats, at most 8; each start opens its own tab', () {
    expect(MyRoom.decodeRecent('armchair,nope,sofa,armchair,,bed'), [
      'armchair',
      'sofa',
      'bed',
    ]);
    final many = [for (final f in furniture.take(12)) f.id].join(',');
    expect(MyRoom.decodeRecent(many).length, MyRoom.recentMax);
    expect(MyRoom.decodeRecent(null), isEmpty);
    expect(shelfFor(RoomStart.home), RoomShelf.home);
    expect(shelfFor(RoomStart.classroom), RoomShelf.classroom);
    expect(shelfFor(RoomStart.workspace), RoomShelf.work);
  });

  testWidgets('A004-CR-060 ITEM-SCR13-24: the tray opens on the right tab, '
      'added pieces show under Recent, Add another and a long press copy '
      'a placed piece', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = SettingsHarness();
    addTearDown(h.db.close);
    MyRoom.layout.value = RoomLayout.starter(RoomStart.classroom);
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

    // A classroom opens the Class tab.
    await tester.dragUntilVisible(
      find.byKey(RoomBuilderScreen.shelfKey(RoomShelf.classroom.name)),
      find.byType(ListView),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();
    final classChip = tester.widget<ChoiceChip>(
      find.byKey(RoomBuilderScreen.shelfKey(RoomShelf.classroom.name)),
    );
    expect(classChip.selected, isTrue);
    expect(find.text('Recent'), findsNothing);

    final id = furnitureOn(RoomShelf.classroom).first.id;
    await tester.ensureVisible(find.byKey(RoomBuilderScreen.pieceKey(id)));
    await tester.pumpAndSettle();
    final n = MyRoom.layout.value.pieces.length;
    await tester.tap(find.byKey(RoomBuilderScreen.pieceKey(id)));
    await tester.pumpAndSettle();
    expect(MyRoom.layout.value.pieces.length, n + 1);
    expect(MyRoom.recent.value, [id]);
    expect(find.byKey(RoomBuilderScreen.recentKey(id)), findsOneWidget);

    // Add another: the same piece, placed beside it.
    await tester.ensureVisible(find.byKey(RoomBuilderScreen.anotherKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(RoomBuilderScreen.anotherKey));
    await tester.pumpAndSettle();
    var pieces = MyRoom.layout.value.pieces;
    expect(pieces.length, n + 2);
    expect(pieces.last.id, id);
    expect(pieces.last.x, isNot(pieces[n].x));

    // Tap from Recent adds it again.
    await tester.ensureVisible(find.byKey(RoomBuilderScreen.recentKey(id)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(RoomBuilderScreen.recentKey(id)));
    await tester.pumpAndSettle();
    expect(MyRoom.layout.value.pieces.length, n + 3);

    // A long press on a placed piece copies it.
    await tester.ensureVisible(find.byKey(RoomBuilderScreen.canvasKey));
    await tester.pumpAndSettle();
    final canvas = find.byKey(RoomBuilderScreen.canvasKey);
    final box = tester.getRect(canvas);
    final room = MyRoom.layout.value;
    Offset? at;
    for (var y = 0.0; y < box.height && at == null; y += 6) {
      for (var x = 0.0; x < box.width; x += 6) {
        if (roomHit(room, box.size, Offset(x, y)) == 0) {
          at = Offset(x, y);
          break;
        }
      }
    }
    expect(at, isNotNull);
    await tester.longPressAt(box.topLeft + at!);
    await tester.pumpAndSettle();
    pieces = MyRoom.layout.value.pieces;
    expect(pieces.length, n + 4);
    expect(pieces.last.id, room.pieces[0].id);
    expect(MyRoom.recent.value.first, room.pieces[0].id);
    expect(MyRoom.recent.value, contains(id));

    await tester.ensureVisible(
      find.byKey(RoomBuilderScreen.recentKey(id)),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, 40));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(RoomBuilderScreen),
      matchesGoldenFile('../../../docs/screens/CR-060/room_recent.png'),
    );

    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump();
    }
    expect(
      await tester.runAsync<String?>(() => h.settings.read(MyRoom.recentKey)),
      MyRoom.recent.value.join(','),
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
