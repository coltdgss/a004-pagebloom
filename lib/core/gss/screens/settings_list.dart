// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import 'jelly_switch.dart';

/// STD-SCR-04@1 Settings building blocks: titled groups of rows at least 56 dp tall.
/// Shared core widgets: they hold no app copy and no app data; the app passes its
/// own ARB strings and handlers.
///
/// A004-CR-049 (Owner 22/12): a group can fold. Pass [expanded] and
/// [onExpand]: the header becomes a button with a chevron, the rows show only
/// while open, and a tap anywhere outside an open group asks to close it
/// (ignored while another route, such as a dialog, is on top).
class GssSettingsGroup extends StatefulWidget {
  const GssSettingsGroup({
    super.key,
    required this.title,
    required this.children,
    this.expanded,
    this.onExpand,
    this.headerKey,
  });

  final String title;
  final List<Widget> children;

  /// Null: a plain group that is always open.
  final bool? expanded;
  final ValueChanged<bool>? onExpand;
  final Key? headerKey;

  @override
  State<GssSettingsGroup> createState() => _GssSettingsGroupState();
}

class _GssSettingsGroupState extends State<GssSettingsGroup> {
  /// Only a tap on the header animates; rows that load later just appear.
  bool _folding = false;

  @override
  void didUpdateWidget(GssSettingsGroup old) {
    super.didUpdateWidget(old);
    if (old.expanded != widget.expanded) _folding = true;
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.title;
    final children = widget.children;
    final onExpand = widget.onExpand;
    final theme = Theme.of(context);
    final open = widget.expanded;
    if (open == null) {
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
    final s = theme.colorScheme;
    final still = MediaQuery.disableAnimationsOf(context);
    final d = Duration(milliseconds: still ? 0 : 200);
    final rows = open
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Divider(height: 1, color: s.outlineVariant),
              ...children,
            ],
          )
        : const SizedBox(width: double.infinity);
    final card = Card(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            header: true,
            expanded: open,
            child: InkWell(
              key: widget.headerKey,
              onTap: () => onExpand?.call(!open),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: open ? s.primary : s.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      ExcludeSemantics(
                        child: AnimatedRotation(
                          turns: open ? .25 : 0,
                          duration: d,
                          child: CustomPaint(
                            size: const Size.square(20),
                            painter: _Chevron(s.onSurfaceVariant),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_folding)
            AnimatedSize(
              duration: d,
              curve: Curves.easeOutCubic,
              onEnd: () {
                if (_folding && mounted) setState(() => _folding = false);
              },
              alignment: Alignment.topCenter,
              child: rows,
            )
          else
            rows,
        ],
      ),
    );
    // Always wrapped, so a fold keeps the same element and animates.
    return TapRegion(
      enabled: open,
      onTapOutside: (_) {
        if (ModalRoute.of(context)?.isCurrent ?? true) onExpand?.call(false);
      },
      child: card,
    );
  }
}

/// A right-pointing chevron on a 20 grid (turns down when open).
class _Chevron extends CustomPainter {
  _Chevron(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 20;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(8 * k, 5 * k)
        ..lineTo(13 * k, 10 * k)
        ..lineTo(8 * k, 15 * k),
      p,
    );
  }

  @override
  bool shouldRepaint(_Chevron old) => old.color != color;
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
    // The jelly switch is its own control; tapping the row elsewhere
    // toggles too, unless the row has its own action (e.g. pick a time).
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: ListTile(
        contentPadding: const EdgeInsets.only(left: 20, right: 10),
        title: titleText,
        subtitle: sub,
        onTap: onTap ?? (onChanged == null ? null : () => onChanged!(!value)),
        trailing: GssJellySwitch(
          value: value,
          onChanged: onChanged,
          label: title,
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
