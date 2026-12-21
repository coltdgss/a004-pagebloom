// © 2026 G-SS CO.,LTD
import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/motion.dart';
import '../templates/themes.dart';
import 'particles.dart';
import 'space_scene.dart';

/// A004-CR-032 (A004-DEC-29): a Space behind a screen. Five layers, back to
/// front: the theme's sky (tinted by the time of day), its still scenery
/// (moved a little for depth), the moving particles, then the screen itself.
///
/// It only moves when it may: effects not Off, the system not asking for
/// fewer animations, no battery saver, the route on top (TickerMode), touched
/// in the last 20 s, and on the writing page not while the person types.
/// Otherwise it shows one still frame. Purely decorative: no semantics, no
/// hit testing of its own (a tap only nudges nearby particles).
class SpaceLayer extends StatefulWidget {
  const SpaceLayer({
    super.key,
    required this.theme,
    required this.child,
    this.quiet = false,
    this.preview = false,
  });

  final PagebloomTheme theme;
  final Widget child;

  /// The writing page: few particles, still while typing (CR-029 calm page).
  final bool quiet;

  /// A small live preview tile in the Spaces picker.
  final bool preview;

  /// Route name of the writing page (SCR-06), set where it is pushed.
  static const quietRoute = 'pagebloom.editor';

  static const idle = Duration(seconds: 20);
  static const typingHold = Duration(seconds: 3);
  static const frameGap = Duration(milliseconds: 33); // ≤30 frames a second

  @override
  State<SpaceLayer> createState() => SpaceLayerState();
}

class SpaceLayerState extends State<SpaceLayer>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final SpaceFrame _frame = SpaceFrame();
  late final _ticker = createTicker(_onTick);
  Duration _last = Duration.zero;
  Duration _lastPaint = Duration.zero;
  DateTime _touchedAt = DateTime.now();
  Offset _tiltTarget = Offset.zero;
  StreamSubscription<Offset>? _tiltSub;
  bool _reduced = false;

  /// For tests: whether the scene is moving now, and its frame.
  bool get moving => _ticker.isActive;
  @visibleForTesting
  SpaceFrame get frame => _frame;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _touchedAt = SpaceScene.clock();
    for (final n in _listenables) {
      n.addListener(_sync);
    }
  }

  List<Listenable> get _listenables => [
    SpaceScene.effects,
    SpaceScene.tilt,
    SpaceScene.saving,
    SpaceScene.typedAt,
    SpaceScene.mood,
    SpaceScene.adsShown,
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = Motion.reduced(context);
    _sync(rebuild: false);
  }

  @override
  void didUpdateWidget(SpaceLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.theme != widget.theme || oldWidget.quiet != widget.quiet) {
      _sync(rebuild: false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(SpaceScene.checkPower());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final n in _listenables) {
      n.removeListener(_sync);
    }
    _tiltSub?.cancel();
    _typingTimer?.cancel();
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  bool get _mayMove =>
      widget.theme.particles != ParticleKind.none &&
      SpaceScene.effects.value != SpaceEffects.off &&
      !_reduced &&
      !SpaceScene.saving.value &&
      SpaceScene.adsShown.value == 0 &&
      !_typing &&
      (widget.preview ||
          SpaceScene.clock().difference(_touchedAt) < SpaceLayer.idle);

  bool get _typing {
    if (!widget.quiet) return false;
    final at = SpaceScene.typedAt.value;
    return at != null &&
        SpaceScene.clock().difference(at) < SpaceLayer.typingHold;
  }

  Timer? _typingTimer;

  void _sync({bool rebuild = true}) {
    if (!mounted) return;
    final go = _mayMove;
    if (go && !_ticker.isActive) {
      _last = Duration.zero;
      _lastPaint = Duration.zero;
      _ticker.start();
    } else if (!go && _ticker.isActive) {
      _ticker.stop();
    }
    final wantTilt =
        go &&
        SpaceScene.tilt.value &&
        SpaceScene.effects.value == SpaceEffects.full &&
        !widget.preview;
    if (wantTilt && _tiltSub == null) {
      try {
        _tiltSub = SpaceScene.tiltPort.watch().listen(
          (o) => _tiltTarget = o,
          onError: (Object _) {},
        );
      } on Object {
        _tiltSub = null; // no sensor: depth follows scrolling only
      }
    } else if (!wantTilt && _tiltSub != null) {
      _tiltSub?.cancel();
      _tiltSub = null;
      _tiltTarget = Offset.zero;
    }
    // A typing pause ends by itself: look again once it is over.
    _typingTimer?.cancel();
    if (_typing) _typingTimer = Timer(SpaceLayer.typingHold, _sync);
    if (rebuild) setState(() {}); // count may change with effects or mood
  }

  void _onTick(Duration elapsed) {
    if (!_mayMove) {
      // Stop after this frame (idle or a pause began); not from inside the
      // ticker callback's own stack.
      scheduleMicrotask(_sync);
      return;
    }
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (elapsed - _lastPaint < SpaceLayer.frameGap) {
      _frame.t += dt * SpaceScene.pace;
      return;
    }
    _lastPaint = elapsed;
    _frame.t += dt * SpaceScene.pace;
    _frame.tilt = Offset.lerp(_frame.tilt, _tiltTarget, .15)!;
    _frame.impulses.removeWhere((i) => _frame.t - i.t > 1.2);
    _frame.tick();
  }

  void _touch(PointerDownEvent e) {
    _touchedAt = SpaceScene.clock();
    if (widget.quiet) SpaceScene.typedAt.value = _touchedAt;
    final box = context.findRenderObject() as RenderBox?;
    if (box != null && !widget.quiet) {
      _frame.impulses.add(Impulse(box.globalToLocal(e.position), _frame.t));
      if (_frame.impulses.length > 6) _frame.impulses.removeAt(0);
    }
    _sync();
  }

  bool _scrolled(ScrollUpdateNotification n) {
    if (n.metrics.axis == Axis.vertical) {
      _frame.scroll += n.scrollDelta ?? 0;
      _touchedAt = SpaceScene.clock();
      if (!_ticker.isActive) _sync();
    }
    return false;
  }

  int get _count {
    final e = SpaceScene.effects.value;
    final still = e == SpaceEffects.off || _reduced || SpaceScene.saving.value;
    final base = still
        ? (widget.quiet
              ? SpaceEffects.light.quietParticles
              : SpaceEffects.light.particles)
        : (widget.quiet ? e.quietParticles : e.particles);
    final n = widget.preview ? base * .5 : base * SpaceScene.fill;
    return math.max(widget.quiet ? 0 : 4, n.round());
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.theme;
    final full = SpaceScene.effects.value == SpaceEffects.full && !_reduced;
    final near = full && !widget.quiet && !widget.preview && _mayMove;
    Widget scenery = CustomPaint(painter: ThemeBackdropPainter(t));
    if (t.particles != ParticleKind.none) {
      scenery = Stack(
        fit: StackFit.expand,
        children: [
          scenery,
          CustomPaint(painter: _DayTintPainter(t, SpaceScene.clock().hour)),
        ],
      );
    }
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: widget.preview ? null : _touch,
      child: NotificationListener<ScrollUpdateNotification>(
        onNotification: _scrolled,
        child: Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              child: ExcludeSemantics(
                child: RepaintBoundary(
                  child: full && !widget.quiet
                      ? AnimatedBuilder(
                          animation: _frame,
                          builder: (_, child) => Transform.translate(
                            offset: _frame.tilt * -6,
                            child: Transform.scale(scale: 1.04, child: child),
                          ),
                          child: scenery,
                        )
                      : scenery,
                ),
              ),
            ),
            if (t.particles != ParticleKind.none)
              IgnorePointer(
                child: ExcludeSemantics(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      key: const ValueKey('space.particles'),
                      painter: SpaceParticlesPainter(
                        kind: t.particles,
                        colors: t.sparks,
                        count: _count,
                        frame: _frame,
                        depth: full,
                        near: near,
                      ),
                    ),
                  ),
                ),
              ),
            widget.child,
            // CR-034: a few big, blurred petals pass in front of the content.
            // Only Blossom Garden, Full effects, never on the writing page.
            if (t.particles == ParticleKind.petals && near)
              IgnorePointer(
                child: ExcludeSemantics(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      key: const ValueKey('space.particles.front'),
                      painter: SpaceParticlesPainter(
                        kind: t.particles,
                        colors: t.sparks,
                        count: _count,
                        frame: _frame,
                        near: true,
                        front: true,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Layer 1: the sky follows the day. Warm in the morning, golden in the
/// evening, deeper at night; only the top band, at most 10% strength, and
/// towards the background's own side, so text contrast holds.
class _DayTintPainter extends CustomPainter {
  _DayTintPainter(this.theme, this.hour);
  final PagebloomTheme theme;
  final int hour;

  Color? get _tint {
    final dark = theme.isDark;
    if (hour >= 6 && hour < 10) {
      return dark ? const Color(0xFF3A2350) : const Color(0xFFFFE2C2);
    }
    if (hour >= 17 && hour < 21) {
      return dark ? const Color(0xFF4A1F3A) : const Color(0xFFFFD0B5);
    }
    if (hour >= 21 || hour < 5) {
      return dark ? const Color(0xFF000010) : const Color(0xFFE6E0FF);
    }
    return null;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = _tint;
    if (c == null) return;
    final band = Rect.fromLTWH(0, 0, size.width, size.height * .35);
    canvas.drawRect(
      band,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c.withValues(alpha: .10), c.withValues(alpha: 0)],
        ).createShader(band),
    );
  }

  @override
  bool shouldRepaint(_DayTintPainter old) =>
      old.theme != theme || old.hour != hour;
}
