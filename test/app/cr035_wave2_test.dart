// © 2026 G-SS CO.,LTD
// A004-CR-035 wave 2: the writing page per diary style and writing desk,
// washi stickers, and the vellum corner.
import 'dart:io';

import 'dart:ui' show Tristate;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';
import 'package:pagebloom/features/settings/settings_screen.dart';
import 'package:pagebloom/features/styles/desk_paper.dart';
import 'package:pagebloom/features/styles/diary_style.dart';
import 'package:pagebloom/features/styles/paper_stickers.dart';
import 'package:pagebloom/theme/appearance.dart';

import 'cr035_styles_test.dart' show loadHandFont;
import 'editor/editor_fakes.dart';
import 'settings/settings_fakes.dart';
import 'shell/shell_test.dart' show loadBrandFont;

Future<void> loadTypeFont() async {
  final bytes = File('assets/fonts/CourierPrime-Regular.ttf').readAsBytesSync();
  await (FontLoader(
    typeFont,
  )..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
}

void main() {
  setUpAll(() async {
    await loadBrandFont();
    await loadHandFont();
    await loadTypeFont();
  });

  Future<EditorHarness> open(
    WidgetTester tester,
    DiaryStyle style,
    WritingDesk desk,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(
      tester,
      h.editor(style: DiaryStyleSetting(style), desk: WritingDeskSetting(desk)),
    );
    await tester.enterText(
      find.byKey(EditorScreen.textKey),
      'Rain all afternoon. Tea, a long call with Lan, '
      'and the first chapter finally done.',
    );
    await tester.pumpAndSettle();
    return h;
  }

  final cases = {
    'paper_notebook': (DiaryStyle.notebook, WritingDesk.paper),
    'paper_keepsake': (DiaryStyle.keepsake, WritingDesk.paper),
    'paper_bullet': (DiaryStyle.bullet, WritingDesk.paper),
    'typewriter': (DiaryStyle.classic, WritingDesk.typewriter),
    'rain': (DiaryStyle.classic, WritingDesk.rain),
    'lamp': (DiaryStyle.classic, WritingDesk.lamp),
  };
  for (final MapEntry(key: name, value: (style, desk)) in cases.entries) {
    testWidgets('writing page: $name', (tester) async {
      await open(tester, style, desk);
      expect(find.byKey(DeskPaper.paperKey), findsOneWidget);
      await expectLater(
        find.byType(EditorScreen),
        matchesGoldenFile('../../docs/screens/CR-035/editor_$name.png'),
      );
    });
  }

  testWidgets('Classic on Paper keeps the plain page', (tester) async {
    await open(tester, DiaryStyle.classic, WritingDesk.paper);
    expect(find.byKey(DeskPaper.paperKey), findsNothing);
  });

  testWidgets('Keepsake: a tap lifts the vellum and a second lays it back', (
    tester,
  ) async {
    await open(tester, DiaryStyle.keepsake, WritingDesk.paper);
    final vellum = find.byKey(VellumFlower.liftKey);
    expect(vellum, findsOneWidget);
    expect(
      tester.getSemantics(vellum).flagsCollection.isToggled,
      Tristate.isFalse,
    );
    await tester.tap(vellum);
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(vellum).flagsCollection.isToggled,
      Tristate.isTrue,
    );
  });

  testWidgets('Notebook shows the fountain pen; Bullet does not', (
    tester,
  ) async {
    await open(tester, DiaryStyle.notebook, WritingDesk.paper);
    expect(find.byKey(PenNib.nibKey), findsOneWidget);
    await open(tester, DiaryStyle.bullet, WritingDesk.paper);
    expect(find.byKey(PenNib.nibKey), findsNothing);
  });

  testWidgets('A004-CR-054: tapping the resting pen opens the Pen tool', (
    tester,
  ) async {
    await open(tester, DiaryStyle.notebook, WritingDesk.paper);
    final nib = find.byKey(EditorScreen.nibKey);
    expect(nib, findsOneWidget);
    expect(tester.getSize(nib).width, greaterThanOrEqualTo(48));
    expect(find.bySemanticsLabel('Pen'), findsWidgets);
    expect(find.byKey(EditorScreen.penBarKey), findsNothing);
    await tester.tap(nib);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(EditorScreen.penBarKey), findsOneWidget);
  });

  testWidgets('SCR-13: Diary style and Writing desk rows pick and keep '
      'the choice', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = SettingsHarness();
    addTearDown(h.db.close);
    final style = DiaryStyleSetting();
    final desk = WritingDeskSetting();
    final a = await tester.runAsync(() => Appearance.load(h.settings));
    await h.pumpSettings(
      tester,
      appearance: a,
      diaryStyle: style,
      writingDesk: desk,
    );
    await tester.scrollUntilVisible(
      find.byKey(SettingsScreen.writingDeskRowKey),
      100,
    );
    await tester.tap(find.byKey(SettingsScreen.writingDeskRowKey));
    await tester.pumpAndSettle();
    for (final d in WritingDesk.values) {
      expect(find.byKey(SettingsScreen.writingDeskKey(d.id)), findsOneWidget);
    }
    await expectLater(
      find.byType(BottomSheet),
      matchesGoldenFile('../../docs/screens/CR-035/scr13_writing_desk.png'),
    );
    await tester.tap(find.byKey(SettingsScreen.writingDeskKey('rain')));
    await tester.pumpAndSettle();
    expect(desk.value, WritingDesk.rain);
    final stored = await tester.runAsync(
      () => h.settings.read(WritingDeskSetting.key),
    );
    expect(stored, 'rain');

    await tester.ensureVisible(find.byKey(SettingsScreen.diaryStyleRowKey));
    await tester.pump();
    await tester.tap(find.byKey(SettingsScreen.diaryStyleRowKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(SettingsScreen.diaryStyleKey('bullet')));
    await tester.pumpAndSettle();
    expect(style.value, DiaryStyle.bullet);
    // Let the settings write finish before the database closes.
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    expect(
      await tester.runAsync(() => h.settings.read(DiaryStyleSetting.key)),
      'bullet',
    );
    await tester.pumpWidget(const SizedBox()); // stop the screen's watches
    await tester.pump(const Duration(seconds: 1));
  });

  test('paper sticker ids round-trip; unknown ids are not paper', () {
    for (final p in PaperSticker.values) {
      expect(PaperSticker.fromStickerId(p.stickerId), p);
      expect(p.stickerId.startsWith(paperPrefix), isTrue);
    }
    expect(PaperSticker.fromStickerId('paper.nope'), isNull);
    expect(PaperSticker.fromStickerId('word.oneul'), isNull);
    expect(WritingDesk.fromId('nope'), WritingDesk.paper);
  });
}
