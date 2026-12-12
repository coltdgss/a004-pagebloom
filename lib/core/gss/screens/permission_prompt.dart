// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

/// STD-SCR-11@1 permission pre-prompt: explains before the system asks (RULE-09).
/// Allow and Not now have equal weight (no dark pattern). Pops true for Allow.
/// Shared core screen: it holds no app copy; the app passes its ARB strings.
class GssPermissionPrompt extends StatelessWidget {
  const GssPermissionPrompt({
    super.key,
    required this.title,
    required this.body,
    required this.allowLabel,
    required this.notNowLabel,
  });

  final String title;
  final String body;
  final String allowLabel;
  final String notNowLabel;

  static const allowKey = ValueKey('gss.permission.allow');
  static const notNowKey = ValueKey('gss.permission.notNow');

  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String body,
    required String allowLabel,
    required String notNowLabel,
  }) async =>
      await showModalBottomSheet<bool>(
        context: context,
        showDragHandle: true,
        builder: (_) => GssPermissionPrompt(
          title: title,
          body: body,
          allowLabel: allowLabel,
          notNowLabel: notNowLabel,
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(body, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: notNowKey,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text(notNowLabel),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    key: allowKey,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: () => Navigator.of(context).pop(true),
                    child: Text(allowLabel),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
