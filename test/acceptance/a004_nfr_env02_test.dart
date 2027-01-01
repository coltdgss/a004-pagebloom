// © 2026 G-SS CO.,LTD
// A004-T-028 TC-NFR-ENV-02 (CI part): tap targets >= 48 dp, labelled tap
// targets and text contrast on the main screens at 360x640 dp. TalkBack and
// the Accessibility Scanner on a real phone stay manual (56 checklist).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../app/editor/editor_fakes.dart';
import '../app/history/history_fakes.dart';
import '../app/page/page_fakes.dart';
import '../app/settings/settings_fakes.dart';
import '../app/shell/shell_test.dart' show loadBrandFont;
import '../app/stats/stats_fakes.dart';
import '../app/stickers/sticker_shop_test.dart' show phone;
import '../app/today/today_fakes.dart';

/// [contrast] false where Flutter's pixel heuristic measures a coloured
/// border, bar or switch track inside the text's node instead of the text
/// (mood chips and toolbar in the Editor, mood bars in Stats, switch rows in
/// Settings; checked by eye on the goldens). Those screens get the
/// Accessibility Scanner on a phone (56 release checklist).
Future<void> checkGuidelines(
  WidgetTester tester, {
  bool contrast = true,
}) async {
  final handle = tester.ensureSemantics();
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  if (contrast) {
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  }
  handle.dispose();
}

Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(loadBrandFont);

  group('A004-NFR-ENV-02 Accessibility on the main screens', () {
    testWidgets('Today', (tester) async {
      phone(tester);
      final h = TodayHarness();
      addTearDown(h.db.close);
      await h.addPage(body: 'A calm walk.');
      await h.pump(tester);
      await checkGuidelines(tester);
      await unmount(tester);
    });

    testWidgets('Editor', (tester) async {
      phone(tester);
      final h = EditorHarness();
      addTearDown(h.db.close);
      await h.pumpEditor(tester, h.editor());
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await checkGuidelines(tester, contrast: false);
      await unmount(tester);
    });

    testWidgets('History', (tester) async {
      phone(tester);
      final h = HistoryHarness();
      addTearDown(h.db.close);
      await h.page(0, 'Lunch with Mai');
      await h.page(1, 'Rainy day');
      await h.pumpHistory(tester);
      await checkGuidelines(tester);
      await unmount(tester);
    });

    testWidgets('Stats', (tester) async {
      phone(tester);
      final h = StatsHarness();
      addTearDown(h.db.close);
      for (var i = 0; i < 4; i++) {
        await h.addPage(daysAgo: i);
      }
      await h.pumpStats(tester);
      await checkGuidelines(tester, contrast: false);
      await unmount(tester);
    });

    testWidgets('Page view', (tester) async {
      phone(tester);
      final h = PageHarness();
      addTearDown(h.db.close);
      final id = await h.addRich(voiceMs: 0);
      await h.pumpPage(tester, id);
      await checkGuidelines(tester);
      await unmount(tester);
    });

    testWidgets('Settings', (tester) async {
      phone(tester);
      final h = SettingsHarness();
      addTearDown(h.db.close);
      await h.pumpSettings(tester);
      await checkGuidelines(tester, contrast: false);
      await unmount(tester);
    });
  });

  group('A004-NFR-ENV-02 200% text on the main screens', () {
    Future<void> big(WidgetTester tester, Future<void> Function() pump) async {
      phone(tester);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pump();
      expect(tester.takeException(), isNull); // no overflow at 200%
      await unmount(tester);
    }

    testWidgets('Today', (tester) async {
      final h = TodayHarness();
      addTearDown(h.db.close);
      await big(tester, () async {
        await h.addPage(body: 'A calm walk.');
        await h.pump(tester);
      });
    });

    testWidgets('Editor', (tester) async {
      final h = EditorHarness();
      addTearDown(h.db.close);
      await big(tester, () => h.pumpEditor(tester, h.editor()));
    });

    testWidgets('History', (tester) async {
      final h = HistoryHarness();
      addTearDown(h.db.close);
      await big(tester, () async {
        await h.page(0, 'Lunch with Mai');
        await h.pumpHistory(tester);
      });
    });

    testWidgets('Stats', (tester) async {
      final h = StatsHarness();
      addTearDown(h.db.close);
      await big(tester, () async {
        for (var i = 0; i < 4; i++) {
          await h.addPage(daysAgo: i);
        }
        await h.pumpStats(tester);
      });
    });

    testWidgets('Page view', (tester) async {
      final h = PageHarness();
      addTearDown(h.db.close);
      await big(tester, () async {
        final id = await h.addRich(voiceMs: 0);
        await h.pumpPage(tester, id);
      });
    });

    testWidgets('Settings', (tester) async {
      final h = SettingsHarness();
      addTearDown(h.db.close);
      await big(tester, () => h.pumpSettings(tester));
    });
  });
}
