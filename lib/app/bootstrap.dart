// © 2026 G-SS CO.,LTD
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../core/gss/adapters/mobile_ads_adapter.dart';
import '../core/gss/adapters/noop_ports.dart';
import '../core/gss/adapters/review_adapters.dart';
import '../core/gss/adapters/ump_consent_adapter.dart';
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
import '../data/repos/entry_repository.dart';
import '../data/repos/profile_repository.dart';
import '../data/repos/settings_repository.dart';
import '../features/backup/backup_service.dart';
import '../features/editor/draft_store.dart';
import '../features/lock/lock_service.dart';
import '../features/profile/profile_service.dart';
import '../features/insights/insights_service.dart';
import '../features/reminder/notification_ports.dart';
import '../features/reminder/reminder_service.dart';
import '../features/review/review_trigger.dart';
import '../features/trash/trash_service.dart';
import '../features/voice/voice_ports.dart';
import '../features/widget/home_widget_sync.dart';
import '../features/voice/voice_service.dart';

/// TBL-07-backed store for the shared core's privacy state.
class SettingsPrivacyStore implements PrivacyStore {
  SettingsPrivacyStore(this._settings);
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
    this.profile,
  );

  /// Builds the services from parts that are already open. Used by the
  /// browser preview (lib/demo), which has no SQLCipher or Android plugins.
  AppServices.fromParts({
    required this.db,
    required this.media,
    required this.analytics,
    required this.privacy,
    required this.profile,
  });

  final AppDatabase db;
  final MediaStore media;
  final GssAnalytics analytics;
  final PrivacyService privacy;
  final ProfileService profile;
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

  /// CR-017/CR-018 stickers. Store and rewarded ads stay off until T-024 and
  /// T-025 connect their adapters; free stickers work from day one.
  late final StickerWallet stickerWallet = StickerWallet(
    SettingsPrivacyStore(settings),
    StickerCatalog.standard(),
  );
  late final StickerShop stickers = StickerShop(
    wallet: stickerWallet,
    store: NoStorePort(),
    rewardedAds: NoRewardedAdPort(),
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
  late final VoiceService voice = VoiceService(
    media: media,
    recorder: SystemRecorder(),
    player: SystemPlayer(),
    mic: const SystemMicPermission(),
  );

  static Future<AppServices> open() async {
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
    );
    await services.stickerWallet.load();
    return services;
  }
}
