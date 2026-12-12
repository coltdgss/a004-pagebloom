// © 2026 G-SS CO.,LTD
import 'dart:async';

import 'package:home_widget/home_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/repos/entry_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../insights/streak.dart';

/// The home-screen widget storage and launch events, behind a port.
abstract class HomeWidgetPort {
  Future<void> save(Map<String, String> data);
  Future<void> refresh();

  /// The URI the app was started with from the widget, if any.
  Future<Uri?> initialLaunch();
  Stream<Uri?> get clicks;
}

class SystemHomeWidget implements HomeWidgetPort {
  /// Kotlin class in android/app (PagebloomWidgetProvider).
  static const provider = 'com.gsslabs.pagebloom.PagebloomWidgetProvider';

  @override
  Future<void> save(Map<String, String> data) async {
    for (final e in data.entries) {
      await HomeWidget.saveWidgetData<String>(e.key, e.value);
    }
  }

  @override
  Future<void> refresh() async {
    await HomeWidget.updateWidget(qualifiedAndroidName: provider);
  }

  @override
  Future<Uri?> initialLaunch() => HomeWidget.initiallyLaunchedFromHomeWidget();

  @override
  Stream<Uri?> get clicks => HomeWidget.widgetClicked;
}

/// BAT-04: writes what SCR-22 shows. Only fixed copy and the streak number
/// are stored, never entry text, mood or tags (RULE-07, AC FN11-03).
///
/// The widget refreshes itself at midnight without opening the database, so
/// the labels for today and the next two days are stored ahead: with no new
/// page a streak can live at most two more days (one forgiven miss), and from
/// the third day the widget shows "Start today".
class HomeWidgetSync {
  HomeWidgetSync({
    required this.entries,
    required this.port,
    this.clock = DateTime.now,
  });

  final EntryReader entries;
  final HomeWidgetPort port;
  final DateTime Function() clock;

  /// Keys read by the Kotlin provider.
  static const dateKey = 'pb_date';
  static String labelKey(int day) => 'pb_label_$day';
  static const startKey = 'pb_start';
  static const newPageKey = 'pb_new_page';

  /// The deep link the + button opens (EVT-SCR22-01).
  static final newPageUri = Uri.parse('pagebloom://new');

  static bool isNewPage(Uri? uri) =>
      uri != null && uri.scheme == newPageUri.scheme && uri.host == 'new';

  Future<Map<String, String>> data() async {
    final dates = await entries.liveDates();
    final now = clock();
    final today = DateTime(now.year, now.month, now.day);
    final l10n = lookupAppLocalizations(const Locale('en'));
    String label(int days) =>
        days == 0 ? l10n.widgetStart : l10n.widgetStreak(days);
    return {
      dateKey: localDateKey(today),
      for (var d = 0; d < 3; d++)
        labelKey(d): label(
          computeStreak(dates, today.add(Duration(days: d))).days,
        ),
      startKey: l10n.widgetStart,
      newPageKey: l10n.widgetNewPage,
    };
  }

  /// At app start, after a save and after a restore or delete all.
  Future<void> sync() async {
    try {
      await port.save(await data());
      await port.refresh();
    } on Object {
      // No widget host (tests, other platforms): nothing to update.
    }
  }
}
