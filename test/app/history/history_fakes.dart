// © 2026 G-SS CO.,LTD
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/data/repos/entry_repository.dart';
import 'package:pagebloom/features/history/history_screen.dart';
import 'package:pagebloom/features/insights/streak.dart';
import 'package:pagebloom/features/styles/diary_style.dart';

import '../today/today_fakes.dart';

class HistoryHarness extends TodayHarness {
  int firstPageTaps = 0;
  final ads = <int>[];

  Future<String> page(
    int daysAgo,
    String body, {
    List<String> tags = const [],
    int hour = 9,
  }) {
    final day = DateTime(
      testNow.year,
      testNow.month,
      testNow.day - daysAgo,
      hour,
    );
    return EntryWriter(db, clock: () => day).create(
      EntryDraft(
        mode: 'personal',
        mood: 3,
        localDate: localDateKey(day),
        body: body,
        tags: tags,
      ),
    );
  }

  Future<void> pumpHistory(
    WidgetTester tester, {
    bool withAds = false,
    int pageSize = 30,
    Widget Function(BuildContext, int)? adSlot,
    ValueListenable<DiaryStyle>? style,
  }) async {
    await tester.pumpWidget(
      PagebloomApp(
        home: HistoryScreen(
          entries: reader,
          settings: settings,
          analytics: analytics,
          clock: () => testNow,
          pageSize: pageSize,
          onOpenEntry: opened.add,
          onNewPage: () => firstPageTaps++,
          style: style,
          adSlot:
              adSlot ??
              (withAds
                  ? (_, slot) {
                      ads.add(slot);
                      return SizedBox(key: ValueKey('ad.$slot'), height: 80);
                    }
                  : null),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}
