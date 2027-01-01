// © 2026 G-SS CO.,LTD
import 'package:flutter_test/flutter_test.dart';
import 'package:pagebloom/theme/calm_night.dart';
import 'package:pagebloom/features/styles/diary_style.dart';
import 'package:pagebloom/core/gss/billing/ad_free.dart';
import 'package:pagebloom/theme/appearance.dart';
import 'package:pagebloom/features/spaces/space_unlocks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/core/gss/analytics.dart';
import 'package:pagebloom/core/gss/consent.dart';
import 'package:pagebloom/core/gss/privacy_service.dart';
import 'package:pagebloom/core/gss/screens/legal_screen.dart';
import 'package:pagebloom/data/repos/profile_repository.dart';
import 'package:pagebloom/features/lock/lock_gate.dart';
import 'package:pagebloom/features/reminder/reminder_service.dart';
import 'package:pagebloom/features/settings/settings_screen.dart';
import 'package:pagebloom/features/language/app_language.dart';
import 'package:pagebloom/theme/ui_kit.dart';

import '../gss/fakes.dart';
import '../lock/lock_fakes.dart';

/// Consent whose Privacy options form returns [afterOptions] (the user's new
/// choice), or fails like UMP does offline.
class OptionsConsent extends FakeConsent {
  OptionsConsent(super.snapshot, {this.afterOptions, this.offline = false});
  final ConsentSnapshot? afterOptions;
  bool offline;

  @override
  Future<ConsentSnapshot> showPrivacyOptions() async {
    calls.add('options');
    if (offline) throw const PrivacyOptionsUnavailable();
    if (afterOptions != null) snapshot = afterOptions!;
    return snapshot;
  }
}

/// Settings inside the real LockGate, with an adult whose consent is known.
class SettingsHarness extends LockHarness {
  SettingsHarness({ConsentSnapshot? afterOptions})
    : consent = OptionsConsent(consentOk, afterOptions: afterOptions);

  final OptionsConsent consent;
  final adsLog = <String>[];
  late final ads = FakeAds(adsLog);
  final store = FakeStore()..data[PrivacyService.ageBandKey] = '18p';
  final fakeAnalytics = FakeAnalytics();
  late final privacy = PrivacyService(
    store: store,
    ageSignal: FakeAgeSignal(),
    consent: consent,
    ads: ads,
    analytics: GssAnalytics(fakeAnalytics),
    clock: () => testNowForPrivacy,
  );
  final profilesOpened = <Profile>[];
  int trashOpened = 0;

  static final testNowForPrivacy = DateTime(2026, 12, 12);

  Future<void> pumpSettings(
    WidgetTester tester, {
    List<GssLegalDocument> legal = const [],
    ReminderService? reminder,
    Future<TimeOfDay?> Function(BuildContext, TimeOfDay)? pickTime,
    VoidCallback? onMoreApps,
    Appearance? appearance,
    AdFreeEntitlement? removeAds,
    Future<void> Function()? onRemoveAds,
    Future<void> Function()? onRestored,
    SpaceUnlocks? spaces,
    AdFreeEntitlement? spacesPack,
    DiaryStyleSetting? diaryStyle,
    WritingDeskSetting? writingDesk,
    AppLanguageSetting? language,
    UiKitSetting? uiKit,
    AppLookSetting? look,
    MailPort? mail,
    bool draftLanguages = false,
    bool zonesOpen = true,
  }) async {
    await privacy.start();
    await tester.pumpWidget(
      PagebloomApp(
        appearance: appearance,
        language: language,
        kit: uiKit,
        look: look,
        home: LockGate(
          key: gateKey,
          lock: lock,
          biometrics: bio,
          secure: secure,
          clock: () => now,
          child: Scaffold(
            body: SafeArea(
              child: SettingsScreen(
                profiles: service,
                lock: lock,
                biometrics: bio,
                privacy: privacy,
                settings: settings,
                entries: reader,
                analytics: analytics,
                version: '1.0.0 (100)',
                clock: () => now,
                legalDocuments: legal,
                reminder: reminder,
                pickTime: pickTime,
                onMoreApps: onMoreApps,
                appearance: appearance,
                spaces: spaces,
                spacesPack: spacesPack,
                diaryStyle: diaryStyle,
                writingDesk: writingDesk,
                language: language,
                uiKit: uiKit,
                look: look,
                mail: mail ?? const SystemMail(),
                draftLanguages: draftLanguages,
                zonesOpen: zonesOpen,
                removeAds: removeAds,
                onRemoveAds: onRemoveAds,
                onRestored: onRestored,
                onOpenProfile: (p) async {
                  profilesOpened.add(p);
                  return null;
                },
                onOpenTrash: () => trashOpened++,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}
