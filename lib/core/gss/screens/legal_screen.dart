import 'package:material_ui/material_ui.dart';

/// A legal text bundled with the app (works offline, no WebView, no JavaScript).
class GssLegalDocument {
  const GssLegalDocument({required this.title, required this.asset});
  final String title;

  /// Plain-text asset path, e.g. `assets/legal/terms_en.txt`.
  final String asset;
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
  });

  final String title;
  final List<GssLegalDocument> documents;
  final String licencesLabel;
  final String? applicationName;
  final String versionText;
  final String? contactLabel;
  final VoidCallback? onContact;

  static const licencesKey = ValueKey('gss.legal.licences');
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
