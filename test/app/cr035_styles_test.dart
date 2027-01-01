// © 2026 G-SS CO.,LTD
// A004-CR-035: diary styles on Today and the SCR-13 Diary style row.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/features/styles/diary_style.dart';
import 'package:pagebloom/features/styles/today_hero.dart';
import 'package:pagebloom/features/today/today_screen.dart';

import 'shell/shell_test.dart' show loadBrandFont;
import 'today/today_fakes.dart';

Future<void> loadHandFont() async {
  final bytes = File('assets/fonts/Caveat-SemiBold.ttf').readAsBytesSync();
  await (FontLoader(
    handFont,
  )..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
}

void main() {
  setUpAll(() async {
    await loadBrandFont();
    await loadHandFont();
  });

  Future<TodayHarness> seeded() async {
    final h = TodayHarness();
    await h.addPage(daysAgo: 6, mood: 2, body: 'Rainy, called grandma');
    await h.addPage(daysAgo: 5, mood: 4, body: 'Gym, finished the essay');
    await h.addPage(daysAgo: 3, mood: 5, body: 'Movie night with Lan');
    await h.addPage(daysAgo: 1, mood: 3, body: 'Market, bought tulips');
    await h.addPage(daysAgo: 0, mood: 4, body: 'Coffee on the balcony');
    return h;
  }

  Future<void> pumpStyled(
    WidgetTester tester,
    TodayHarness h,
    DiaryStyle s,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final p = await tester.runAsync(() => h.service.skipWelcome());
    await tester.pumpWidget(
      PagebloomApp(
        home: TodayScreen(
          profile: p!,
          profiles: h.service,
          entries: h.reader,
          settings: h.settings,
          analytics: h.analytics,
          clock: () => testNow,
          style: DiaryStyleSetting(s),
          onNewPage: h.newPages.add,
          onOpenEntry: h.opened.add,
          onOpenProfile: (_) async => null,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final s in DiaryStyle.values.skip(1)) {
    testWidgets('Today in the ${s.id} style', (tester) async {
      final h = await tester.runAsync(seeded);
      await pumpStyled(tester, h!, s);
      await expectLater(
        find.byType(TodayScreen),
        matchesGoldenFile('../../docs/screens/CR-035/today_${s.id}.png'),
      );
      await h.finish(tester);
      await h.db.close();
    });
  }

  testWidgets('Classic shows no hero; Notebook cover opens a new page; '
      'Bullet today row opens today', (tester) async {
    final h = await tester.runAsync(seeded);
    await pumpStyled(tester, h!, DiaryStyle.classic);
    expect(find.byKey(TodayHero.notebookKey), findsNothing);
    expect(find.byKey(TodayHero.weekKey), findsNothing);
    await pumpStyled(tester, h, DiaryStyle.notebook);
    await tester.tap(find.byKey(TodayHero.notebookKey));
    expect(h.newPages, ['personal']);
    expect(find.text('5 marbles this month'), findsOneWidget);
    await pumpStyled(tester, h, DiaryStyle.bullet);
    await tester.tap(find.byKey(TodayHero.dayKey('2026-12-12')));
    expect(h.opened, hasLength(1));
    await h.finish(tester);
    await h.db.close();
  });

  test('style id round-trips and unknown ids fall back to Classic', () {
    for (final s in DiaryStyle.values) {
      expect(DiaryStyle.fromId(s.id), s);
    }
    expect(DiaryStyle.fromId('nope'), DiaryStyle.classic);
    expect(DiaryStyle.fromId(null), DiaryStyle.classic);
  });
}
