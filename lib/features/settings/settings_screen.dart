import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../core/gss/analytics.dart';
import '../../core/gss/consent.dart';
import '../../core/gss/privacy_service.dart';
import '../../core/gss/screens/legal_screen.dart';
import '../../core/gss/screens/settings_list.dart';
import '../../data/db/app_database.dart';
import '../../data/repos/entry_repository.dart';
import '../../data/repos/profile_repository.dart';
import '../../data/repos/settings_repository.dart';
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

/// SCR-13 Settings (STD-SCR-04@1 with the deviations in the spec): profile card,
/// Privacy (App lock, Privacy options), Accessibility (Mood symbols), Data (Trash),
/// About (Legal and about, Version). Reminder, Backup and Purchases rows appear with
/// their tasks (T-021, T-023, T-025); Purchases also stay hidden under 13 (RULE-11).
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
  final DateTime Function() clock;

  static const moodSymbolsKey = 'mood_symbols';

  static const profileKey = ValueKey('settings.profile');
  static const lockKey = ValueKey('settings.lock');
  static const privacyOptionsKey = ValueKey('settings.privacyOptions');
  static const moodSymbolsRowKey = ValueKey('settings.moodSymbols');
  static const trashKey = ValueKey('settings.trash');
  static const legalKey = ValueKey('settings.legal');

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final Stream<List<EntryRow>> _trash = widget.entries.watchTrash();
  Profile? _profile;
  Uint8List? _photo;
  bool _lockOn = false;
  bool? _moodSymbols;
  bool _busy = false;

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
    if (!mounted) return;
    setState(() {
      _profile = p;
      _photo = photo;
      _lockOn = lockOn;
      _moodSymbols = symbols == null ? null : symbols == 'true';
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

  void _openLegal() {
    final l10n = AppLocalizations.of(context);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GssLegalScreen(
          title: l10n.legalTitle,
          documents: widget.legalDocuments,
          licencesLabel: l10n.legalLicences,
          versionText: l10n.settingsVersion(widget.version),
        ),
      ),
    );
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
        GssSettingsGroup(
          title: l10n.settingsGroupPrivacy,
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
          ],
        ),
        GssSettingsGroup(
          title: l10n.settingsGroupAccessibility,
          children: [
            GssSwitchRow(
              key: SettingsScreen.moodSymbolsRowKey,
              title: l10n.settingsMoodSymbols,
              value: symbols,
              onChanged: _setMoodSymbols,
            ),
          ],
        ),
        GssSettingsGroup(
          title: l10n.settingsGroupData,
          children: [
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
        GssSettingsGroup(
          title: l10n.settingsGroupAbout,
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
