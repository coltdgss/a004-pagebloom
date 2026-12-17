// © 2026 G-SS CO.,LTD
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../theme/glyphs.dart';
import 'voice_ports.dart';
import 'voice_service.dart';

/// "0:32" style clock for clips (digits only, no copy).
String clipClock(Duration d) {
  final s = d.inSeconds;
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

/// SCR-08 Voice recorder: an inline panel under the page (replaces the keyboard).
/// Hold to record; with TalkBack or switch access it becomes tap to start / stop.
/// Stops by itself at 3:00 and keeps the clip (RULE-10, AC FN02-02).
class VoicePanel extends StatefulWidget {
  const VoicePanel({
    super.key,
    required this.service,
    required this.onClip,
    required this.onClose,
  });

  final VoiceService service;
  final ValueChanged<VoiceClip> onClip;
  final VoidCallback onClose;

  static const recordKey = ValueKey('voice.record');
  static const closeKey = ValueKey('voice.close');
  static const timerKey = ValueKey('voice.timer');
  static const settingsKey = ValueKey('voice.openSettings');
  static const tick = Duration(milliseconds: 100);

  @override
  State<VoicePanel> createState() => _VoicePanelState();
}

class _VoicePanelState extends State<VoicePanel> with WidgetsBindingObserver {
  MicStatus? _mic;
  bool _recording = false;
  bool _starting = false;
  bool _stoppedOnce = false;
  Duration _elapsed = Duration.zero;
  double _level = 0;
  Timer? _ticker;
  StreamSubscription<double>? _levels;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.service.mic.status().then((s) {
      if (mounted) setState(() => _mic = s);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _levels?.cancel();
    if (_recording) _stop(); // closing mid-recording keeps the clip
    super.dispose();
  }

  /// What-if: a phone call or leaving the app stops and keeps the clip.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_recording &&
        (state == AppLifecycleState.paused ||
            state == AppLifecycleState.hidden ||
            state == AppLifecycleState.inactive)) {
      _stop();
    }
  }

  Future<void> _press() async {
    if (_recording || _starting) return;
    if (_mic != MicStatus.granted) {
      if (_mic == MicStatus.askable) {
        final s = await widget.service.mic.request();
        if (mounted) setState(() => _mic = s);
      }
      return; // a fresh press records once the mic is allowed
    }
    _starting = true;
    await widget.service.start();
    _starting = false;
    if (!mounted) return;
    setState(() {
      _recording = true;
      _elapsed = Duration.zero;
    });
    _levels = widget.service.recorder.levels().listen((l) {
      if (mounted) setState(() => _level = l);
    });
    _ticker = Timer.periodic(VoicePanel.tick, (_) {
      if (!mounted) return;
      setState(() => _elapsed += VoicePanel.tick);
      if (_elapsed >= VoiceService.maxLength) _stop(limit: true);
    });
  }

  Future<void> _release() async {
    if (_recording) await _stop();
  }

  Future<void> _stop({bool limit = false}) async {
    if (!_recording) return;
    _ticker?.cancel();
    unawaited(_levels?.cancel());
    _levels = null;
    final length = _elapsed;
    _recording = false;
    final messenger = mounted ? ScaffoldMessenger.maybeOf(context) : null;
    final l10n = mounted ? AppLocalizations.of(context) : null;
    if (mounted) {
      setState(() {
        _level = 0;
        _stoppedOnce = true;
      });
    }
    final clip = await widget.service.stop(length);
    if (clip != null) widget.onClip(clip);
    if (l10n == null) return;
    if (clip == null) {
      messenger?.showSnackBar(SnackBar(content: Text(l10n.msgI10)));
    } else if (limit) {
      messenger?.showSnackBar(SnackBar(content: Text(l10n.msgI01)));
    }
    if (mounted) setState(() => _elapsed = Duration.zero);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tapMode = MediaQuery.accessibleNavigationOf(context);
    final hint = tapMode ? l10n.voiceTap : l10n.voiceHold;
    final status = _recording
        ? l10n.voiceRecording
        : _stoppedOnce
        ? l10n.voiceStopped
        : hint;

    Widget body;
    if (_mic == MicStatus.denied) {
      // ITEM-SCR08-05 (AC FN02-03): explain; typing keeps working.
      body = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.msgI02, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton(
            key: VoicePanel.settingsKey,
            style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: widget.service.mic.openSettings,
            child: Text(l10n.voiceOpenSettings),
          ),
        ],
      );
    } else {
      final button = SizedBox.square(
        dimension: 72,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _recording
                ? theme.colorScheme.error
                : theme.colorScheme.primary,
          ),
          child: IconTheme(
            data: IconThemeData(
              color: _recording
                  ? theme.colorScheme.onError
                  : theme.colorScheme.onPrimary,
            ),
            child: Center(
              child: GlyphIcon(
                _recording && tapMode ? GssGlyph.stop : GssGlyph.mic,
                size: 32,
                filled: _recording,
              ),
            ),
          ),
        ),
      );
      body = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_mic == MicStatus.askable)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(l10n.msgI02, textAlign: TextAlign.center),
            ),
          _Meter(level: _level),
          const SizedBox(height: 4),
          Text(
            '${clipClock(_elapsed)} / ${clipClock(VoiceService.maxLength)}',
            key: VoicePanel.timerKey,
            style: theme.textTheme.titleMedium?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 8),
          Semantics(
            button: true,
            label: hint,
            toggled: tapMode ? _recording : null,
            excludeSemantics: true,
            child: tapMode
                ? GestureDetector(
                    key: VoicePanel.recordKey,
                    onTap: _recording ? _release : _press,
                    child: button,
                  )
                : Listener(
                    key: VoicePanel.recordKey,
                    onPointerDown: (_) => _press(),
                    onPointerUp: (_) => _release(),
                    onPointerCancel: (_) => _release(),
                    child: button,
                  ),
          ),
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(status, style: theme.textTheme.bodyMedium),
          ),
        ],
      );
    }

    return Material(
      color: theme.colorScheme.surfaceContainer,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 4, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  key: VoicePanel.closeKey,
                  tooltip: l10n.voiceClose,
                  onPressed: widget.onClose,
                  icon: const GlyphIcon(GssGlyph.chevronDown),
                ),
              ),
              if (_mic == null)
                const SizedBox(height: 120)
              else
                Padding(padding: const EdgeInsets.only(right: 12), child: body),
            ],
          ),
        ),
      ),
    );
  }
}

/// ITEM-SCR08-03: five bars that follow the input level.
class _Meter extends StatelessWidget {
  const _Meter({required this.level});
  final double level;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    const shape = [0.5, 0.8, 1.0, 0.8, 0.5];
    return ExcludeSemantics(
      child: SizedBox(
        height: 28,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            for (final f in shape)
              Container(
                width: 6,
                height: 4 + 24 * f * level,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// ITEM-SCR06-10 voice chip: play / stop, "0:32"; long-press removes it.
class VoiceChip extends StatelessWidget {
  const VoiceChip({
    super.key,
    required this.clip,
    required this.playing,
    required this.onPlay,
    required this.onRemove,
  });

  final VoiceClip clip;
  final bool playing;
  final VoidCallback onPlay;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final d = Duration(milliseconds: clip.durationMs);
    return Semantics(
      button: true,
      label: l10n.voiceChip(d.inSeconds),
      excludeSemantics: true,
      onLongPress: onRemove,
      child: ActionChip(
        avatar: GlyphIcon(playing ? GssGlyph.stop : GssGlyph.play, size: 18),
        label: Text(clipClock(d)),
        onPressed: onPlay,
        materialTapTargetSize: MaterialTapTargetSize.padded,
      ).withLongPress(onRemove),
    );
  }
}

extension on Widget {
  Widget withLongPress(VoidCallback onLongPress) =>
      GestureDetector(onLongPress: onLongPress, child: this);
}
