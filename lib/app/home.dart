// © 2026 G-SS CO.,LTD
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/bloom.dart';

import '../theme/appearance.dart';

import '../data/repos/profile_repository.dart';
import '../features/backup/backup_ports.dart';
import '../features/backup/backup_screen.dart';
import '../features/calendar/calendar_screen.dart';
import '../features/editor/editor_screen.dart';
import '../features/export/export_service.dart';
import '../features/page/page_view_screen.dart';
import '../features/history/history_screen.dart';
import '../features/insights/feature_use.dart';
import '../features/insights/insight_view.dart';
import '../features/insights/streak.dart';
import '../features/language/app_language.dart';
import '../features/lock/lock_ports.dart';
import '../features/profile/photo_source.dart';
import '../features/profile/profile_gate.dart';
import '../features/purchase/remove_ads.dart';
import '../features/profile/profile_screen.dart';
import '../features/settings/legal_texts.dart';
import '../features/settings/settings_screen.dart';
import '../features/spaces/space_layer.dart';
import '../features/spaces/space_scene.dart';
import '../features/shortcuts/app_shortcuts.dart';
import '../features/stats/stats_screen.dart';
import '../features/styles/diary_style.dart';
import '../features/styles/page_turn.dart';
import '../features/today/today_screen.dart';
import '../features/widget/widget_launch.dart';
import '../features/trash/trash_screen.dart';
import '../l10n/gen/app_localizations.dart';
import 'bootstrap.dart';
import 'flavor.dart';
import 'restart.dart';
import 'shell/app_shell.dart';
import '../features/photos/photo_crop.dart';

/// The tab shell with its screens wired to the app services.
class PagebloomHome extends StatelessWidget {
  const PagebloomHome({
    super.key,
    required this.services,
    required this.profile,
    required this.photos,
    required this.version,
    required this.biometrics,
    this.appearance,
  });

  /// CR-010 theme (Settings > Appearance).
  final Appearance? appearance;

  final AppServices services;
  final Profile profile;
  final PhotoSource photos;

  /// "1.0.0 (100)" for Settings and Legal.
  final String version;
  final BiometricPort biometrics;

  Future<Profile?> _openProfile(BuildContext context, Profile current) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          service: services.profile,
          photos: photos,
          initial: current,
          cropper: showPhotoCrop,
        ),
      ),
    );
    return saved == true ? services.profile.load() : null;
  }

  /// EVT-SCR05-01 → SCR-06 (new page in the switch mode).
  Future<void> _newPage(
    BuildContext context,
    String mode, {
    DateTime? day,
    bool voice = false,
  }) async {
    final id = await Navigator.of(context).push<String>(
      _editorRoute(
        builder: (_) => EditorScreen(
          showTips: true,
          mode: mode,
          initialDate: day,
          openVoice: voice,
          reader: services.entries,
          writer: services.writer,
          drafts: services.drafts,
          analytics: services.analytics,
          voice: services.capture ? services.voice : null,
          dictation: services.dictation,
          photos: services.photoTool ? services.photos : null,
          scanner: services.capture ? services.scanner : null,
          cropper: showPhotoCrop,
          onSaveError: services.review.saveFailed,
          stickers: services.stickers,
          framePacks: services.framePacks,
          style: services.diaryStyle,
          desk: services.writingDesk,
          bullet: services.bulletMarker,
          onDefaultBullet: (m) =>
              services.bulletMarker.choose(services.settings, m),
          onRemoveAds: services.removeAds.offered
              ? () => _removeAds(context)
              : null,
        ),
      ),
    );
    // EVT-SCR21-01: a successful save may lead to the store's review sheet.
    if (id == null) return;
    // CR-032: the Space's pace follows the mood of the page just saved.
    SpaceScene.mood.value = (await services.entries.byId(id))?.mood;
    // CR-031: a flower opens over Today for a saved page; CR-032: the open
    // Space adds its own burst (petals, bubbles, stars...).
    if (context.mounted) showBloom(context, theme: appearance?.value);
    // BAT-03: today's reminder is dropped once a page exists today.
    await services.reminder.rearm();
    await services.homeWidget.sync(); // BAT-04: the streak may have changed
    await services.review.afterSave(id);
  }

  /// SCR-09 Page view from Today, History, Calendar or an insight card.
  Future<void> _openPage(BuildContext context, String id) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (c) => PageViewScreen(
            entryId: id,
            reader: services.entries,
            writer: services.writer,
            settings: services.settings,
            analytics: services.analytics,
            media: services.media,
            exporter: ExportService(version: version.split(' ').first),
            share: SystemShare(),
            branches: services.branches,
            onShared: _afterShare,
            onEdit: (id) => _editPage(c, id),
          ),
        ),
      );

  /// SCR-15 from Settings or an unlock sheet (never under 13). Logs
  /// gss_feature_use for FN-12 once the purchase went through.
  Future<void> _removeAds(BuildContext context) => openRemoveAds(
    context,
    services.removeAds,
    onPurchased: () => logFeatureUseOncePerDay(
      services.settings,
      services.analytics,
      'FN-12',
      localDateKey(DateTime.now()),
    ),
  );

  /// AD-03: after a finished share, an interstitial may show (RULE-05 pacing),
  /// never for a page in a low mood (P-021: mood 1-2).
  void _afterShare(int mood) => unawaited(services.placements.afterShare(mood));

  /// EVT-SCR09-03 → SCR-06 on the saved page.
  Future<void> _editPage(BuildContext context, String id) async {
    await Navigator.of(context).push<String>(
      _editorRoute(
        builder: (_) => EditorScreen(
          showTips: true,
          mode: 'personal', // replaced by the page's own mode on load
          entryId: id,
          reader: services.entries,
          writer: services.writer,
          drafts: services.drafts,
          analytics: services.analytics,
          voice: services.capture ? services.voice : null,
          dictation: services.dictation,
          photos: services.photoTool ? services.photos : null,
          scanner: services.capture ? services.scanner : null,
          cropper: showPhotoCrop,
          onSaveError: services.review.saveFailed,
          stickers: services.stickers,
          framePacks: services.framePacks,
          style: services.diaryStyle,
          desk: services.writingDesk,
          bullet: services.bulletMarker,
          onDefaultBullet: (m) =>
              services.bulletMarker.choose(services.settings, m),
          onRemoveAds: services.removeAds.offered
              ? () => _removeAds(context)
              : null,
        ),
      ),
    );
    await services.homeWidget.sync();
  }

  /// CR-035: the Notebook style turns a sheet to open a page.
  PageRoute<String> _editorRoute({required WidgetBuilder builder}) {
    const settings = RouteSettings(name: SpaceLayer.quietRoute);
    return services.diaryStyle.value == DiaryStyle.notebook
        ? PageTurnRoute<String>(builder: builder, settings: settings)
        : MaterialPageRoute<String>(builder: builder, settings: settings);
  }

  /// EVT-SCR10-03 → SCR-11; completes with the view picked there.
  Future<HistoryView?> _openCalendar(BuildContext context) async {
    final p = await services.profile.load();
    final mode = p?.mainMode ?? profile.mainMode;
    if (!context.mounted) return null;
    return Navigator.of(context).push(
      MaterialPageRoute<HistoryView>(
        builder: (c) => CalendarScreen(
          entries: services.entries,
          settings: services.settings,
          analytics: services.analytics,
          mode: mode,
          onOpenEntry: (id) => _openPage(c, id),
          onWriteForDay: (day) => _newPage(c, mode, day: day),
          onList: () => Navigator.of(c).pop(HistoryView.list),
          onTree: () => Navigator.of(c).pop(HistoryView.tree),
        ),
      ),
    );
  }

  /// FN-23 card actions.
  InsightActions _insightActions(BuildContext context) => InsightActions(
    moveReminder: (m) =>
        services.reminder.enable(TimeOfDay(hour: m ~/ 60, minute: m % 60)),
    openPage: (id) => _openPage(context, id),
    pickTime: () async {
      final now = await services.reminder.time();
      if (!context.mounted) return;
      final t = await showTimePicker(
        context: context,
        initialTime: now ?? SettingsScreen.defaultReminder,
      );
      if (t != null) await services.reminder.enable(t);
    },
    write: () async {
      final p = await services.profile.load();
      if (context.mounted) _newPage(context, p?.mainMode ?? profile.mainMode);
    },
  );

  void _logInsightUse() => logFeatureUseOncePerDay(
    services.settings,
    services.analytics,
    'FN-23',
    localDateKey(DateTime.now()),
  );

  @override
  Widget build(BuildContext context) => _StartWriting(
    open: (c) async {
      final p = await services.profile.load();
      if (c.mounted) _newPage(c, p?.mainMode ?? profile.mainMode);
    },
    child: Builder(builder: _home),
  );

  Widget _home(BuildContext context) {
    return WidgetLaunchListener(
      sync: services.homeWidget,
      settings: services.settings,
      analytics: services.analytics,
      onNewPage: () async {
        final p = await services.profile.load();
        if (context.mounted) _newPage(context, p?.mainMode ?? profile.mainMode);
      },
      child: ShortcutListener(
        port: SystemShortcuts(),
        settings: services.settings,
        analytics: services.analytics,
        onShortcut: (s) async {
          final p = await services.profile.load();
          if (context.mounted) {
            _newPage(
              context,
              p?.mainMode ?? profile.mainMode,
              voice: s == AppShortcut.voice,
            );
          }
        },
        child: AppShell(
          pages: {
            AppTab.today: TodayScreen(
              profile: profile,
              profiles: services.profile,
              entries: services.entries,
              settings: services.settings,
              analytics: services.analytics,
              onNewPage: (mode) => _newPage(context, mode),
              onOpenEntry: (id) => _openPage(context, id),
              onOpenProfile: (p) => _openProfile(context, p),
              insight: TodayInsight(
                service: services.insights,
                actions: _insightActions(context),
                onUsed: _logInsightUse,
                changes: services.entries.watchLiveDates(),
              ),
              style: services.diaryStyle,
            ),
            AppTab.history: HistoryScreen(
              entries: services.entries,
              style: services.diaryStyle,
              settings: services.settings,
              analytics: services.analytics,
              onOpenEntry: (id) => _openPage(context, id),
              onNewPage: () async {
                final p = await services.profile.load();
                if (context.mounted) {
                  _newPage(context, p?.mainMode ?? profile.mainMode);
                }
              },
              onCalendar: () => _openCalendar(context),
              branches: services.branches,
              adSlot: services.placements.history,
            ),
            AppTab.stats: StatsScreen(
              entries: services.entries,
              style: services.diaryStyle,
              settings: services.settings,
              analytics: services.analytics,
              mode: profile.mainMode,
              insights: InsightsList(
                service: services.insights,
                actions: _insightActions(context),
                onUsed: _logInsightUse,
                limit: 3,
              ),
              adSlot: services.placements.stats,
              onWrite: () async {
                final p = await services.profile.load();
                if (context.mounted) {
                  _newPage(context, p?.mainMode ?? profile.mainMode);
                }
              },
            ),
            AppTab.settings: SettingsScreen(
              profiles: services.profile,
              lock: services.lock,
              biometrics: biometrics,
              privacy: services.privacy,
              settings: services.settings,
              entries: services.entries,
              analytics: services.analytics,
              version: version,
              reminder: services.reminder,
              insights: services.insights,
              appearance: appearance,
              spaces: services.spaces,
              spacesPack: services.spacesPack,
              diaryStyle: services.diaryStyle,
              writingDesk: services.writingDesk,
              language: services.language,
              uiKit: services.uiKit,
              look: services.look,
              mail: const SystemMail(),
              draftLanguages: currentFlavor() == Flavor.dev,
              removeAds: services.removeAds,
              onRemoveAds: () => _removeAds(context),
              onRestored: services.stickers.restore,
              onOpenBackup: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => BackupScreen(
                    backup: services.backup,
                    files: SystemBackupFiles(),
                    settings: services.settings,
                    analytics: services.analytics,
                    onRestart: () => RestartScope.restart(context),
                  ),
                ),
              ),
              onOpenProfile: (p) => _openProfile(context, p),
              onOpenTrash: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => TrashScreen(
                    entries: services.entries,
                    trash: services.trash,
                  ),
                ),
              ),
              // LEG-004 drafts: dev builds only until reviewed.
              legalDocuments: legalDocuments(
                AppLocalizations.of(context),
                currentFlavor(),
              ),
            ),
          },
        ),
      ),
    );
  }
}

/// A004-CR-055: Welcome's "Start writing" opens today's page at once.
class _StartWriting extends StatefulWidget {
  const _StartWriting({required this.open, required this.child});
  final Future<void> Function(BuildContext) open;
  final Widget child;

  @override
  State<_StartWriting> createState() => _StartWritingState();
}

class _StartWritingState extends State<_StartWriting> {
  bool _checked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_checked) return;
    _checked = true;
    if (!WelcomeHandoff.take(context)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.open(context);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
