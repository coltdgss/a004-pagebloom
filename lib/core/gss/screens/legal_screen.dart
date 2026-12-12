// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

/// A legal text bundled with the app (works offline, no WebView, no JavaScript).
class GssLegalDocument {
  const GssLegalDocument({required this.title, required this.asset});
  final String title;

  /// Plain-text asset path, e.g. `assets/legal/terms_en.txt`.
  final String asset;
}

/// Publisher block for STD-SCR-05 (BRM-07, A004-CR-012): the company mark with
/// "from `company`" and the copyright line. This screen is the only place in an
/// app where the company mark and the © line appear; app icons and splash
/// screens never carry them. The app passes its ARB strings.
class GssPublisher {
  const GssPublisher({required this.fromLabel, required this.copyright});
  final String fromLabel;
  final String copyright;

  /// Colour mark on light backgrounds, mono-white on dark (BRM-02).
  static const colourAsset = 'assets/brand/gss-mark-color.png';
  static const monoWhiteAsset = 'assets/brand/gss-mark-mono-white.png';
}

/// STD-SCR-05@1 Legal and about: bundled legal texts, Licences, optional Contact and
/// the version caption. Shared core screen: it holds no app copy; the app passes its
/// ARB strings. A document row is shown only when the app bundles that text.
class GssLegalScreen extends StatelessWidget {
  const GssLegalScreen({
    super.key,
    required this.title,
    required this.documents,
    required this.licencesLabel,
    this.applicationName,
    required this.versionText,
    this.contactLabel,
    this.onContact,
    this.publisher,
    this.moreAppsLabel,
    this.onMoreApps,
  });

  final String title;
  final List<GssLegalDocument> documents;
  final String licencesLabel;
  final String? applicationName;
  final String versionText;
  final String? contactLabel;
  final VoidCallback? onContact;

  /// Company block above the version caption (BRM-07).
  final GssPublisher? publisher;

  /// "More apps from `company`" row (BRM-08). Shown only when [onMoreApps] is
  /// set, i.e. when the store developer page exists. Opens the store page; no SDK.
  final String? moreAppsLabel;
  final VoidCallback? onMoreApps;

  static const licencesKey = ValueKey('gss.legal.licences');
  static const publisherKey = ValueKey('gss.legal.publisher');
  static const moreAppsKey = ValueKey('gss.legal.moreApps');
  static ValueKey<String> documentKey(String asset) =>
      ValueKey('gss.legal.doc.$asset');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget row(Key key, String label, VoidCallback onTap) => ConstrainedBox(
      key: key,
      constraints: const BoxConstraints(minHeight: 48),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        title: Text(label, style: theme.textTheme.bodyLarge),
        onTap: onTap,
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        children: [
          for (final d in documents)
            row(
              documentKey(d.asset),
              d.title,
              () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => _LegalTextView(document: d),
                ),
              ),
            ),
          row(
            licencesKey,
            licencesLabel,
            () => showLicensePage(
              context: context,
              applicationName: applicationName,
              applicationVersion: versionText,
            ),
          ),
          if (contactLabel != null && onContact != null)
            row(const ValueKey('gss.legal.contact'), contactLabel!, onContact!),
          if (moreAppsLabel != null && onMoreApps != null)
            row(moreAppsKey, moreAppsLabel!, onMoreApps!),
          if (publisher != null) _PublisherBlock(publisher: publisher!),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Text(
              versionText,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PublisherBlock extends StatelessWidget {
  const _PublisherBlock({required this.publisher});
  final GssPublisher publisher;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final mute = theme.colorScheme.onSurfaceVariant;
    return Semantics(
      key: GssLegalScreen.publisherKey,
      container: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Image.asset(
                dark ? GssPublisher.monoWhiteAsset : GssPublisher.colourAsset,
                width: 24,
                height: 24,
                filterQuality: FilterQuality.medium,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(publisher.fromLabel, style: theme.textTheme.bodyMedium),
                  Text(
                    publisher.copyright,
                    style: theme.textTheme.bodySmall?.copyWith(color: mute),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegalTextView extends StatelessWidget {
  const _LegalTextView({required this.document});
  final GssLegalDocument document;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(document.title)),
      body: FutureBuilder<String>(
        future: DefaultAssetBundle.of(context).loadString(document.asset),
        builder: (context, snap) => SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: SelectableText(
            snap.data ?? '',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ),
    );
  }
}
