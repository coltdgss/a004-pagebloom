// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import 'space_scene.dart';

/// Wraps an ad slot so the Space behind it holds still while the ad is on the
/// visible tab (A004-CR-034). An ad on a tab that is kept alive but hidden
/// (TickerMode off in AppShell) does not count.
class AdCalm extends StatefulWidget {
  const AdCalm({super.key, required this.builder});

  /// Builds the slot; call the given callback when its ad shows or goes.
  final Widget Function(ValueChanged<bool> onVisible) builder;

  @override
  State<AdCalm> createState() => _AdCalmState();
}

class _AdCalmState extends State<AdCalm> {
  bool _shown = false;
  bool _active = true;
  bool _counted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _active = TickerMode.valuesOf(context).enabled;
    _apply();
  }

  void _visible(bool on) {
    _shown = on;
    _apply();
  }

  void _apply() {
    final want = _shown && _active && mounted;
    if (want == _counted) return;
    _counted = want;
    SpaceScene.adVisible(want);
  }

  @override
  void dispose() {
    if (_counted) SpaceScene.adVisible(false);
    _counted = false;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_visible);
}
