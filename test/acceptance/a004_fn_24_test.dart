// © 2026 G-SS CO.,LTD
// A004-FN-24: Launcher shortcuts Write today and Voice note (CR-013, A004-T-030).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/features/shortcuts/app_shortcuts.dart';
import 'package:pagebloom/features/voice/voice_panel.dart';

import '../app/today/today_fakes.dart';
import '../app/voice/voice_fakes.dart';

class FakeShortcutPort implements ShortcutPort {
  void Function(String type)? launch;
  List<({String type, String title})> items = const [];

  @override
  Future<void> initialize(void Function(String type) onLaunch) async =>
      launch = onLaunch;

  @override
  Future<void> setItems(List<({String type, String title})> items) async =>
      this.items = items;
}

void main() {
  group('A004-FN-24 Launcher shortcuts', () {
    testWidgets('A004-AC-FN24-01', (tester) async {
      // Given: The app is installed
      // When:  The user long-presses the launcher icon and taps Write today or Voice note
      // Then:  Pagebloom opens a new page for today, with the voice recorder open for
      //        Voice note; the lock screen still applies (the listener sits under the
      //        lock gate in PagebloomHome, so a shortcut lands after the PIN)
      final h = TodayHarness();
      addTearDown(h.db.close);
      final port = FakeShortcutPort();
      final got = <AppShortcut>[];
      await tester.pumpWidget(
        PagebloomApp(
          home: ShortcutListener(
            port: port,
            settings: h.settings,
            analytics: h.analytics,
            clock: () => testNow,
            onShortcut: got.add,
            child: const SizedBox(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(port.items.map((i) => i.title), ['Write today', 'Voice note']);
      expect(port.items.map((i) => i.type), [
        'pagebloom.write',
        'pagebloom.voice',
      ]);

      port.launch!('pagebloom.write');
      port.launch!('pagebloom.voice');
      port.launch!('other.app.thing');
      await tester.pump();
      expect(got, [AppShortcut.write, AppShortcut.voice]);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));

      // Voice note: the new page opens with the recorder panel already showing.
      final v = VoiceHarness();
      addTearDown(v.db.close);
      await v.pumpEditor(tester, v.editor(voice: v.voice, openVoice: true));
      expect(find.byKey(VoicePanel.recordKey), findsOneWidget);
      await v.pumpEditor(tester, v.editor(voice: v.voice));
      expect(find.byKey(VoicePanel.recordKey), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  });
}
