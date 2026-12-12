// © 2026 G-SS CO.,LTD
// A004-T-022: SCR-22 home-screen widget data (BAT-04), launch, screenshots.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/features/widget/home_widget_sync.dart';
import 'package:pagebloom/features/widget/widget_launch.dart';

import '../shell/shell_test.dart' show loadBrandFont;
import '../today/today_fakes.dart';
import 'widget_fakes.dart';

void main() {
  setUpAll(loadBrandFont);

  testWidgets('no pages: Start today for every day', (tester) async {
    final h = WidgetHarness();
    addTearDown(h.db.close);
    await h.sync.sync();
    expect(h.port.saved[HomeWidgetSync.dateKey], '2026-12-12');
    for (var d = 0; d < 3; d++) {
      expect(h.port.saved[HomeWidgetSync.labelKey(d)], 'Start today');
    }
    expect(h.port.saved[HomeWidgetSync.newPageKey], 'New page');
    expect(h.port.refreshes, 1);
  });

  testWidgets('streak labels for today and the next two days', (tester) async {
    final h = WidgetHarness();
    addTearDown(h.db.close);
    await h.addPage(daysAgo: 2);
    await h.addPage(daysAgo: 1);
    await h.addPage();
    await h.sync.sync();
    expect(h.port.saved[HomeWidgetSync.labelKey(0)], '3-day streak');
    // Tomorrow without a page: today is still open, the streak holds.
    expect(h.port.saved[HomeWidgetSync.labelKey(1)], '3-day streak');
    // The day after: one forgiven miss keeps it.
    expect(h.port.saved[HomeWidgetSync.labelKey(2)], '3-day streak');
  });

  testWidgets('widget + opens a new page once and logs nothing else', (
    tester,
  ) async {
    final h = WidgetHarness();
    addTearDown(h.db.close);
    h.port.launchedWith = HomeWidgetSync.newPageUri;
    var opened = 0;
    await tester.pumpWidget(
      PagebloomApp(
        home: WidgetLaunchListener(
          sync: h.sync,
          settings: h.settings,
          analytics: h.analytics,
          clock: () => testNow,
          onNewPage: () => opened++,
          child: const SizedBox(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(opened, 1);
    expect(h.port.refreshes, 1);
    h.port.click(HomeWidgetSync.newPageUri);
    await tester.pumpAndSettle();
    expect(opened, 2);
    h.port.click(Uri.parse('pagebloom://other'));
    await tester.pumpAndSettle();
    expect(opened, 2);
    await tester.pumpWidget(const SizedBox());
  });

  test('Android layout holds only the label and the + button', () {
    final xml = File('android/app/src/main/res/layout/pagebloom_widget.xml')
        .readAsStringSync();
    expect(RegExp(r'<TextView').allMatches(xml).length, 1);
    expect(RegExp(r'<ImageButton').allMatches(xml).length, 1);
    expect(RegExp(r'<ImageView|<ListView|<GridView').hasMatch(xml), isFalse);
  });

  for (final dark in [false, true]) {
    for (final (name, label) in [
      ('start', 'Start today'),
      ('streak', '4-day streak'),
    ]) {
      testWidgets('preview $name ${dark ? 'dark' : 'light'}', (tester) async {
        tester.view.physicalSize = const Size(300, 120);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          ColoredBox(
            color: const Color(0xFF8A95A5),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: WidgetPreview(label: label, dark: dark),
            ),
          ),
        );
        await expectLater(
          find.byType(ColoredBox),
          matchesGoldenFile(
            '../../../docs/screens/T-022/scr22_${name}_${dark ? 'dark' : 'light'}.png',
          ),
        );
      });
    }
  }
}
