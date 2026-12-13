// © 2026 G-SS CO.,LTD
// LEG-004 bundled texts for SCR-18 (DRAFT until a lawyer and the Owner approve).
import '../../app/flavor.dart';
import '../../core/gss/screens/legal_screen.dart';
import '../../l10n/gen/app_localizations.dart';

/// Set to true only after the lawyer and the Owner approved the final texts
/// (56 release checklist, LEG-004). Until then prod builds show no rows.
const legalTextsReviewed = false;

List<GssLegalDocument> legalDocuments(AppLocalizations l, Flavor flavor) =>
    legalTextsReviewed || flavor == Flavor.dev
    ? [
        GssLegalDocument(
          title: l.legalTerms,
          asset: 'assets/legal/terms_en.txt',
        ),
        GssLegalDocument(
          title: l.legalPrivacy,
          asset: 'assets/legal/privacy_en.txt',
        ),
      ]
    : const [];
