// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

/// STD-SCR-04@1 Settings building blocks: titled groups of rows at least 56 dp tall.
/// Shared core widgets: they hold no app copy and no app data; the app passes its
/// own ARB strings and handlers.
class GssSettingsGroup extends StatelessWidget {
  const GssSettingsGroup({
    super.key,
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        ...children,
      ],
    );
  }
}

/// A tappable row: title, optional value on the right, optional trailing widget.
class GssSettingsRow extends StatelessWidget {
  const GssSettingsRow({
    super.key,
    required this.title,
    this.value,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        title: Text(title, style: theme.textTheme.bodyLarge),
        trailing:
            trailing ??
            (value == null
                ? null
                : Text(
                    value!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  )),
        onTap: onTap,
      ),
    );
  }
}

/// A switch row; the whole row toggles and screen readers hear the state.
class GssSwitchRow extends StatelessWidget {
  const GssSwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.onTap,
  });

  final String title;
  final bool value;
  final ValueChanged<bool>? onChanged;

  /// A second line, e.g. the reminder time.
  final String? subtitle;

  /// When set, tapping the row (outside the switch) runs this instead of
  /// toggling, e.g. to change the reminder time.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final titleText = Text(title, style: theme.textTheme.bodyLarge);
    final sub = subtitle == null
        ? null
        : Text(
            subtitle!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: onTap == null
          ? SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              title: titleText,
              subtitle: sub,
              value: value,
              onChanged: onChanged,
            )
          : ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              title: titleText,
              subtitle: sub,
              onTap: onTap,
              // The switch is a separate control: give it the row title so a
              // screen reader says what it turns on.
              trailing: Semantics(
                label: title,
                child: Switch(value: value, onChanged: onChanged),
              ),
            ),
    );
  }
}

/// A caption line, e.g. the build version at the end of Settings.
class GssSettingsCaption extends StatelessWidget {
  const GssSettingsCaption(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Text(
        text,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
