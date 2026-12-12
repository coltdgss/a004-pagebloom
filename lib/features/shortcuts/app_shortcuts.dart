// © 2026 G-SS CO.,LTD
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:quick_actions/quick_actions.dart';

import '../../core/gss/analytics.dart';
import '../../data/repos/settings_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../insights/feature_use.dart';
import '../insights/streak.dart';

/// FN-24 launcher shortcuts (CR-013, IF-SHORTCUTS).
enum AppShortcut {
  write('pagebloom.write'),
  voice('pagebloom.voice');

  const AppShortcut(this.type);
  final String type;

  static AppShortcut? fromType(String? t) {
    for (final s in values) {
      if (s.type == t) return s;
    }
    return null;
  }
}

/// Platform side of IF-SHORTCUTS, so tests can fake it.
abstract class ShortcutPort {
  /// Registers [onLaunch]; the plugin replays a cold-start shortcut once.
  Future<void> initialize(void Function(String type) onLaunch);
  Future<void> setItems(List<({String type, String title})> items);
}

class SystemShortcuts implements ShortcutPort {
  final _qa = const QuickActions();

  @override
  Future<void> initialize(void Function(String type) onLaunch) =>
      _qa.initialize(onLaunch);

  @override
  Future<void> setItems(List<({String type, String title})> items) =>
      _qa.setShortcutItems([
        for (final i in items)
          ShortcutItem(type: i.type, localizedTitle: i.title),
      ]);
}

/// Sets the shortcut labels from ARB and turns a shortcut tap into a new page
/// (Voice note opens the recorder). It sits under the lock gate, so a locked
/// app asks for the PIN first (AC FN24-01).
class ShortcutListener extends StatefulWidget {
  const ShortcutListener({
    super.key,
    required this.port,
    required this.settings,
    required this.analytics,
    required this.onShortcut,
    required this.child,
    this.clock = DateTime.now,
  });

  final ShortcutPort port;
  final SettingsRepository settings;
  final GssAnalytics analytics;
  final void Function(AppShortcut shortcut) onShortcut;
  final Widget child;
  final DateTime Function() clock;

  @override
  State<ShortcutListener> createState() => _ShortcutListenerState();
}

class _ShortcutListenerState extends State<ShortcutListener> {
  bool _labelsSet = false;

  @override
  void initState() {
    super.initState();
    unawaited(_init());
  }

  Future<void> _init() async {
    try {
      await widget.port.initialize(_open);
    } on Object {
      // No launcher shortcuts on this platform.
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_labelsSet) return;
    _labelsSet = true;
    final l10n = AppLocalizations.of(context);
    unawaited(
      widget.port
          .setItems([
            (type: AppShortcut.write.type, title: l10n.shortcutWrite),
            (type: AppShortcut.voice.type, title: l10n.shortcutVoice),
          ])
          .catchError((Object _) {}),
    );
  }

  void _open(String type) {
    final s = AppShortcut.fromType(type);
    if (s == null || !mounted) return;
    unawaited(
      logFeatureUseOncePerDay(
        widget.settings,
        widget.analytics,
        'FN-24',
        localDateKey(widget.clock()),
      ),
    );
    widget.onShortcut(s);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
