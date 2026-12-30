// © 2026 G-SS CO.,LTD
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../core/gss/adapters/google_ad_loader.dart';
import '../core/gss/adapters/mobile_ads_adapter.dart';
import '../core/gss/adapters/noop_ports.dart';
import '../core/gss/adapters/play_store_adapter.dart';
import '../core/gss/adapters/review_adapters.dart';
import '../core/gss/adapters/ump_consent_adapter.dart';
import '../core/gss/ads/ad_service.dart';
import '../core/gss/age.dart';
import '../core/gss/billing/ad_free.dart';
import '../core/gss/experiments/holdout.dart';
import '../core/gss/analytics.dart';
import '../core/gss/ports.dart';
import '../core/gss/privacy_service.dart';
import '../core/gss/stickers/sticker_catalog.dart';
import '../core/gss/stickers/sticker_shop.dart';
import '../core/gss/stickers/sticker_wallet.dart';
import '../core/gss/rating.dart';
import '../data/db/app_database.dart';
import '../data/db/data_key.dart';
import '../data/db/encrypted_executor.dart'
    if (dart.library.js_interop) '../data/db/encrypted_executor_web.dart';
import '../data/media/media_store.dart';
import '../data/repos/branch_repository.dart';
import '../data/repos/entitlement_repository.dart';
import '../data/repos/entry_repository.dart';
import '../data/repos/profile_repository.dart';
import '../data/repos/settings_repository.dart';
import '../features/editor/list_markers.dart';
import '../features/ads/ad_placements.dart';
import '../features/styles/diary_style.dart';
import '../features/ads/frame_packs.dart';
import '../features/backup/backup_service.dart';
import '../features/editor/draft_store.dart';
import '../features/lock/lock_service.dart';
import '../features/profile/profile_service.dart';
import '../features/insights/insights_service.dart';
import '../features/reminder/notification_ports.dart';
import '../features/reminder/reminder_service.dart';
import '../features/review/review_trigger.dart';
import '../features/trash/trash_service.dart';
import '../features/dictation/dictation.dart';
import '../features/voice/voice_ports.dart';
import '../features/widget/home_widget_sync.dart';
import '../features/photos/photo_grid.dart';
import '../features/photos/photo_service.dart';
import '../features/purchase/remove_ads.dart';
import '../features/scan/scan_port.dart';
import '../features/language/app_language.dart';
import '../theme/calm_night.dart';
import '../theme/ui_kit.dart';
import '../features/spaces/space_scene.dart';
import '../features/spaces/space_unlocks.dart';
import '../features/voice/voice_service.dart';
import '../features/room/room_model.dart';

/// TBL-07-backed store for the shared core's privacy state.
class SettingsPrivacyStore implements PrivacyStore {
  SettingsPrivacyStore(this._settings);
  final SettingsRepository _settings;
  @override
  Future<String?> read(String key) => _settings.read(key);
  @override
  Future<void> write(String key, String value) => _settings.write(key, value);
}

/// A004 ad unit names (gss-app.yaml ad_units) mapped to AdMob ids. Dev builds
/// use Google's test units only; prod stays empty, so no ad is requested,
/// until the Owner creates the AdMob app and its units.
AdUnits pagebloomAdUnits({required bool dev}) => AdUnits(
  dev
      ? {
          'A004_native_history': AdUnits.testIds[GssAdFormat.native]!,
          'A004_banner_stats': AdUnits.testIds[GssAdFormat.banner]!,
          'A004_interstitial_export':
              AdUnits.testIds[GssAdFormat.interstitial]!,
          'A004_rewarded_framepack': AdUnits.testIds[GssAdFormat.rewarded]!,
          'A004_rewarded_sticker': AdUnits.testIds[GssAdFormat.rewarded]!,
        }
      : const {},
);

/// TBL-07-backed store for interstitial pacing.
class SettingsPacingStore implements AdPacingStore {
  SettingsPacingStore(this._settings);
  final SettingsRepository _settings;
  @override
  Future<String?> read(String key) => _settings.read(key);
  @override
  Future<void> write(String key, String value) => _settings.write(key, value);
}

/// Everything the app needs at start (BAT-01 step 1: open the encrypted DB).
class AppServices {
  AppServices._(
    this.db,
    this.media,
    this.analytics,
    this.privacy,
    this.profile, {
    required bool devAds,
  }) : adUnits = pagebloomAdUnits(dev: devAds),
       capture = true,
       photoTool = true;

  /// Builds the services from parts that are already open. Used by the
  /// browser preview (lib/demo), which has no SQLCipher or Android plugins.
  AppServices.fromParts({
    required this.db,
    required this.media,
    required this.analytics,
    required this.privacy,
    required this.profile,
    this.photoTool = false,
  }) : adUnits = const AdUnits({}), // the preview never requests ads
       capture = false; // no files, mic or camera in the browser

  final AppDatabase db;
  final MediaStore media;
  final GssAnalytics analytics;
  final PrivacyService privacy;
  final ProfileService profile;
  final AdUnits adUnits;

  /// Voice, photo and scan tools (off in the browser preview).
  final bool capture;

  /// Preview only: the Photo tool picks pictures from the browser and keeps
  /// them in memory (CR-037).
  final bool photoTool;

  /// IF-BILLING (T-025): Play Billing for Remove ads and sticker packs.
  final StorePort store = PlayStoreAdapter();

  /// FN-12 Remove ads (T-025); never offered under 13 (RULE-11).
  late final AdFreeEntitlement removeAds = AdFreeEntitlement(
    productId: removeAdsSku,
    store: store,
    entitlements: EntitlementRepository(db),
    purchasesVisible: () => privacy.decision.purchasesVisible,
  );

  /// FN-21 ad-free holdout, 5% of new installs (T-026). Remote Config can
  /// change the share once the Owner's Firebase project exists.
  late final HoldoutCohort holdout = HoldoutCohort(
    store: SettingsPrivacyStore(settings),
    remote: NoRemoteConfigPort(),
    analytics: analytics,
  );

  /// No ads: holdout cohort (T-026) or Remove ads bought (T-025).
  bool adFree() => holdout.inHoldout || removeAds.owned;

  /// IF-ADMOB placements (T-024).
  late final AdService ads = AdService(
    settings: () => privacy.adSettings,
    loader: GoogleAdLoader(),
    units: adUnits,
    adFree: adFree,
    changes: removeAds,
  );
  late final InterstitialPacing pacing = InterstitialPacing(
    SettingsPacingStore(settings),
  );
  late final AdPlacements placements = AdPlacements(ads, pacing);
  late final FramePacks framePacks = FramePacks(
    settings: settings,
    adFree: adFree,
    under13: () => privacy.band == AgeBand.u13,
    rewardedOffered: () => privacy.decision.rewardedOffered,
    rewarded: ads.rewarded(AdPlacements.framePackUnit),
  );

  /// CR-032 S3: the Spaces pack (one-time; price at the Owner's Money gate).
  late final AdFreeEntitlement spacesPack = AdFreeEntitlement(
    productId: spacesPackSku,
    store: store,
    entitlements: EntitlementRepository(db),
    purchasesVisible: () => privacy.decision.purchasesVisible,
  );

  /// CR-032 S3: which Spaces are open (rewarded AD-04, pack, streak gift).
  late final SpaceUnlocks spaces = SpaceUnlocks(
    settings: settings,
    packOwned: () => spacesPack.owned,
    under13: () => privacy.band == AgeBand.u13,
    rewardedOffered: () => privacy.decision.rewardedOffered,
    rewarded: ads.rewarded(AdPlacements.framePackUnit),
  );

  /// CR-035 diary style (Classic, Notebook, Keepsake, Bullet).
  final DiaryStyleSetting diaryStyle = DiaryStyleSetting();
  final WritingDeskSetting writingDesk = WritingDeskSetting();

  /// CR-046 app language (null = the phone's language).
  final AppLanguageSetting language = AppLanguageSetting();

  /// CR-048 interface style (TBL-07 ui.kit).
  final UiKitSetting uiKit = UiKitSetting();

  /// CR-052 Calm Night look (TBL-07 ui.look).
  final AppLookSetting look = AppLookSetting();

  /// CR-038: photos become taped polaroids in the paper diary styles.
  void followDiaryLooks() {
    void apply() =>
        PhotoGrid.polaroids.value = diaryStyle.value != DiaryStyle.classic;
    apply();
    diaryStyle.addListener(apply);
  }

  /// CR-036 default bullet icon (TBL-07 editor.bullet).
  final BulletMarkerSetting bulletMarker = BulletMarkerSetting();
  late final EntryReader entries = EntryReader(db);
  late final SettingsRepository settings = SettingsRepository(db);
  late final EntryWriter writer = EntryWriter(db);
  late final BranchRepository branches = BranchRepository(db);
  late final DraftStore drafts = DraftStore(settings);
  late final TrashService trash = TrashService(writer, media);
  late final LockService lock = LockService(settings);
  late final ReviewTrigger review = ReviewTrigger(
    reader: entries,
    analytics: analytics,
    rating: RatingService(
      store: SettingsPrivacyStore(settings),
      review: InAppReviewAdapter(),
      network: ConnectivityNetwork(),
      analytics: analytics,
    ),
  );

  /// CR-017/CR-018 stickers. Rewarded unlocks use AD-05 (T-024), packs are
  /// bought through Play Billing (T-025).
  late final StickerWallet stickerWallet = StickerWallet(
    SettingsPrivacyStore(settings),
    StickerCatalog.standard(),
  );
  late final StickerShop stickers = StickerShop(
    wallet: stickerWallet,
    store: store,
    rewardedAds: ads.rewarded(AdPlacements.stickerUnit),
    gates: () {
      final d = privacy.decision;
      return ShopGates(
        purchases: d.purchasesVisible,
        rewarded: d.rewardedOffered,
      );
    },
    productPrefix: 'pagebloom',
  );
  late final BackupService backup = BackupService(db: db, media: media);
  late final HomeWidgetSync homeWidget = HomeWidgetSync(
    entries: entries,
    port: SystemHomeWidget(),
  );
  late final InsightsService insights = InsightsService(
    facts: InsightFactsReader(db).load,
    settings: settings,
    reminderMinutes: reminder.minutes,
    backoff: reminder.backedOff,
  );
  late final ReminderService reminder = ReminderService(
    settings: settings,
    entries: entries,
    notifications: SystemNotifications(),
  );
  late final PhotoService photos = PhotoService(
    media: media,
    source: SystemMultiPhotoPicker(),
  );
  final ScanPort scanner = MlKitScanPort();

  /// CR-044 Speak to write: on-device recognizer only (Android 12+).
  DictationPort dictation = AndroidDictation(); // demo swaps in a simulation
  late final VoiceService voice = VoiceService(
    media: media,
    recorder: SystemRecorder(),
    player: SystemPlayer(),
    mic: const SystemMicPermission(),
  );

  static Future<AppServices> open({bool devAds = true}) async {
    final support = await getApplicationSupportDirectory(); // app-private
    final db = openEncryptedDatabase(
      File('${support.path}/pagebloom.db'),
      await SecureDataKeyStore().loadOrCreate(),
    );
    final media = MediaStore(
      Directory('${support.path}/media'),
      await SecureDataKeyStore(name: SecureDataKeyStore.mediaKeyName)
          .loadOrCreate(),
    );
    await media.cleanTemp();
    final analytics = GssAnalytics(NoopAnalyticsPort());
    final privacy = PrivacyService(
      store: SettingsPrivacyStore(SettingsRepository(db)),
      ageSignal: NoAgeSignalPort(),
      consent: UmpConsentAdapter(),
      ads: MobileAdsAdapter(),
      analytics: analytics,
    );
    final services = AppServices._(
      db,
      media,
      analytics,
      privacy,
      ProfileService(ProfileRepository(db), media),
      devAds: devAds,
    );
    await services.stickerWallet.load();
    await services.holdout.load();
    await services.removeAds.load();
    await services.framePacks.load();
    await services.spacesPack.load();
    await services.spaces.load();
    await SpaceScene.load(services.settings);
    await services.diaryStyle.load(services.settings);
    await services.writingDesk.load(services.settings);
    await MyRoom.load(services.settings);
    await services.language.load(services.settings);
    await services.uiKit.load(services.settings);
    await services.look.load(services.settings);
    await services.bulletMarker.load(services.settings);
    services.followDiaryLooks();
    return services;
  }
}
