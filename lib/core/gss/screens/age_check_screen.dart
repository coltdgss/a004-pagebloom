// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

/// STD-SCR-02@1 Age check: a neutral birth-year wheel. No year is pre-selected (the
/// wheel starts on an empty slot), so nobody is nudged; Continue stays disabled until a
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

  @override
  State<AgeCheckScreen> createState() => _AgeCheckScreenState();
}

class _AgeCheckScreenState extends State<AgeCheckScreen> {
  /// Index 0 is the empty slot; index i (>= 1) is year now.year - (i - 1).
  int _index = 0;
  bool _busy = false;

  int get _years => 101; // current year back to current - 100 (SCR-02 ITEM-01)
  int? get _year => _index == 0 ? null : widget.now.year - (_index - 1);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.45);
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
                  child: ListWheelScrollView.useDelegate(
                    key: AgeCheckScreen.wheelKey,
                    itemExtent: AgeCheckScreen.itemExtent,
                    diameterRatio: 1.6,
                    physics: const FixedExtentScrollPhysics(),
                    onSelectedItemChanged: (i) => setState(() => _index = i),
                    childDelegate: ListWheelChildBuilderDelegate(
                      childCount: _years + 1,
                      builder: (context, i) => Center(
                        child: Text(
                          i == 0 ? '– – – –' : '${widget.now.year - (i - 1)}',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: i == _index
                                ? FontWeight.w800
                                : FontWeight.w500,
                            color: i == 0 || i != _index ? muted : null,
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
