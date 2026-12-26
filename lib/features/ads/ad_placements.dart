// © 2026 G-SS CO.,LTD
// A004-T-024: the app's ad placements AD-01..05 (42_ad-placement-map.md).
import 'package:material_ui/material_ui.dart';

import '../../core/gss/ads/ad_service.dart';
import '../../core/gss/ads/ad_slot.dart';
import '../../l10n/gen/app_localizations.dart';
import '../spaces/ad_calm.dart';

class AdPlacements {
  AdPlacements(this.ads, this.pacing);

  final AdService ads;
  final InterstitialPacing pacing;

  static const historyUnit = 'A004_native_history'; // AD-01
  static const statsUnit = 'A004_banner_stats'; // AD-02
  static const exportUnit = 'A004_interstitial_export'; // AD-03
  static const framePackUnit = 'A004_rewarded_framepack'; // AD-04
  static const stickerUnit = 'A004_rewarded_sticker'; // AD-05

  /// AD-01: a native card between History rows (every HistoryScreen.adEvery).
  /// Both feed ads hold the Space still while shown (AdCalm, CR-034).
  Widget history(BuildContext context, int slot) => AdCalm(
    key: ValueKey('ad.history.$slot'),
    builder: (visible) => GssAdSlot(
      service: ads,
      unit: historyUnit,
      format: GssAdFormat.native,
      label: AppLocalizations.of(context).adLabel,
      onVisible: visible,
    ),
  );

  /// AD-02: one banner at the end of Stats (only once it has 3+ pages).
  Widget stats(BuildContext context) => AdCalm(
    builder: (visible) => GssAdSlot(
      service: ads,
      unit: statsUnit,
      format: GssAdFormat.banner,
      label: AppLocalizations.of(context).adLabel,
      onVisible: visible,
    ),
  );

  /// AD-03: called only after a share finished (PageViewScreen.onShared), so
  /// never before the export is done. Skips pages in a low mood (P-021,
  /// mood 1-2); RULE-05 pacing and the shared gate decide the rest.
  Future<bool> afterShare(int mood) async {
    if (mood <= 2) return false;
    return ads.interstitial(exportUnit, pacing);
  }
}
