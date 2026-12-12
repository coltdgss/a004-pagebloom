// © 2026 G-SS CO.,LTD
// A004-T-012: SCR-08 Voice recorder states, voice chips, screenshots.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/data/repos/entry_repository.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';
import 'package:pagebloom/features/voice/voice_panel.dart';
import 'package:pagebloom/features/voice/voice_ports.dart';

import '../shell/shell_test.dart' show loadBrandFont;
import 'voice_fakes.dart';

/// Opens the editor with Voice and the recorder panel.
Future<void> openPanel(
  WidgetTester tester,
  VoiceHarness h, {
  String? id,
}) async {
  await h.pumpEditor(tester, h.editor(voice: h.voice, entryId: id));
  await tester.tap(find.text('Voice'));
  await tester.pumpAndSettle();
}

/// Holds the record button for [d], then releases.
Future<void> hold(WidgetTester tester, Duration d) async {
  final g = await tester.startGesture(
    tester.getCenter(find.byKey(VoicePanel.recordKey)),
  );
  await tester.pump();
  await tester.pump(d);
  await g.up();
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadBrandFont);

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('hold records; the clip is encrypted and the temp file gone', (
    tester,
  ) async {
    phone(tester);
    final h = VoiceHarness();
    addTearDown(h.db.close);
    await openPanel(tester, h);
    expect(find.text('Hold to record'), findsOneWidget);
    expect(find.text('0:00 / 3:00'), findsOneWidget);

    final g = await tester.startGesture(
      tester.getCenter(find.byKey(VoicePanel.recordKey)),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 12));
    h.recorder.level(0.7);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Recording'), findsOneWidget);
    expect(find.text('0:12 / 3:00'), findsOneWidget);
    await expectLater(
      find.byType(EditorScreen),
      matchesGoldenFile('../../../docs/screens/T-012/scr08_recording.png'),
    );
    await g.up();
    await tester.pumpAndSettle();

    expect(find.text('Stopped'), findsOneWidget);
    expect(find.text('0:12'), findsOneWidget); // the chip
    expect(h.temp.files, isEmpty); // the plain recording is deleted
    expect(h.media.files.length, 1); // stored encrypted
    await expectLater(
      find.byType(EditorScreen),
      matchesGoldenFile('../../../docs/screens/T-012/scr08_stopped.png'),
    );
  });

  testWidgets('shorter than 1 s is discarded with MSG-I-10', (tester) async {
    final h = VoiceHarness();
    addTearDown(h.db.close);
    await openPanel(tester, h);
    await hold(tester, const Duration(milliseconds: 500));
    expect(find.text('Recording too short. Hold a little longer.'), findsOne);
    expect(h.media.files, isEmpty);
    expect(h.temp.files, isEmpty);
  });

  testWidgets('first use: MSG-I-02 pre-text, then the system prompt', (
    tester,
  ) async {
    phone(tester);
    final h = VoiceHarness(mic: MicStatus.askable);
    addTearDown(h.db.close);
    await openPanel(tester, h);
    expect(
      find.text(
        'Microphone access lets you add voice notes. You can still type.',
      ),
      findsOneWidget,
    );
    await expectLater(
      find.byType(EditorScreen),
      matchesGoldenFile('../../../docs/screens/T-012/scr08_first_use.png'),
    );
    await hold(tester, const Duration(seconds: 2));
    expect(h.mic.requests, 1);
    expect(h.recorder.starts, 0); // the press that asked does not record
    await hold(tester, const Duration(seconds: 2));
    expect(h.recorder.starts, 1);
    expect(find.text('0:02'), findsOneWidget);
  });

  testWidgets('tap mode with TalkBack: tap starts, tap stops', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final h = VoiceHarness();
    addTearDown(h.db.close);
    await openPanel(tester, h);
    expect(find.text('Tap to record'), findsOneWidget);
    await tester.tap(find.byKey(VoicePanel.recordKey));
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Recording'), findsOneWidget);
    await tester.tap(find.byKey(VoicePanel.recordKey));
    await tester.pumpAndSettle();
    expect(find.text('0:04'), findsOneWidget);
  });

  testWidgets('chip plays a decrypted temp copy, deleted when done', (
    tester,
  ) async {
    final h = VoiceHarness();
    addTearDown(h.db.close);
    await openPanel(tester, h);
    await hold(tester, const Duration(seconds: 3));
    await tester.tap(find.byKey(VoicePanel.closeKey)); // keyboard area back
    await tester.pumpAndSettle();
    await tester.tap(find.byType(VoiceChip));
    await tester.pumpAndSettle();
    expect(h.player.played.length, 1);
    expect(h.temp.files.keys, [h.player.played.single]);
    h.player.finish();
    await tester.pumpAndSettle();
    expect(h.temp.files, isEmpty);
  });

  testWidgets('save attaches the clip (TBL-02 voice, duration)', (
    tester,
  ) async {
    final h = VoiceHarness();
    addTearDown(h.db.close);
    await openPanel(tester, h);
    await hold(tester, const Duration(seconds: 5));
    await tester.tap(find.byKey(VoicePanel.closeKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(EditorScreen.moodKey(4)));
    await tester.tap(find.byKey(EditorScreen.saveKey));
    await tester.pumpAndSettle();
    final id = (await h.db.select(h.db.entries).get()).single.id;
    final media = await h.reader.media(id);
    expect(media.single.kind, 'voice');
    expect(media.single.durationMs, 5000);
    expect(h.media.files.keys, [media.single.fileName]);
  });

  testWidgets('discarding a new page deletes its clips', (tester) async {
    final h = VoiceHarness();
    addTearDown(h.db.close);
    await openPanel(tester, h);
    await hold(tester, const Duration(seconds: 2));
    expect(h.media.files.length, 1);
    await tester.tap(find.byKey(EditorScreen.closeKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(h.media.files, isEmpty);
  });

  testWidgets('long-press removes a saved clip; save deletes its file', (
    tester,
  ) async {
    final h = VoiceHarness();
    addTearDown(h.db.close);
    final file = await h.media.put([1, 2, 3]);
    final id = await h.writer.create(
      EntryDraft(
        mode: 'personal',
        mood: 3,
        localDate: '2026-12-12',
        addMedia: [
          NewMedia(kind: 'voice', fileName: file, bytes: 3, durationMs: 9000),
        ],
      ),
    );
    await h.pumpEditor(tester, h.editor(voice: h.voice, entryId: id));
    expect(find.text('0:09'), findsOneWidget);
    await tester.longPress(find.byType(VoiceChip));
    await tester.pumpAndSettle();
    expect(find.text('0:09'), findsNothing);
    expect(h.media.files, contains(file)); // kept until Save
    await tester.tap(find.byKey(EditorScreen.saveKey));
    await tester.pumpAndSettle();
    expect(await h.reader.media(id), isEmpty);
    expect(h.media.files, isEmpty);
  });

  testWidgets('chip reads "Voice note, 32 seconds, play"', (tester) async {
    final h = VoiceHarness();
    addTearDown(h.db.close);
    final handle = tester.ensureSemantics();
    await openPanel(tester, h);
    await hold(tester, const Duration(seconds: 32));
    expect(find.bySemanticsLabel('Voice note, 32 seconds, play'), findsOne);
    handle.dispose();
  });
}
