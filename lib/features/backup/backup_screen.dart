// © 2026 G-SS CO.,LTD
import 'dart:async';
import 'dart:io';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/gss/analytics.dart';
import '../../core/gss/screens/settings_list.dart';
import '../../data/repos/settings_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../insights/feature_use.dart';
import '../insights/streak.dart';
import 'backup_file.dart';
import 'backup_ports.dart';
import 'backup_service.dart';

/// SCR-17 Backup and restore (STD-SCR-10@1 with the password-file deviation,
/// FN-20, ADR-0002).
class BackupScreen extends StatefulWidget {
  const BackupScreen({
    super.key,
    required this.backup,
    required this.files,
    required this.settings,
    required this.analytics,
    required this.onRestart,
    this.clock = DateTime.now,
  });

  final BackupService backup;
  final BackupFiles files;
  final SettingsRepository settings;
  final GssAnalytics analytics;

  /// After import or delete all: the app starts over (SCR-05 or SCR-02).
  final VoidCallback onRestart;
  final DateTime Function() clock;

  /// TBL-07: date of the last exported backup file (ITEM-SCR13-04).
  static const lastExportKey = 'backup.last_export';

  static const exportKey = ValueKey('backup.export');
  static const importKey = ValueKey('backup.import');
  static const textKey = ValueKey('backup.text');
  static const deleteKey = ValueKey('backup.delete');
  static const passwordKey = ValueKey('backup.password');
  static const confirmKey = ValueKey('backup.confirm');
  static const okKey = ValueKey('backup.ok');
  static const typeKey = ValueKey('backup.type');

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _busy = false;

  /// Progress 0..1 while exporting or importing; null = idle.
  double? _progress;

  @override
  void initState() {
    super.initState();
    unawaited(
      logFeatureUseOncePerDay(
        widget.settings,
        widget.analytics,
        'A004-FN-20',
        localDateKey(widget.clock()),
      ),
    );
  }

  String get _stamp => DateFormat('yyyy-MM-dd').format(widget.clock());

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<T?> _run<T>(Future<T> Function() job) async {
    if (_busy) return null;
    setState(() {
      _busy = true;
      _progress = 0;
    });
    try {
      return await job();
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
        });
      }
    }
  }

  void _onProgress(double p) {
    if (mounted) setState(() => _progress = p);
  }

  /// EVT-SCR17-01.
  Future<void> _export() async {
    final l10n = AppLocalizations.of(context);
    final password = await _askPassword(confirm: true);
    if (password == null || !mounted) return;
    final dir = await widget.files.workDir();
    final file = File('${dir.path}/Pagebloom-$_stamp.pbk');
    try {
      await _run(
        () => widget.backup.export(file, password, progress: _onProgress),
      );
    } on BackupException {
      if (mounted) _snack(l10n.msgE07);
      return;
    }
    await widget.settings.write(
      BackupScreen.lastExportKey,
      localDateKey(widget.clock()),
    );
    await widget.files.share(file, 'application/octet-stream');
  }

  /// EVT-SCR17-02: pick, MSG-W-04, password, replace.
  Future<void> _import() async {
    final l10n = AppLocalizations.of(context);
    final file = await widget.files.pickBackup();
    if (file == null || !mounted) return;
    final go = await _confirm(l10n.msgW04, l10n.dialogContinue);
    if (!go || !mounted) return;
    final password = await _askPassword(confirm: false);
    if (password == null || !mounted) return;
    try {
      await _run(
        () => widget.backup.import(file, password, progress: _onProgress),
      );
    } on BackupException catch (e) {
      if (mounted) {
        _snack(e.error == BackupError.newerVersion ? l10n.msgE16 : l10n.msgE08);
      }
      return;
    }
    widget.onRestart();
  }

  /// EVT-SCR17-04: MSG-W-06, then the share sheet.
  Future<void> _exportText() async {
    final l10n = AppLocalizations.of(context);
    final go = await _confirm(l10n.msgW06, l10n.backupExportAction);
    if (!go || !mounted) return;
    final dir = await widget.files.workDir();
    final file = File('${dir.path}/Pagebloom-$_stamp.txt');
    try {
      await _run(() => widget.backup.exportText(file));
    } on Object {
      if (mounted) _snack(l10n.msgE07);
      return;
    }
    await widget.files.share(file, 'text/plain');
  }

  /// EVT-SCR17-05: MSG-W-07 and the typed word.
  Future<void> _deleteAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => const _DeleteAllDialog(),
    );
    if (ok != true || !mounted) return;
    await _run(widget.backup.deleteAll);
    widget.onRestart();
  }

  Future<bool> _confirm(String message, String action) async {
    final l10n = AppLocalizations.of(context);
    return await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(c).pop(false),
                child: Text(l10n.dialogCancel),
              ),
              FilledButton(
                key: BackupScreen.okKey,
                onPressed: () => Navigator.of(c).pop(true),
                child: Text(action),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<String?> _askPassword({required bool confirm}) => showDialog<String>(
    context: context,
    builder: (_) => _PasswordDialog(confirm: confirm),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final p = _progress;
    return PopScope(
      // Importing or deleting locks the app to this screen (5).
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.settingsBackup)),
        body: AbsorbPointer(
          absorbing: _busy,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              if (p != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: Row(
                    children: [
                      Expanded(child: LinearProgressIndicator(value: p)),
                      const SizedBox(width: 12),
                      Text(NumberFormat.percentPattern().format(p)),
                    ],
                  ),
                ),
              // ITEM-SCR17-01 and -04: what each backup covers (CR-002).
              GssSettingsGroup(
                title: l10n.backupGoogle,
                children: [GssSettingsCaption(l10n.backupGoogleOff)],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(
                  l10n.backupPhotosNote,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton(
                      key: BackupScreen.exportKey,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: _export,
                      child: Text(l10n.backupExport),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      key: BackupScreen.importKey,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: _import,
                      child: Text(l10n.backupImport),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                key: BackupScreen.textKey,
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                title: Text(l10n.backupExportText),
                subtitle: Text(l10n.backupExportTextSub),
                onTap: _exportText,
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: TextButton(
                    key: BackupScreen.deleteKey,
                    style: TextButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: _deleteAll,
                    child: Text(l10n.backupDeleteAll),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ITEM-SCR17-02 password dialog: ≥ 8 characters (MSG-V-02), and both fields
/// equal when exporting (MSG-V-03). Pops the password.
class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.confirm});
  final bool confirm;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _a = TextEditingController();
  final _b = TextEditingController();
  String? _errorA;
  String? _errorB;

  @override
  void dispose() {
    _a.dispose();
    _b.dispose();
    super.dispose();
  }

  void _submit() {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _errorA = _a.text.length < 8 ? l10n.msgV02 : null;
      _errorB = widget.confirm && _errorA == null && _a.text != _b.text
          ? l10n.msgV03
          : null;
    });
    if (_errorA == null && _errorB == null) Navigator.of(context).pop(_a.text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.confirm ? l10n.backupExport : l10n.backupImport),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: BackupScreen.passwordKey,
              controller: _a,
              obscureText: true,
              autofocus: true,
              enableSuggestions: false,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: l10n.backupPassword,
                errorText: _errorA,
              ),
            ),
            if (widget.confirm) ...[
              const SizedBox(height: 8),
              TextField(
                key: BackupScreen.confirmKey,
                controller: _b,
                obscureText: true,
                enableSuggestions: false,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: l10n.backupConfirm,
                  errorText: _errorB,
                ),
              ),
              const SizedBox(height: 12),
              Text(l10n.backupLostWarning),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.dialogCancel),
        ),
        FilledButton(
          key: BackupScreen.okKey,
          onPressed: _submit,
          child: Text(
            widget.confirm ? l10n.backupExportAction : l10n.backupImportAction,
          ),
        ),
      ],
    );
  }
}

/// MSG-W-07 with the typed word; Delete stays disabled until it matches.
class _DeleteAllDialog extends StatefulWidget {
  const _DeleteAllDialog();

  @override
  State<_DeleteAllDialog> createState() => _DeleteAllDialogState();
}

class _DeleteAllDialogState extends State<_DeleteAllDialog> {
  final _typed = TextEditingController();

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final ok = _typed.text.trim() == l10n.backupDeleteWord;
    return AlertDialog(
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.msgW07),
          const SizedBox(height: 12),
          TextField(
            key: BackupScreen.typeKey,
            controller: _typed,
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: TextCapitalization.characters,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(labelText: l10n.backupTypeDelete),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.dialogCancel),
        ),
        FilledButton(
          key: BackupScreen.okKey,
          style: FilledButton.styleFrom(
            backgroundColor: theme.colorScheme.error,
            foregroundColor: theme.colorScheme.onError,
          ),
          onPressed: ok ? () => Navigator.of(context).pop(true) : null,
          child: Text(l10n.backupDeleteAction),
        ),
      ],
    );
  }
}
