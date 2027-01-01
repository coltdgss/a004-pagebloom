// © 2026 G-SS CO.,LTD
// A004-T-025 FN-12 SCR-15: Remove ads, one-time purchase (STD-SCR-06).
import 'package:material_ui/material_ui.dart';

import '../../core/gss/billing/ad_free.dart';
import '../../core/gss/ports.dart';
import '../../core/gss/screens/purchase_screen.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/glyphs.dart';

/// gss-app.yaml iap_skus.
const removeAdsSku = 'remove_ads_lifetime';

/// Opens SCR-15. Never under 13 (AC FN12-04): returns false without a screen.
/// True when the purchase went through.
Future<bool> openRemoveAds(
  BuildContext context,
  AdFreeEntitlement entitlement, {
  VoidCallback? onPurchased,
}) async {
  if (!entitlement.offered) return false;
  final ok = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (c) {
        final l = AppLocalizations.of(c);
        return GssPurchaseScreen(
          title: l.removeAdsTitle,
          closeIcon: const GlyphIcon(GssGlyph.close),
          benefits: [
            GssPurchaseBenefit(
              const GlyphIcon(GssGlyph.close),
              l.removeAdsBenefit1,
            ),
            GssPurchaseBenefit(
              const GlyphIcon(GssGlyph.sticker),
              l.removeAdsBenefit2,
            ),
          ],
          buyLabel: l.removeAdsBuy,
          price: entitlement.price,
          onBuy: entitlement.buy,
          offlineMessage: l.msgE15,
          messageFor: (r) => switch (r) {
            StorePurchaseResult.pending => l.msgI09,
            StorePurchaseResult.purchased => null,
            _ => l.msgE06,
          },
        );
      },
    ),
  );
  if (ok == true) onPurchased?.call();
  return ok == true;
}
