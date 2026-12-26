// © 2026 G-SS CO.,LTD
// A004-CR-037: sticker shadow, select frame (corner handle scales and turns,
// Flip, Remove), and the one-time card before the first photo pick.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/data/page_blocks.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';
import 'package:pagebloom/features/editor/sticker_layer.dart';

import '../photos/photo_fakes.dart';
import '../shell/shell_test.dart' show loadBrandFont;
import 'blocks_test.dart' show phone;
import 'chrome_helpers.dart';

class _Host extends StatefulWidget {
  const _Host(this.start);
  final List<StickerPlacement> start;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late var stickers = widget.start;

  @override
  Widget build(BuildContext context) => PagebloomApp(
    home: Scaffold(
      body: SizedBox(
        width: 360,
        height: 480,
        child: StickerLayer(
          stickers: stickers,
          removeLabel: 'Remove sticker',
          flipLabel: 'Flip sticker',
          builder: (id) => Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: const Color(0xFFE88FB4),
              borderRadius: BorderRadius.circular(24),
            ),
            alignment: Alignment.centerLeft,
            child: const Padding(
              padding: EdgeInsets.only(left: 12),
              child: Text('Hi'),
            ),
          ),
          onChanged: (s) => setState(() => stickers = s),
        ),
      ),
    ),
  );
}

List<StickerPlacement> _now(WidgetTester tester) =>
    tester.state<_HostState>(find.byType(_Host)).stickers;

void main() {
  setUpAll(loadBrandFont);

  test('flip round trips and old placements read as not flipped', () {
    const s = StickerPlacement(id: '1', stickerId: 'cat');
    final f = s.copyWith(flipped: true);
    final back = StickerPlacement.decode(StickerPlacement.encode([f, s]));
    expect(back.first.flipped, isTrue);
    expect(back.last.flipped, isFalse);
    expect(StickerPlacement.encode([s]), isNot(contains('"f"')));
  });

  testWidgets(
    'tap selects a sticker: the corner handle scales and turns it, Flip '
    'mirrors it, a tap outside drops the frame, Remove takes it away',
    (tester) async {
      phone(tester);
      await tester.pumpWidget(
        const _Host([StickerPlacement(id: 'a', stickerId: 'x', x: .5, y: .5)]),
      );
      await tester.pumpAndSettle();
      // Every sticker casts a soft shadow (a second, blurred copy).
      expect(find.byType(ImageFiltered), findsOneWidget);
      expect(find.byKey(StickerLayer.frameKey), findsNothing);

      await tester.tap(find.byKey(StickerLayer.stickerKey('a')));
      await tester.pumpAndSettle();
      expect(find.byKey(StickerLayer.frameKey), findsOneWidget);
      expect(find.byKey(StickerLayer.handleKey), findsOneWidget);
      await expectLater(
        find.byType(StickerLayer),
        matchesGoldenFile(
          '../../../docs/screens/CR-037/scr06_sticker_selected.png',
        ),
      );

      // Drag the corner handle out and round: bigger and turned.
      final handle = tester.getCenter(find.byKey(StickerLayer.handleKey));
      final centre = tester.getCenter(find.byKey(StickerLayer.stickerKey('a')));
      final from = handle - centre;
      final to = Offset(
        from.distance * 1.5 * math.cos(from.direction + math.pi / 6),
        from.distance * 1.5 * math.sin(from.direction + math.pi / 6),
      );
      final g = await tester.startGesture(handle);
      await g.moveTo(centre + from * 1.1);
      await g.moveTo(centre + to);
      await g.up();
      await tester.pumpAndSettle();
      final big = _now(tester).single;
      expect(big.scale, closeTo(1.5, .05));
      expect(big.rotation, closeTo(math.pi / 6, .02));
      // Position is unchanged by the handle.
      expect(big.x, .5);

      await tester.tap(find.byKey(StickerLayer.flipKey));
      await tester.pumpAndSettle();
      expect(_now(tester).single.flipped, isTrue);
      await expectLater(
        find.byType(StickerLayer),
        matchesGoldenFile(
          '../../../docs/screens/CR-037/scr06_sticker_flipped.png',
        ),
      );

      // A tap elsewhere drops the frame.
      await tester.tapAt(const Offset(20, 460));
      await tester.pumpAndSettle();
      expect(find.byKey(StickerLayer.frameKey), findsNothing);

      await tester.tap(find.byKey(StickerLayer.stickerKey('a')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(StickerLayer.deleteKey));
      await tester.pumpAndSettle();
      expect(_now(tester), isEmpty);
    },
  );

  testWidgets(
    'the first photo pick shows a short card (no permission asked); Not now '
    'picks nothing, Choose photos opens the picker; the card shows once',
    (tester) async {
      phone(tester);
      final h = PhotoHarness();
      addTearDown(h.db.close);
      h.source.next = [smallPhoto(1)];
      await h.pumpEditor(
        tester,
        h.editor(photos: h.pagePhotos, showTips: true),
      );
      await tester.tap(find.byKey(EditorScreen.moodKey(4)));
      await tester.enterText(find.byKey(EditorScreen.textKey), 'Beach');
      await tester.pumpAndSettle();
      await showBottomTools(tester);
      await tester.tap(find.text('Photo'));
      await tester.pumpAndSettle();
      expect(find.byKey(EditorScreen.photosExplainKey), findsOneWidget);
      expect(find.text('Add photos to this page'), findsOneWidget);
      await expectLater(
        find.byWidgetPredicate((w) => w is Overlay).first,
        matchesGoldenFile('../../../docs/screens/CR-037/scr06_photo_card.png'),
      );
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
      expect(h.source.limits, isEmpty);
      // The first-use tip for Photo sits over the tool bar for a moment.
      tester
          .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
          .clearSnackBars();
      await tester.pumpAndSettle();

      await showBottomTools(tester);
      await tester.tap(find.text('Photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(EditorScreen.photosExplainGoKey));
      await tester.pumpAndSettle();
      expect(h.source.limits, [6]);
      expect(await h.settings.read(EditorScreen.photosExplainedKey), '1');

      // Next time the picker opens straight away.
      await showBottomTools(tester);
      await tester.tap(find.text('Photo'));
      await tester.pumpAndSettle();
      expect(find.byKey(EditorScreen.photosExplainKey), findsNothing);
      expect(h.source.limits, [6, 5]);
      await h.finish(tester);
    },
  );
}
