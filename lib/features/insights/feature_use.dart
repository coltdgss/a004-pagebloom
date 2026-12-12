// © 2026 G-SS CO.,LTD
import '../../core/gss/analytics.dart';
import '../../data/repos/settings_repository.dart';

/// gss_feature_use{fn_id} at most once per local day per function (GIC 10d).
/// The day is remembered in TBL-07 only after the event was actually sent.
Future<void> logFeatureUseOncePerDay(
  SettingsRepository settings,
  GssAnalytics analytics,
  String fnId,
  String localDate,
) async {
  final key = 'feature_use.$fnId';
  if (await settings.read(key) == localDate) return;
  final sent = await analytics.logEvent('gss_feature_use', {'fn_id': fnId});
  if (sent) await settings.write(key, localDate);
}
