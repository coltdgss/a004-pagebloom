// © 2026 G-SS CO.,LTD
// A004-CR-045: offer the phone's own speech language pack when it is missing.
import 'package:flutter_test/flutter_test.dart';
import 'package:pagebloom/features/dictation/dictation.dart';
import 'package:pagebloom/features/dictation/speak_bar.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';

import '../editor/blocks_test.dart' show phone;
import '../editor/editor_fakes.dart';
import '../shell/shell_test.dart' show loadBrandFont;
import 'cr044_speak_test.dart' show FakeDictation;

void main() {
  setUpAll(loadBrandFont);

  testWidgets('missing pack: Get pack asks the phone, progress shows, then '
      'Speak listens', (tester) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    final d = FakeDictation(pack0: SpeechPackState.missing);
    await h.pumpEditor(tester, h.editor(dictation: d));
    await tester.tap(find.text('Speak'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Get the English voice pack once. Then Speak works without internet.',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Downloaded by your phone, not by Pagebloom'),
      findsOneWidget,
    );
    expect(d.calls, isEmpty, reason: 'nothing listens before the pack');
    await expectLater(
      find.byType(EditorScreen),
      matchesGoldenFile('../../../docs/screens/CR-045/scr06_speak_pack.png'),
    );

    await tester.tap(find.byKey(SpeakBar.getPackKey));
    await tester.pump();
    expect(d.calls, ['download']);
    d.emit(const DictationPack(PackDownload.progress, 40));
    await tester.pump();
    expect(find.text('40% done'), findsOneWidget);
    expect(
      find.text('Getting the English pack… you can keep writing.'),
      findsOneWidget,
    );

    d.pack0 = SpeechPackState.ready;
    d.emit(const DictationPack(PackDownload.done));
    await tester.pumpAndSettle();
    expect(d.calls, ['download', 'start']);
    expect(find.text('Listening… speak freely'), findsOneWidget);
    await tester.tap(find.byKey(SpeakBar.closeKey));
    await tester.pumpAndSettle();
    await h.finish(tester);
  });

  testWidgets('scheduled download: Check again listens once it is there', (
    tester,
  ) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    final d = FakeDictation(pack0: SpeechPackState.missing);
    await h.pumpEditor(tester, h.editor(dictation: d));
    await tester.tap(find.text('Speak'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(SpeakBar.getPackKey));
    await tester.pump();
    d.emit(const DictationPack(PackDownload.scheduled));
    await tester.pump();
    expect(
      find.text(
        'Your phone will finish the English pack soon, often on Wi-Fi.',
      ),
      findsOneWidget,
    );
    d.pack0 = SpeechPackState.ready;
    await tester.tap(find.byKey(SpeakBar.checkPackKey));
    await tester.pumpAndSettle();
    expect(d.calls, ['download', 'start']);
    await tester.tap(find.byKey(SpeakBar.closeKey));
    await tester.pumpAndSettle();
    await h.finish(tester);
  });

  testWidgets('language error while listening offers the pack; '
      'unsupported says so', (tester) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    final d = FakeDictation();
    await h.pumpEditor(tester, h.editor(dictation: d));
    await tester.tap(find.text('Speak'));
    await tester.pumpAndSettle();
    d.pack0 = SpeechPackState.missing;
    d.emit(const DictationError(13));
    await tester.pumpAndSettle();
    expect(find.byKey(SpeakBar.getPackKey), findsOneWidget);

    d.pack0 = SpeechPackState.unsupported;
    d.emit(const DictationError(12));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'This phone has no English voice pack yet. Try the mic on your keyboard.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(SpeakBar.getPackKey), findsNothing);
    await tester.tap(find.byKey(SpeakBar.closeKey));
    await tester.pumpAndSettle();
    await h.finish(tester);
  });
}
