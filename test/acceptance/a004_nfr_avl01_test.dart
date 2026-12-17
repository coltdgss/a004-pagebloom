// © 2026 G-SS CO.,LTD
// A004-T-028 TC-NFR-AVL-01 (CI part): every Must flow works with no network.
// The airplane-mode run on the reference phone stays manual (56 checklist).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';
import 'package:pagebloom/features/page/page_view_screen.dart';
import 'package:pagebloom/features/today/today_screen.dart';

import '../app/editor/editor_fakes.dart';
import '../app/page/page_fakes.dart';
import '../app/shell/shell_test.dart' show loadBrandFont;
import '../app/stickers/sticker_shop_test.dart' show phone;
import '../app/editor/chrome_helpers.dart';

/// Any attempt to open a connection fails the test.
class _NoNetwork extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      throw StateError('network used in airplane mode');
}

void main() {
  setUpAll(loadBrandFont);

  test('only SDK adapters may reach the network', () {
    // Ads, consent and billing SDKs live in lib/core/gss/adapters; nothing
    // else in the app may open a connection.
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.contains('lib/core/gss/adapters/')) continue;
      if (f.path.contains('/gen/') || f.path.endsWith('.g.dart')) continue;
      final src = f.readAsStringSync();
      if (RegExp(r'HttpClient|package:http/|\bSocket\.|WebSocket')
          .hasMatch(src)) {
        offenders.add(f.path);
      }
    }
    expect(offenders, isEmpty);
  });

  testWidgets('write, save, open and share a page offline', (tester) async {
    phone(tester);
    final net = _NoNetwork();
    HttpOverrides.global = net;
    addTearDown(() => HttpOverrides.global = null);

    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpTodayWithEditor(tester);
    await tester.tap(find.byKey(TodayScreen.newPageKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(EditorScreen.moodKey(4)));
    await tester.enterText(find.byKey(EditorScreen.textKey), 'Quiet evening');
    await tapSave(tester);
    await tester.pumpAndSettle();
    expect(find.text('Quiet evening'), findsOneWidget);
    await h.finish(tester);

    final p = PageHarness();
    addTearDown(p.db.close);
    final id = await p.addRich(voiceMs: 0);
    await p.pumpPage(tester, id);
    expect(find.byType(PageViewScreen), findsOneWidget);
    await p.shareNow(tester);
    expect(p.share.calls, hasLength(1));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
