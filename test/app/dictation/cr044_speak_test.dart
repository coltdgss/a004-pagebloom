// © 2026 G-SS CO.,LTD
// A004-CR-044: Speak to write with the phone's on-device recognizer.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/dictation/dictation.dart';
import 'package:pagebloom/features/dictation/speak_bar.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';

import '../editor/blocks_test.dart' show phone;
import '../editor/editor_fakes.dart';
import '../shell/shell_test.dart' show loadBrandFont;

class FakeDictation implements DictationPort {
  FakeDictation({
    this.ok = true,
    this.start0 = DictationStart.started,
    this.pack0 = SpeechPackState.ready,
  });
  final bool ok;
  final DictationStart start0;
  SpeechPackState pack0;
  final _events = StreamController<DictationEvent>.broadcast(sync: true);
  final calls = <String>[];

  void emit(DictationEvent e) => _events.add(e);

  @override
  Future<bool> available(String locale) async => ok;
  @override
  Future<DictationStart> start(String locale) async {
    calls.add('start');
    return start0;
  }

  @override
  Future<void> stop() async {
    calls.add('stop');
    emit(const DictationEnd());
  }

  @override
  Future<void> cancel() async => calls.add('cancel');
  @override
  Stream<DictationEvent> get events => _events.stream;
  @override
  Future<SpeechPack> pack(String locale) async =>
      (state: pack0, name: 'English');
  @override
  Future<bool> download(String locale) async {
    calls.add('download');
    return true;
  }
}

void main() {
  setUpAll(loadBrandFont);

  group('insertDictated', () {
    test('capital at a sentence start, one space between words', () {
      expect(
        insertDictated('', 0, 'went to the park').text,
        'Went to the park',
      );
      final r = insertDictated('Morning.', 8, 'coffee with Lan');
      expect(r.text, 'Morning. Coffee with Lan');
      expect(r.caret, r.text.length);
      expect(insertDictated('I felt', 6, 'calm').text, 'I felt calm');
    });
    test('in the middle keeps a space after; "new line" breaks', () {
      expect(insertDictated('ab cd', 2, 'x').text, 'ab x cd');
      expect(insertDictated('Hi', 2, 'there new line ok').text, 'Hi there\nok');
      expect(insertDictated('', 0, 'one new paragraph two').text, 'One\n\ntwo');
    });
  });

  testWidgets('Speak: faded words while speaking, finished phrases go into '
      'the page at the caret, Done ends', (tester) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    final d = FakeDictation();
    await h.pumpEditor(tester, h.editor(dictation: d));
    await tester.enterText(find.byKey(EditorScreen.textKey), 'Today.');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Speak'));
    await tester.pumpAndSettle();
    expect(find.byKey(EditorScreen.speakBarKey), findsOneWidget);
    expect(d.calls, ['start']);
    expect(find.text('Listening… speak freely'), findsOneWidget);
    expect(find.text('Heard on this phone only'), findsOneWidget);

    d.emit(const DictationPartial('long walk by'));
    await tester.pump();
    expect(find.text('long walk by'), findsOneWidget);
    await expectLater(
      find.byType(EditorScreen),
      matchesGoldenFile('../../../docs/screens/CR-044/scr06_speak.png'),
    );
    d.emit(const DictationFinal('long walk by the lake'));
    await tester.pump();
    final field = tester.widget<TextField>(find.byKey(EditorScreen.textKey));
    expect(field.controller!.text, 'Today. Long walk by the lake');

    await tester.tap(find.byKey(SpeakBar.doneKey));
    await tester.pumpAndSettle();
    expect(d.calls, ['start', 'stop']);
    expect(find.byKey(EditorScreen.speakBarKey), findsNothing);
    await h.finish(tester);
  });

  testWidgets('no on-device recognizer: no Speak tool', (tester) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor(dictation: FakeDictation(ok: false)));
    expect(find.text('Speak'), findsNothing);
    await h.finish(tester);
  });

  testWidgets('mic denied: the bar says so and starts nothing', (tester) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    final d = FakeDictation(start0: DictationStart.micDenied);
    await h.pumpEditor(tester, h.editor(dictation: d));
    await tester.tap(find.text('Speak'));
    await tester.pumpAndSettle();
    expect(
      find.text('Allow the microphone to speak to write.'),
      findsOneWidget,
    );
    expect(find.byKey(SpeakBar.doneKey), findsNothing);
    await tester.tap(find.byKey(SpeakBar.closeKey));
    await tester.pumpAndSettle();
    expect(find.byKey(EditorScreen.speakBarKey), findsNothing);
    await h.finish(tester);
  });
}
