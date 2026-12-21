// © 2026 G-SS CO.,LTD
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import '../../theme/glyphs.dart';
import '../../theme/motion.dart';
import '../voice/voice_ports.dart';
import 'dictation.dart';

/// CR-044 (ITEM-SCR06-40): the bar under the page while the person speaks.
/// Words of the current phrase show faded; each finished phrase goes into the
/// page through [onPhrase]. Done stops and keeps the words; Close drops the
/// unfinished phrase. Starts listening as soon as it opens.
class SpeakBar extends StatefulWidget {
  const SpeakBar({
    super.key,
    required this.port,
    required this.locale,
    required this.onPhrase,
    required this.onClose,
    this.mic,
  });

  final DictationPort port;
  final String locale;
  final ValueChanged<String> onPhrase;
  final VoidCallback onClose;

  /// For "Open settings" when the mic is denied.
  final MicPermissionPort? mic;

  static const doneKey = ValueKey('speak.done');
  static const closeKey = ValueKey('speak.close');
  static const retryKey = ValueKey('speak.retry');
  static const partialKey = ValueKey('speak.partial');

  @override
  State<SpeakBar> createState() => _SpeakBarState();
}

enum _Phase {
  starting,
  listening,
  stopping,
  ended,
  micDenied,
  unavailable,
  error,
}

class _SpeakBarState extends State<SpeakBar> with WidgetsBindingObserver {
  _Phase _phase = _Phase.starting;
  String _partial = '';
  double _level = 0;
  StreamSubscription<DictationEvent>? _sub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sub = widget.port.events.listen(_on);
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
    if (_phase == _Phase.listening || _phase == _Phase.stopping) {
      unawaited(widget.port.cancel());
    }
    super.dispose();
  }

  /// Leaving the app or a call ends listening and keeps finished words.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_phase == _Phase.listening && state != AppLifecycleState.resumed) {
      _done();
    }
  }

  Future<void> _start() async {
    setState(() {
      _phase = _Phase.starting;
      _partial = '';
    });
    final r = await widget.port.start(widget.locale);
    if (!mounted) return;
    setState(
      () => _phase = switch (r) {
        DictationStart.started => _Phase.listening,
        DictationStart.micDenied => _Phase.micDenied,
        DictationStart.unavailable => _Phase.unavailable,
      },
    );
  }

  void _on(DictationEvent e) {
    if (!mounted) return;
    switch (e) {
      case DictationPartial(:final text):
        setState(() => _partial = text);
      case DictationFinal(:final text):
        setState(() => _partial = '');
        widget.onPhrase(text);
      case DictationLevel(:final level):
        if (_phase == _Phase.listening) setState(() => _level = level);
      case DictationError():
        setState(() {
          _phase = _Phase.error;
          _partial = '';
          _level = 0;
        });
      case DictationEnd():
        if (_phase == _Phase.stopping) {
          _phase = _Phase.ended;
          widget.onClose();
        } else if (_phase == _Phase.listening) {
          setState(() => _phase = _Phase.error);
        }
    }
  }

  Future<void> _done() async {
    if (_phase != _Phase.listening) return widget.onClose();
    setState(() => _phase = _Phase.stopping);
    await widget.port.stop();
  }

  Future<void> _close() async {
    if (_phase == _Phase.listening || _phase == _Phase.stopping) {
      await widget.port.cancel();
    }
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final live = _phase == _Phase.listening || _phase == _Phase.stopping;
    final message = switch (_phase) {
      _Phase.micDenied => l10n.speakMicDenied,
      _Phase.unavailable => l10n.speakUnavailable,
      _Phase.error => l10n.speakError,
      _ => null,
    };
    final reduced = Motion.reduced(context);
    return Material(
      color: scheme.surfaceContainerHigh,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
          child: Row(
            children: [
              // The mic ring grows with the voice (static when motion is off).
              SizedBox.square(
                dimension: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedContainer(
                      duration: reduced
                          ? Duration.zero
                          : const Duration(milliseconds: 120),
                      width: 32 + (live && !reduced ? 16 * _level : 0),
                      height: 32 + (live && !reduced ? 16 * _level : 0),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: live
                            ? scheme.primary.withValues(alpha: .18)
                            : Colors.transparent,
                      ),
                    ),
                    GlyphIcon(GssGlyph.mic, filled: live, size: 22),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        message ??
                            (_partial.isEmpty ? l10n.speakListening : _partial),
                        key: SpeakBar.partialKey,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: message != null
                              ? scheme.onSurface
                              : scheme.onSurface.withValues(alpha: .55),
                          fontStyle: _partial.isEmpty || message != null
                              ? FontStyle.normal
                              : FontStyle.italic,
                        ),
                      ),
                    ),
                    if (message == null)
                      Text(
                        l10n.speakOnDevice,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (_phase == _Phase.micDenied && widget.mic != null)
                TextButton(
                  onPressed: widget.mic!.openSettings,
                  child: Text(l10n.voiceOpenSettings),
                )
              else if (_phase == _Phase.error)
                TextButton(
                  key: SpeakBar.retryKey,
                  onPressed: _start,
                  child: Text(l10n.speakRetry),
                )
              else if (live || _phase == _Phase.starting)
                FilledButton(
                  key: SpeakBar.doneKey,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(64, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: Brand.signature(16),
                    ),
                  ),
                  onPressed: _phase == _Phase.listening ? _done : null,
                  child: Text(l10n.speakStop),
                ),
              IconButton(
                key: SpeakBar.closeKey,
                tooltip: l10n.speakClose,
                onPressed: _close,
                icon: const GlyphIcon(GssGlyph.close),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
