// © 2026 G-SS CO.,LTD
// STD-SCR-07 Unlock with a rewarded ad: value first (a real preview), then a
// user-started "Watch" and an optional quieter paid choice. No ad is ever
// started by the app on its own (RULE-06).
import 'package:material_ui/material_ui.dart';

class GssUnlockSheet extends StatefulWidget {
  const GssUnlockSheet({
    super.key,
    required this.preview,
    required this.title,
    required this.body,
    required this.watchLabel,
    required this.noAdMessage,
    required this.onWatch,
    this.altLabel,
    this.onAlt,
  });

  final Widget preview;
  final String title;
  final String body;
  final String watchLabel;

  /// Shown when no ad could be loaded or the reward was not earned.
  final String noAdMessage;

  /// Shows the rewarded ad; true only when the reward was earned.
  final Future<bool> Function() onWatch;

  /// Quieter paid choice ("Remove ads instead"); null hides it.
  final String? altLabel;
  final VoidCallback? onAlt;

  static const watchKey = ValueKey('gss.unlock.watch');
  static const altKey = ValueKey('gss.unlock.alt');
  static const messageKey = ValueKey('gss.unlock.message');

  @override
  State<GssUnlockSheet> createState() => _GssUnlockSheetState();
}

class _GssUnlockSheetState extends State<GssUnlockSheet> {
  bool _busy = false;
  bool _failed = false;

  Future<void> _watch() async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    final ok = await widget.onWatch();
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _failed = true; // the offer stays available
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title, style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            widget.preview,
            const SizedBox(height: 12),
            Text(widget.body, style: theme.textTheme.bodyMedium),
            if (_failed)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  widget.noAdMessage,
                  key: GssUnlockSheet.messageKey,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            const SizedBox(height: 16),
            FilledButton(
              key: GssUnlockSheet.watchKey,
              onPressed: _busy ? null : _watch,
              child: _busy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(widget.watchLabel),
            ),
            if (widget.altLabel != null && widget.onAlt != null)
              TextButton(
                key: GssUnlockSheet.altKey,
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: _busy
                    ? null
                    : () {
                        Navigator.of(context).pop(false);
                        widget.onAlt!();
                      },
                child: Text(widget.altLabel!),
              ),
          ],
        ),
      ),
    );
  }
}
