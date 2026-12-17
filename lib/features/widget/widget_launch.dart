// © 2026 G-SS CO.,LTD
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/gss/analytics.dart';
import '../../data/repos/settings_repository.dart';
import '../insights/feature_use.dart';
import '../insights/streak.dart';
import 'home_widget_sync.dart';

/// Refreshes the home-screen widget when the app starts, and turns a tap on
/// its + (EVT-SCR22-01) into a new page. The lock gate sits above this, so a
/// locked app asks for the PIN first (SCR-01).
class WidgetLaunchListener extends StatefulWidget {
  const WidgetLaunchListener({
    super.key,
    required this.sync,
    required this.settings,
    required this.analytics,
    required this.onNewPage,
    required this.child,
    this.clock = DateTime.now,
  });

  final HomeWidgetSync sync;
  final SettingsRepository settings;
  final GssAnalytics analytics;
  final VoidCallback onNewPage;
  final Widget child;
  final DateTime Function() clock;

  @override
  State<WidgetLaunchListener> createState() => _WidgetLaunchListenerState();
}

class _WidgetLaunchListenerState extends State<WidgetLaunchListener> {
  StreamSubscription<Uri?>? _clicks;

  @override
  void initState() {
    super.initState();
    unawaited(widget.sync.sync());
    _start();
  }

  Future<void> _start() async {
    try {
      _clicks = widget.sync.port.clicks.listen(_open);
      _open(await widget.sync.port.initialLaunch());
    } on Object {
      // No widget host on this platform.
    }
  }

  void _open(Uri? uri) {
    if (!HomeWidgetSync.isNewPage(uri) || !mounted) return;
    unawaited(
      logFeatureUseOncePerDay(
        widget.settings,
        widget.analytics,
        'A004-FN-11',
        localDateKey(widget.clock()),
      ),
    );
    widget.onNewPage();
  }

  @override
  void dispose() {
    unawaited(_clicks?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
