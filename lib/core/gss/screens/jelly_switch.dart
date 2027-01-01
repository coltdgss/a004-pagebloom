// © 2026 G-SS CO.,LTD
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

/// STD-SCR-04 switch (UI/UX KB `buttons/cong-tac-co-gian-nhu-thach`, motion 1):
/// the knob slides with a stiff spring and stretches sideways while pressed,
/// like jelly; the track colour fades between off and on. 52 x 32 dp inside
/// a 48 dp touch target. With reduced motion it jumps. Shared core widget:
/// no app copy; the row passes its label.
class GssJellySwitch extends StatefulWidget {
  const GssJellySwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;

  /// What the switch turns on, for screen readers.
  final String? label;

  @override
  State<GssJellySwitch> createState() => _GssJellySwitchState();
}

class _GssJellySwitchState extends State<GssJellySwitch> {
  bool _pressed = false;

  void _press(bool on) {
    if (widget.onChanged == null) return;
    setState(() => _pressed = on);
  }

  void _toggle() {
    final f = widget.onChanged;
    if (f == null) return;
    HapticFeedback.selectionClick();
    f(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final d = still ? Duration.zero : const Duration(milliseconds: 260);
    final enabled = widget.onChanged != null;
    final on = widget.value;
    final track = on ? s.primary : s.outline.withValues(alpha: .55);
    const w = 52.0, h = 32.0, knob = 24.0;
    final knobW = _pressed ? 32.0 : knob;
    return Semantics(
      toggled: on,
      enabled: enabled,
      label: widget.label,
      onTap: enabled ? _toggle : null,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _press(true),
        onTapUp: (_) => _press(false),
        onTapCancel: () => _press(false),
        onTap: _toggle,
        child: SizedBox(
          width: 60,
          height: 48,
          child: Center(
            child: Opacity(
              opacity: enabled ? 1 : .4,
              child: AnimatedContainer(
                duration: d,
                curve: Curves.easeOut,
                width: w,
                height: h,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: track,
                  borderRadius: BorderRadius.circular(h / 2),
                ),
                child: AnimatedAlign(
                  duration: d,
                  curve: Curves.easeOutBack,
                  alignment: on ? Alignment.centerRight : Alignment.centerLeft,
                  child: AnimatedContainer(
                    duration: still
                        ? Duration.zero
                        : const Duration(milliseconds: 140),
                    curve: Curves.easeOut,
                    width: knobW,
                    height: knob,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(knob / 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: .22),
                          blurRadius: 4,
                          offset: const Offset(0, 1.5),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
