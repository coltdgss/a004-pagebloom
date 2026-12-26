// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

/// STD-SCR-02@1 Age check: a neutral birth-year wheel. No year is pre-selected (the
/// wheel opens on an empty slot placed among the years), so nobody is nudged; Continue stays disabled until a
/// year is picked. The caller stores only the age band, never the year.
///
/// Shared core screen: it holds no app copy. The app passes its own ARB strings.
class AgeCheckScreen extends StatefulWidget {
  const AgeCheckScreen({
    super.key,
    required this.title,
    required this.continueLabel,
    required this.onYearChosen,
    required this.now,
  });

  final String title;
  final String continueLabel;
  final ValueChanged<int> onYearChosen;
  final DateTime now;

  static const wheelKey = ValueKey('gss.age.wheel');
  static const continueKey = ValueKey('gss.age.continue');
  static const itemExtent = 48.0;

  /// Where the empty slot sits: after this many years (this year down to
  /// this year - 19). The wheel opens on it, so nobody starts 20 or more
  /// turns away from their year and nothing is pre-selected.
  static const blankAt = 20;

  @override
  State<AgeCheckScreen> createState() => _AgeCheckScreenState();
}

class _AgeCheckScreenState extends State<AgeCheckScreen> {
  /// Younger years are a short scroll up, older ones a short scroll down
  /// (Android check 13/12: the wheel used to open on this year).

  int _index = AgeCheckScreen.blankAt;
  bool _busy = false;
  late final _wheel = FixedExtentScrollController(
    initialItem: AgeCheckScreen.blankAt,
  );

  int get _years => 101; // current year back to current - 100 (SCR-02 ITEM-01)

  /// Year shown at wheel row [i]; null for the empty slot.
  int? _yearAt(int i) => i == AgeCheckScreen.blankAt
      ? null
      : widget.now.year - (i < AgeCheckScreen.blankAt ? i : i - 1);
  int? get _year => _yearAt(_index);

  @override
  void dispose() {
    _wheel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // 0.62: unselected years still read at about 4.5:1 (G-SS UX rule).
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.62);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: Semantics(
                  label: widget.title,
                  value: _year?.toString() ?? '',
                  // A tap on a year above or below rolls the wheel to it,
                  // as people expect from a picker (dragging still works).
                  child: LayoutBuilder(
                    builder: (context, box) => GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTapUp: (d) {
                        final steps =
                            ((d.localPosition.dy - box.maxHeight / 2) /
                                    AgeCheckScreen.itemExtent)
                                .round();
                        if (steps == 0) return;
                        final to = (_index + steps).clamp(0, _years);
                        _wheel.animateToItem(
                          to,
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOut,
                        );
                      },
                      child: ListWheelScrollView.useDelegate(
                        key: AgeCheckScreen.wheelKey,
                        controller: _wheel,
                        itemExtent: AgeCheckScreen.itemExtent,
                        diameterRatio: 1.6,
                        physics: const FixedExtentScrollPhysics(),
                        onSelectedItemChanged: (i) =>
                            setState(() => _index = i),
                        childDelegate: ListWheelChildBuilderDelegate(
                          childCount: _years + 1,
                          builder: (context, i) => Center(
                            child: Text(
                              _yearAt(i)?.toString() ?? '– – – –',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: i == _index
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color:
                                    i == AgeCheckScreen.blankAt || i != _index
                                    ? muted
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: AgeCheckScreen.continueKey,
                onPressed: _year == null || _busy
                    ? null
                    : () {
                        setState(() => _busy = true); // no double submit
                        widget.onYearChosen(_year!);
                      },
                child: Text(widget.continueLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
