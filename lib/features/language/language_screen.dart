// © 2026 G-SS CO.,LTD
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';

import '../../data/repos/settings_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import '../../theme/glyphs.dart';
import 'app_language.dart';

/// A004-CR-046 (ITEM-SCR13-20): SCR-13 > Language > App language.
/// The phone's language first, then the 50 languages by their own names
/// (ready ones selectable, the rest "Coming soon": a tap asks for it), and at
/// the bottom "Another language" to ask for one not in the list.
class LanguageScreen extends StatefulWidget {
  const LanguageScreen({
    super.key,
    required this.setting,
    required this.settings,
    required this.mail,
    required this.version,
    this.showDrafts = false,
  });

  final AppLanguageSetting setting;
  final SettingsRepository settings;
  final MailPort mail;
  final String version;

  /// Dev builds also offer translated languages not yet reviewed.
  final bool showDrafts;

  static const searchKey = ValueKey('language.search');
  static const phoneKey = ValueKey('language.phone');
  static const otherKey = ValueKey('language.other');
  static const otherFieldKey = ValueKey('language.otherField');
  static const sendKey = ValueKey('language.send');
  static ValueKey<String> rowKey(String tag) => ValueKey('language.$tag');

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  String _query = '';

  bool _ready(AppLanguage l) =>
      isTranslated(l) &&
      (widget.showDrafts || reviewedLanguageTags.contains(l.tag));

  bool _match(AppLanguage l) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return l.native.toLowerCase().contains(q) ||
        l.english.toLowerCase().contains(q) ||
        l.tag.toLowerCase().startsWith(q);
  }

  Future<void> _choose(String? tag) async {
    await widget.setting.choose(widget.settings, tag);
    if (mounted) Navigator.of(context).pop();
  }

  /// Opens the email app with a short request; nothing from the diary.
  Future<void> _ask(String language) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await widget.mail.compose(
      to: supportEmail,
      subject: l10n.languageMailSubject(language),
      body: l10n.languageMailBody(language, widget.version),
    );
    if (ok || !mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.languageNoMail(supportEmail)),
          action: SnackBarAction(
            label: l10n.languageCopyAddress,
            onPressed: () =>
                Clipboard.setData(const ClipboardData(text: supportEmail)),
          ),
        ),
      );
  }

  Future<void> _askFor(AppLanguage l) async {
    final l10n = AppLocalizations.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l10n.languageAskTitle(l.native)),
        content: Text(l10n.languageAskBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: Text(l10n.dialogCancel),
          ),
          FilledButton(
            key: LanguageScreen.sendKey,
            onPressed: () => Navigator.of(c).pop(true),
            child: Text(l10n.languageSend),
          ),
        ],
      ),
    );
    if (yes == true) await _ask('${l.native} (${l.english})');
  }

  Future<void> _other() async {
    final name = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _OtherSheet(),
    );
    final n = name?.trim() ?? '';
    if (n.isNotEmpty) await _ask(n);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final ready = appLanguages.where((l) => _ready(l) && _match(l)).toList();
    final soon = appLanguages.where((l) => !_ready(l) && _match(l)).toList();
    final current = widget.setting.value;
    Widget header(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.languageTitle),
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const GlyphIcon(GssGlyph.back),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: TextField(
              key: LanguageScreen.searchKey,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: l10n.languageSearch,
                border: OutlineInputBorder(borderRadius: Brand.signature(16)),
                isDense: true,
              ),
            ),
          ),
          if (_query.isEmpty)
            ListTile(
              key: LanguageScreen.phoneKey,
              title: Text(l10n.languagePhone),
              subtitle: Text(l10n.languagePhoneHint),
              selected: current == null,
              onTap: () => _choose(null),
            ),
          if (ready.isNotEmpty) header(l10n.languageReady),
          for (final l in ready)
            ListTile(
              key: LanguageScreen.rowKey(l.tag),
              title: Text(l.native),
              subtitle: Text(
                reviewedLanguageTags.contains(l.tag)
                    ? l.english
                    : l10n.languageDraft(l.english),
              ),
              selected: current == l.tag,
              onTap: () => _choose(l.tag),
            ),
          if (soon.isNotEmpty) header(l10n.languageSoon),
          for (final l in soon)
            ListTile(
              key: LanguageScreen.rowKey(l.tag),
              title: Text(
                l.native,
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
              ),
              subtitle: Text(l10n.languageSoonHint(l.english)),
              onTap: () => _askFor(l),
            ),
          if (ready.isEmpty && soon.isEmpty)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(l10n.languageNone),
            ),
          // The Owner's ask: at the bottom, a way to ask for a new language.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: OutlinedButton.icon(
              key: LanguageScreen.otherKey,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: Brand.signature(16),
                ),
              ),
              onPressed: _other,
              icon: const GlyphIcon(GssGlyph.add, size: 20),
              label: Text(l10n.languageOther),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Another language": the person types the language's name. The sheet owns
/// its text controller so it lives until the sheet has closed.
class _OtherSheet extends StatefulWidget {
  const _OtherSheet();

  @override
  State<_OtherSheet> createState() => _OtherSheetState();
}

class _OtherSheetState extends State<_OtherSheet> {
  final _field = TextEditingController();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.languageOther,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(l10n.languageOtherHint),
          const SizedBox(height: 12),
          TextField(
            key: LanguageScreen.otherFieldKey,
            controller: _field,
            autofocus: true,
            maxLength: 40,
            textInputAction: TextInputAction.send,
            decoration: InputDecoration(
              labelText: l10n.languageOtherField,
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (v) => Navigator.of(context).pop(v),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton(
              key: LanguageScreen.sendKey,
              style: FilledButton.styleFrom(
                minimumSize: const Size(64, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: Brand.signature(16),
                ),
              ),
              onPressed: () => Navigator.of(context).pop(_field.text),
              child: Text(l10n.languageSend),
            ),
          ),
          Text(l10n.languageAskBody, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}
