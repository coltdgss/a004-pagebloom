// © 2026 G-SS CO.,LTD
import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../core/gss/billing/ad_free.dart';

import '../../theme/appearance.dart';
import '../../theme/calm_night.dart';
import '../templates/themes.dart';
import '../styles/diary_style.dart';
import '../styles/style_thumb.dart';
import '../spaces/space_picker.dart';
import '../spaces/space_scene.dart';
import '../spaces/space_unlocks.dart';

import '../export/export_service.dart';
import '../../core/gss/analytics.dart';
import '../../core/gss/consent.dart';
import '../../core/gss/privacy_service.dart';
import '../../core/gss/screens/legal_screen.dart';
import '../../core/gss/screens/permission_prompt.dart';
import '../../core/gss/screens/settings_list.dart';
import '../../data/db/app_database.dart';
import '../../data/repos/entry_repository.dart';
import '../../data/repos/profile_repository.dart';
import '../../data/repos/settings_repository.dart';
import '../language/app_language.dart';
import '../language/language_screen.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import '../insights/feature_use.dart';
import '../insights/streak.dart';
import '../lock/lock_gate.dart';
import '../lock/lock_ports.dart';
import '../lock/lock_screen.dart';
import '../lock/lock_service.dart';
import '../lock/pin_setup_screen.dart';
import '../profile/avatars.dart';
import '../profile/profile_service.dart';
import '../reminder/notification_ports.dart';
import '../insights/insights_service.dart';
import '../reminder/reminder_service.dart';
import '../../theme/ui_kit.dart';
import 'ui_kit_screen.dart';
import '../room/room_builder_screen.dart';
import '../room/room_model.dart';

/// SCR-13 Settings (STD-SCR-04@1 with the deviations in the spec): profile card,
/// Privacy (App lock, Privacy options), Accessibility (Mood symbols), Data (Trash),
/// Habits (Daily reminder), About (Legal and about, Version). Backup and Purchases
/// rows appear with their tasks (T-023, T-025); Purchases also stay hidden under
/// 13 (RULE-11).
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.profiles,
    required this.lock,
    required this.biometrics,
    required this.privacy,
    required this.settings,
    required this.entries,
    required this.analytics,
    required this.version,
    required this.onOpenProfile,
    required this.onOpenTrash,
    this.legalDocuments = const [],
    this.onMoreApps,
    this.reminder,
    this.insights,
    this.appearance,
    this.spaces,
    this.spacesPack,
    this.diaryStyle,
    this.writingDesk,
    this.language,
    this.uiKit,
    this.look,
    this.mail = const SystemMail(),
    this.draftLanguages = false,
    this.zonesOpen = false,
    this.onOpenBackup,
    this.pickTime,
    this.removeAds,
    this.onRemoveAds,
    this.onRestored,
    this.clock = DateTime.now,
  });

  final ProfileService profiles;
  final LockService lock;
  final BiometricPort biometrics;
  final PrivacyService privacy;
  final SettingsRepository settings;
  final EntryReader entries;
  final GssAnalytics analytics;

  /// "1.0.0 (100)" from the package info.
  final String version;
  final Future<Profile?> Function(Profile current) onOpenProfile;
  final VoidCallback onOpenTrash;

  /// Bundled legal texts (LEG-004); a missing text has no row.
  final List<GssLegalDocument> legalDocuments;

  /// Opens the store developer page (ITEM-SCR18-04). Null hides the row.
  final VoidCallback? onMoreApps;

  /// SCR-17; no row when absent.
  final Future<void> Function()? onOpenBackup;

  /// SVC-08; no row when absent.
  final ReminderService? reminder;

  /// ITEM-SCR13-13 Personal insights switch (FN-23). Null hides the row.
  final InsightsService? insights;

  /// FN-12 Purchases group (T-025). Null hides the group; it is also hidden
  /// under 13 (RULE-11, AC FN12-04).
  final AdFreeEntitlement? removeAds;

  /// Opens SCR-15.
  final Future<void> Function()? onRemoveAds;

  /// After Restore purchases (sticker packs are restored there too).
  final Future<void> Function()? onRestored;
  static const removeAdsKey = ValueKey('settings.removeAds');
  static const restoreKey = ValueKey('settings.restore');

  /// CR-010 Appearance > Theme. Null hides the group.
  final Appearance? appearance;
  static const themeRowKey = ValueKey('settings.theme');
  static ValueKey<String> themeKey(String id) => SpacePicker.tileKey(id);

  /// CR-032 S3: locked Spaces and the Spaces pack. Null: every Space open.
  final SpaceUnlocks? spaces;
  final AdFreeEntitlement? spacesPack;
  static const effectsRowKey = ValueKey('settings.effects');
  static const tiltRowKey = ValueKey('settings.tilt');
  static ValueKey<String> effectsKey(String id) =>
      ValueKey('settings.effects.$id');

  /// CR-035 ITEM-SCR13-18: diary style. Null hides the row.
  final DiaryStyleSetting? diaryStyle;

  /// CR-035 wave 2 ITEM-SCR13-19; null hides the row.
  final WritingDeskSetting? writingDesk;

  /// CR-046 app language; null hides the Language group (tests).
  final AppLanguageSetting? language;

  /// CR-048 interface style; null hides its row (tests).
  final UiKitSetting? uiKit;
  static const uiKitRowKey = ValueKey('settings.uiKit');

  /// CR-052 Calm Night switch; null hides its row (tests).
  final AppLookSetting? look;
  static const lookRowKey = ValueKey('settings.look');

  /// CR-049: header of a folding zone (language, privacy, appearance,
  /// accessibility, habits, data, purchases, about).
  static ValueKey<String> zoneKey(String id) => ValueKey('settings.zone.$id');
  final MailPort mail;

  /// Dev builds: also offer draft (unreviewed) translations.
  final bool draftLanguages;

  /// CR-049: zones start closed. Tests of the rows inside can open them all.
  final bool zonesOpen;
  static const languageRowKey = ValueKey('settings.language');
  static const writingDeskRowKey = ValueKey('settings.writingDesk');
  static const myRoomRowKey = ValueKey('settings.myRoom');
  static ValueKey<String> writingDeskKey(String id) =>
      ValueKey('settings.writingDesk.$id');
  static const diaryStyleRowKey = ValueKey('settings.diaryStyle');
  static ValueKey<String> diaryStyleKey(String id) =>
      ValueKey('settings.diaryStyle.$id');

  /// The time picker; tests inject one. Default: the Material dial.
  final Future<TimeOfDay?> Function(BuildContext context, TimeOfDay initial)?
  pickTime;
  final DateTime Function() clock;

  /// Default reminder time (ITEM-SCR13-03): 20:00, the evening wind-down.
  static const defaultReminder = TimeOfDay(hour: 20, minute: 0);

  static const moodSymbolsKey = 'mood_symbols';

  static const profileKey = ValueKey('settings.profile');
  static const lockKey = ValueKey('settings.lock');
  static const privacyOptionsKey = ValueKey('settings.privacyOptions');
  static const moodSymbolsRowKey = ValueKey('settings.moodSymbols');
  static const trashKey = ValueKey('settings.trash');
  static const legalKey = ValueKey('settings.legal');
  static const reminderKey = ValueKey('settings.reminder');
  static const insightsKey = ValueKey('settings.insights');
  static const backupKey = ValueKey('settings.backup');
  static const imageDetailsKey = ValueKey('settings.imageDetails');

  /// Same TBL-07 key the backup screen writes (ITEM-SCR13-04).
  static const lastBackupKey = 'backup.last_export';

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final Stream<List<EntryRow>> _trash = widget.entries.watchTrash();
  Profile? _profile;
  Uint8List? _photo;
  bool _lockOn = false;
  bool? _moodSymbols;
  bool _imageDetails = true;
  TimeOfDay? _reminder;
  bool _insightsOn = true;
  String? _lastBackup;
  bool _busy = false;

  /// CR-049 (Owner 22/12): one zone open at a time; all closed on entry.
  String? _open;

  bool _zoneOpen(String id) => widget.zonesOpen || _open == id;

  void _expandZone(String id, bool open) {
    if (widget.zonesOpen) return;
    if (open) {
      setState(() => _open = id);
    } else if (_open == id) {
      setState(() => _open = null);
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await widget.profiles.load();
    final photo = p == null ? null : await widget.profiles.photoBytes(p);
    final lockOn = await widget.lock.isEnabled();
    final symbols = await widget.settings.read(SettingsScreen.moodSymbolsKey);
    final reminder = await widget.reminder?.time();
    final insightsOn = await widget.insights?.enabled() ?? true;
    final lastBackup = await widget.settings.read(SettingsScreen.lastBackupKey);
    final imageDetails = await ExportSettings(widget.settings).metadata();
    if (!mounted) return;
    setState(() {
      _profile = p;
      _photo = photo;
      _lockOn = lockOn;
      _moodSymbols = symbols == null ? null : symbols == 'true';
      _reminder = reminder;
      _insightsOn = insightsOn;
      _lastBackup = lastBackup;
      _imageDetails = imageDetails;
    });
  }

  Future<void> _openProfile() async {
    final current = _profile ?? const Profile();
    final next = await widget.onOpenProfile(current);
    if (next == null || !mounted) return;
    final photo = await widget.profiles.photoBytes(next);
    if (mounted) {
      setState(() {
        _profile = next;
        _photo = photo;
      });
    }
  }

  /// EVT-SCR13-01. On: PIN setup. Off: the current PIN or biometrics first (10e).
  Future<void> _toggleLock(bool on) async {
    if (_busy) return;
    _busy = true;
    try {
      final nav = Navigator.of(context);
      bool done;
      if (on) {
        done =
            await nav.push<bool>(
              MaterialPageRoute(
                builder: (_) => PinSetupScreen(lock: widget.lock),
              ),
            ) ??
            false;
      } else {
        done =
            await nav.push<bool>(
              MaterialPageRoute(
                builder: (c) => LockScreen(
                  lock: widget.lock,
                  biometrics: widget.biometrics,
                  onUnlocked: () => Navigator.of(c).pop(true),
                ),
              ),
            ) ??
            false;
        if (done) await widget.lock.disable();
      }
      if (!done || !mounted) return;
      setState(() => _lockOn = on);
      await context.findAncestorStateOfType<LockGateState>()?.refresh();
      await logFeatureUseOncePerDay(
        widget.settings,
        widget.analytics,
        'A004-FN-10',
        localDateKey(widget.clock()),
      );
    } finally {
      _busy = false;
    }
  }

  /// EVT-SCR13-03: the UMP Privacy options form; offline → MSG-E-15.
  /// EVT-SCR13-04: rebuilds what the store account owns (AC FN12-03).
  Future<void> _restore(AdFreeEntitlement ent) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    var found = await ent.restore();
    if (widget.spacesPack case final p?) found = await p.restore() || found;
    await widget.onRestored?.call();
    messenger.showSnackBar(
      SnackBar(content: Text(found ? l10n.restoreDone : l10n.restoreNone)),
    );
  }

  Future<void> _privacyOptions() async {
    if (_busy) return;
    _busy = true;
    final messenger = ScaffoldMessenger.of(context);
    final offline = AppLocalizations.of(context).msgE15;
    try {
      await widget.privacy.openPrivacyOptions();
    } on PrivacyOptionsUnavailable {
      messenger.showSnackBar(SnackBar(content: Text(offline)));
    } finally {
      _busy = false;
    }
  }

  Future<void> _setMoodSymbols(bool on) async {
    setState(() => _moodSymbols = on);
    await widget.settings.write(
      SettingsScreen.moodSymbolsKey,
      on ? 'true' : 'false',
    );
  }

  Future<TimeOfDay?> _pick(TimeOfDay initial) {
    final custom = widget.pickTime;
    if (custom != null) return custom(context, initial);
    return showTimePicker(
      context: context,
      initialTime: initial,
      initialEntryMode: TimePickerEntryMode.dialOnly,
    );
  }

  /// ITEM-SCR13-03: switch off, or pick a time and then (Android 13+) SCR-20
  /// when POST_NOTIFICATIONS is missing. A no keeps the reminder off and the
  /// app works as before (AC FN11-02).
  Future<void> _setReminder({required bool on}) async {
    final service = widget.reminder;
    if (service == null || _busy) return;
    _busy = true;
    try {
      if (!on) {
        await service.disable();
        if (mounted) setState(() => _reminder = null);
        return;
      }
      final picked = await _pick(_reminder ?? SettingsScreen.defaultReminder);
      if (picked == null || !mounted) return;
      if (!await _ensurePermission(picked)) return;
      await service.enable(picked);
      if (!mounted) return;
      setState(() => _reminder = picked);
      await logFeatureUseOncePerDay(
        widget.settings,
        widget.analytics,
        'A004-FN-11',
        localDateKey(widget.clock()),
      );
    } finally {
      _busy = false;
    }
  }

  Future<bool> _ensurePermission(TimeOfDay picked) async {
    final port = widget.reminder!.notifications;
    var status = await port.status();
    if (status == NotifyStatus.askable && mounted) {
      final l10n = AppLocalizations.of(context);
      final allow = await GssPermissionPrompt.show(
        context,
        title: l10n.notifTitle(
          MaterialLocalizations.of(context).formatTimeOfDay(picked),
        ),
        body: l10n.notifBody,
        allowLabel: l10n.notifAllow,
        notNowLabel: l10n.notifNotNow,
      );
      if (!allow) return false;
      status = await port.request();
    }
    if (status == NotifyStatus.granted) return true;
    if (status == NotifyStatus.denied && mounted) _showDenied(port);
    return false;
  }

  /// MSG-I-07 with 'Open settings' (SCR-20 state "permanently denied").
  void _showDenied(NotificationPort port) {
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.msgI07),
        action: SnackBarAction(
          label: l10n.voiceOpenSettings,
          onPressed: () => unawaited(port.openSettings()),
        ),
      ),
    );
  }

  /// ITEM-SCR13-04: the last backup file date, in the locale's short form.
  String? _backupDate(BuildContext context) {
    final v = _lastBackup;
    if (v == null) return null;
    final d = DateTime.tryParse(v);
    return d == null
        ? null
        : MaterialLocalizations.of(context).formatShortDate(d);
  }

  void _openLegal() {
    final l10n = AppLocalizations.of(context);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GssLegalScreen(
          title: l10n.legalTitle,
          documents: widget.legalDocuments,
          licencesLabel: l10n.legalLicences,
          versionText: l10n.settingsVersion(widget.version),
          publisher: GssPublisher(
            fromLabel: l10n.legalFromCompany,
            copyright: l10n.legalCopyright,
          ),
          moreAppsLabel: l10n.legalMoreApps,
          // BRM-08: hidden until the Owner's store developer page exists; then
          // open it in the store app (no SDK, no tracking).
          onMoreApps: widget.onMoreApps,
        ),
      ),
    );
  }

  /// CR-010/CR-032: each Space shows a small live preview; a tap applies an
  /// open one at once, a locked one offers its unlock. A 30-day streak opens
  /// the gift Space first (A004-DEC-24).
  Future<void> _pickTheme(Appearance a) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (widget.spaces case final u?) {
      final streak = computeStreak(
        await widget.entries.liveDates(),
        widget.clock(),
      );
      if (await u.grantStreakGift(streak.days)) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.spaceStreakGift)));
      }
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => SpacePicker(
        current: a.value,
        unlocks: widget.spaces,
        pack: widget.spacesPack,
        onChoose: (t) => a.choose(widget.settings, t),
      ),
    );
  }

  /// CR-035: Classic / Notebook / Keepsake / Bullet, each with a small preview.
  Future<void> _pickDiaryStyle(DiaryStyleSetting setting) async {
    final l10n = AppLocalizations.of(context);
    final picked = await showModalBottomSheet<DiaryStyle>(
      context: context,
      showDragHandle: true,
      // Four rows with previews: taller than the default sheet on 640 dp.
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(
                  l10n.diaryStyleTitle,
                  style: Theme.of(c).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              for (final st in DiaryStyle.values)
                ListTile(
                  key: SettingsScreen.diaryStyleKey(st.id),
                  leading: DiaryStyleThumb(style: st),
                  title: Text(diaryStyleName(l10n, st)),
                  subtitle: Text(diaryStyleHint(l10n, st)),
                  selected: setting.value == st,
                  onTap: () => Navigator.of(c).pop(st),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) await setting.choose(widget.settings, picked);
  }

  /// CR-035 wave 2: Paper / Typewriter / Rainy window / Night lamp.
  Future<void> _pickWritingDesk(WritingDeskSetting setting) async {
    final l10n = AppLocalizations.of(context);
    final picked = await showModalBottomSheet<WritingDesk>(
      context: context,
      showDragHandle: true,
      // Four rows with previews: taller than the default sheet on 640 dp.
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(
                  l10n.writingDeskTitle,
                  style: Theme.of(c).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              for (final d in WritingDesk.values)
                ListTile(
                  key: SettingsScreen.writingDeskKey(d.id),
                  leading: WritingDeskThumb(desk: d),
                  title: Text(writingDeskName(l10n, d)),
                  subtitle: Text(writingDeskHint(l10n, d)),
                  selected: setting.value == d,
                  onTap: () => Navigator.of(c).pop(d),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked == null) return;
    await setting.choose(widget.settings, picked);
    // CR-056: the first pick of My room goes straight to the builder.
    if (picked == WritingDesk.room && !MyRoom.arranged && mounted) {
      await RoomBuilderScreen.open(context, widget.settings);
    }
  }

  /// CR-032: Full / Light / Off.
  Future<void> _pickEffects() async {
    final l10n = AppLocalizations.of(context);
    final picked = await showModalBottomSheet<SpaceEffects>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final e in SpaceEffects.values)
              ListTile(
                key: SettingsScreen.effectsKey(e.id),
                title: Text(effectsName(l10n, e)),
                selected: SpaceScene.effects.value == e,
                onTap: () => Navigator.of(c).pop(e),
              ),
          ],
        ),
      ),
    );
    if (picked != null) await SpaceScene.setEffects(widget.settings, picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // Default: off, or on when the system asks for high contrast (ITEM-SCR13-07).
    final symbols = _moodSymbols ?? MediaQuery.highContrastOf(context);
    final p = _profile ?? const Profile();
    final name = p.displayName?.trim();
    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Semantics(
            header: true,
            child: Text(
              l10n.tabSettings,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        // ITEM-SCR13-01 profile card (72 dp) → SCR-14.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Card(
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(borderRadius: Brand.signature(16)),
            child: InkWell(
              key: SettingsScreen.profileKey,
              customBorder: RoundedRectangleBorder(
                borderRadius: Brand.signature(16),
              ),
              onTap: _openProfile,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 72),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      ExcludeSemantics(
                        child: AvatarView(
                          avatarRef: p.avatarRef,
                          photo: _photo,
                          size: 48,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name == null || name.isEmpty
                                  ? l10n.profileTitle
                                  : name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              p.mainMode == 'work'
                                  ? l10n.commonModeWork
                                  : l10n.commonModePersonal,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        // CR-049: Appearance is the first zone; every look setting lives here.
        if (widget.appearance case final a?)
          GssSettingsGroup(
            title: l10n.settingsGroupAppearance,
            expanded: _zoneOpen('appearance'),
            onExpand: (v) => _expandZone('appearance', v),
            headerKey: SettingsScreen.zoneKey('appearance'),
            children: [
              // CR-052: one switch for the whole Calm Night look.
              if (widget.look case final look?)
                ValueListenableBuilder(
                  valueListenable: look,
                  builder: (context, l, _) => GssSwitchRow(
                    key: SettingsScreen.lookRowKey,
                    title: l10n.lookCalmNight,
                    subtitle: l10n.lookCalmNightHint,
                    value: l == AppLook.calmNight,
                    onChanged: (v) => look.choose(
                      widget.settings,
                      v ? AppLook.calmNight : AppLook.pagebloom,
                    ),
                  ),
                ),
              ValueListenableBuilder(
                valueListenable: a,
                builder: (context, t, _) => GssSettingsRow(
                  key: SettingsScreen.themeRowKey,
                  title: l10n.settingsTheme,
                  value: themeName(l10n, t),
                  onTap: () => _pickTheme(a),
                ),
              ),
              // CR-048 ITEM-SCR13-21: buttons, frames, headings, tab bar.
              if (widget.uiKit case final kit?)
                ValueListenableBuilder(
                  valueListenable: kit,
                  builder: (context, k, _) => GssSettingsRow(
                    key: SettingsScreen.uiKitRowKey,
                    title: l10n.settingsUiKit,
                    value: kitPresetName(l10n, k.preset),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => UiKitScreen(
                          setting: kit,
                          settings: widget.settings,
                          space: a.value,
                        ),
                      ),
                    ),
                  ),
                ),
              // CR-035 ITEM-SCR13-18: how Today and pages look.
              if (widget.diaryStyle case final ds?)
                ValueListenableBuilder(
                  valueListenable: ds,
                  builder: (context, st, _) => GssSettingsRow(
                    key: SettingsScreen.diaryStyleRowKey,
                    title: l10n.settingsDiaryStyle,
                    value: diaryStyleName(l10n, st),
                    onTap: () => _pickDiaryStyle(ds),
                  ),
                ),
              // CR-035 ITEM-SCR13-19: where pages are written.
              if (widget.writingDesk case final wd?)
                ValueListenableBuilder(
                  valueListenable: wd,
                  builder: (context, d, _) => GssSettingsRow(
                    key: SettingsScreen.writingDeskRowKey,
                    title: l10n.settingsWritingDesk,
                    value: writingDeskName(l10n, d),
                    onTap: () => _pickWritingDesk(wd),
                  ),
                ),
              // CR-056 ITEM-SCR13-24: arrange My room when it is the desk.
              if (widget.writingDesk case final wd?)
                ValueListenableBuilder(
                  valueListenable: wd,
                  builder: (context, d, _) => d != WritingDesk.room
                      ? const SizedBox.shrink()
                      : GssSettingsRow(
                          key: SettingsScreen.myRoomRowKey,
                          title: l10n.settingsMyRoom,
                          value: l10n.settingsMyRoomArrange,
                          onTap: () =>
                              RoomBuilderScreen.open(context, widget.settings),
                        ),
                ),
              // CR-032 ITEM-SCR13-15: how much the Space moves.
              ValueListenableBuilder(
                valueListenable: SpaceScene.effects,
                builder: (context, e, _) => GssSettingsRow(
                  key: SettingsScreen.effectsRowKey,
                  title: l10n.settingsEffects,
                  value: effectsName(l10n, e),
                  onTap: _pickEffects,
                ),
              ),
              // CR-032 ITEM-SCR13-16: depth follows the phone's tilt.
              ValueListenableBuilder(
                valueListenable: SpaceScene.tilt,
                builder: (context, on, _) => GssSwitchRow(
                  key: SettingsScreen.tiltRowKey,
                  title: l10n.settingsTilt,
                  value: on,
                  onChanged: (v) => SpaceScene.setTilt(widget.settings, v),
                ),
              ),
            ],
          ),
        // CR-046 ITEM-SCR13-20: app language.
        if (widget.language case final lang?)
          GssSettingsGroup(
            title: l10n.settingsGroupLanguage,
            expanded: _zoneOpen('language'),
            onExpand: (v) => _expandZone('language', v),
            headerKey: SettingsScreen.zoneKey('language'),
            children: [
              ValueListenableBuilder(
                valueListenable: lang,
                builder: (context, tag, _) => GssSettingsRow(
                  key: SettingsScreen.languageRowKey,
                  title: l10n.settingsAppLanguage,
                  value: languageByTag(tag)?.native ?? l10n.languagePhone,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => LanguageScreen(
                        setting: lang,
                        settings: widget.settings,
                        mail: widget.mail,
                        version: widget.version,
                        showDrafts: widget.draftLanguages,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        GssSettingsGroup(
          title: l10n.settingsGroupPrivacy,
          expanded: _zoneOpen('privacy'),
          onExpand: (v) => _expandZone('privacy', v),
          headerKey: SettingsScreen.zoneKey('privacy'),
          children: [
            GssSwitchRow(
              key: SettingsScreen.lockKey,
              title: l10n.settingsAppLock,
              value: _lockOn,
              onChanged: _toggleLock,
            ),
            GssSettingsRow(
              key: SettingsScreen.privacyOptionsKey,
              title: l10n.settingsPrivacyOptions,
              onTap: _privacyOptions,
            ),
            if (widget.insights != null)
              GssSwitchRow(
                key: SettingsScreen.insightsKey,
                title: l10n.settingsInsights,
                subtitle: l10n.settingsInsightsSub,
                value: _insightsOn,
                onChanged: (on) async {
                  setState(() => _insightsOn = on);
                  await widget.insights!.setEnabled(on);
                },
              ),
            // ITEM-SCR13-12 (RULE-12, AC FN07-05): on by default.
            GssSwitchRow(
              key: SettingsScreen.imageDetailsKey,
              title: l10n.settingsImageDetails,
              subtitle: l10n.settingsImageDetailsSub,
              value: _imageDetails,
              onChanged: (on) async {
                setState(() => _imageDetails = on);
                await ExportSettings(widget.settings).setMetadata(on);
              },
            ),
          ],
        ),
        GssSettingsGroup(
          title: l10n.settingsGroupAccessibility,
          expanded: _zoneOpen('accessibility'),
          onExpand: (v) => _expandZone('accessibility', v),
          headerKey: SettingsScreen.zoneKey('accessibility'),
          children: [
            GssSwitchRow(
              key: SettingsScreen.moodSymbolsRowKey,
              title: l10n.settingsMoodSymbols,
              value: symbols,
              onChanged: _setMoodSymbols,
            ),
          ],
        ),
        if (widget.reminder != null)
          GssSettingsGroup(
            title: l10n.settingsGroupHabits,
            expanded: _zoneOpen('habits'),
            onExpand: (v) => _expandZone('habits', v),
            headerKey: SettingsScreen.zoneKey('habits'),
            children: [
              GssSwitchRow(
                key: SettingsScreen.reminderKey,
                title: l10n.settingsReminder,
                subtitle: _reminder == null
                    ? null
                    : MaterialLocalizations.of(context)
                          .formatTimeOfDay(_reminder!),
                value: _reminder != null,
                onChanged: (on) => _setReminder(on: on),
                // Tapping the row picks a (new) time.
                onTap: () => _setReminder(on: true),
              ),
            ],
          ),
        GssSettingsGroup(
          title: l10n.settingsGroupData,
          expanded: _zoneOpen('data'),
          onExpand: (v) => _expandZone('data', v),
          headerKey: SettingsScreen.zoneKey('data'),
          children: [
            if (widget.onOpenBackup != null)
              GssSettingsRow(
                key: SettingsScreen.backupKey,
                title: l10n.settingsBackup,
                value: _backupDate(context),
                onTap: () async {
                  await widget.onOpenBackup!();
                  await _load(); // a new export updates the date
                },
              ),
            StreamBuilder<List<EntryRow>>(
              stream: _trash,
              builder: (context, snap) {
                final n = snap.data?.length ?? 0;
                return GssSettingsRow(
                  key: SettingsScreen.trashKey,
                  title: l10n.settingsTrash,
                  value: n == 0
                      ? null
                      : MaterialLocalizations.of(context).formatDecimal(n),
                  onTap: widget.onOpenTrash,
                );
              },
            ),
          ],
        ),
        if (widget.removeAds case final ent?
            when widget.privacy.decision.purchasesVisible)
          ListenableBuilder(
            listenable: ent,
            builder: (context, _) => GssSettingsGroup(
              title: l10n.settingsGroupPurchases,
              expanded: _zoneOpen('purchases'),
              onExpand: (v) => _expandZone('purchases', v),
              headerKey: SettingsScreen.zoneKey('purchases'),
              children: [
                if (ent.owned)
                  GssSettingsRow(
                    key: SettingsScreen.removeAdsKey,
                    title: l10n.settingsAdsRemoved,
                  )
                else
                  GssSettingsRow(
                    key: SettingsScreen.removeAdsKey,
                    title: l10n.settingsRemoveAds,
                    onTap: widget.onRemoveAds,
                  ),
                GssSettingsRow(
                  key: SettingsScreen.restoreKey,
                  title: l10n.settingsRestore,
                  onTap: () => _restore(ent),
                ),
              ],
            ),
          ),
        GssSettingsGroup(
          title: l10n.settingsGroupAbout,
          expanded: _zoneOpen('about'),
          onExpand: (v) => _expandZone('about', v),
          headerKey: SettingsScreen.zoneKey('about'),
          children: [
            GssSettingsRow(
              key: SettingsScreen.legalKey,
              title: l10n.settingsLegal,
              onTap: _openLegal,
            ),
          ],
        ),
        GssSettingsCaption(l10n.settingsVersion(widget.version)),
      ],
    );
  }
}

String themeName(AppLocalizations l, PagebloomTheme t) => spaceName(l, t);

String effectsName(AppLocalizations l, SpaceEffects e) => switch (e) {
  SpaceEffects.full => l.effectsFull,
  SpaceEffects.light => l.effectsLight,
  SpaceEffects.off => l.effectsOff,
};
