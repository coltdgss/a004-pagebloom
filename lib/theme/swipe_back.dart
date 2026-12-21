// © 2026 G-SS CO.,LTD
// A004-CR-040: going back with a swipe, the way phones do it.
//  - EdgeSwipeBack: drag from the left edge of any screen that is not the
//    first one; the screen follows the finger and a back arrow grows. Let go
//    past a third of the width (or flick) to go back. It asks the route the
//    same way the system Back does (maybePop), so a page with unsaved words
//    still asks first and pen mode still ends first.
//  - TabSwipe: on the four main tabs a quick flick left or right moves to the
//    next or previous tab. Lists, rings and trays that scroll sideways keep
//    their own swipes (the deeper gesture wins).
// Motion level 1 (follows the finger), nothing moves on its own.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'glyphs.dart';
import 'motion.dart';

/// The plain page transition with the back swipe (Classic theme).
class SwipeBackTransitions extends PageTransitionsBuilder {
  const SwipeBackTransitions();
  static const _inner = FadeForwardsPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _inner.buildTransitions(
    route,
    context,
    animation,
    secondaryAnimation,
    EdgeSwipeBack(route: route, child: child),
  );
}

class EdgeSwipeBack extends StatefulWidget {
  const EdgeSwipeBack({super.key, required this.route, required this.child});
  final ModalRoute<dynamic> route;
  final Widget child;

  /// Width of the strip along the left edge where a back swipe starts.
  static const edge = 24.0;

  static const handleKey = ValueKey('swipe.back');

  @override
  State<EdgeSwipeBack> createState() => _EdgeSwipeBackState();
}

class _EdgeSwipeBackState extends State<EdgeSwipeBack>
    with SingleTickerProviderStateMixin {
  double _dx = 0;
  late final AnimationController _settle = AnimationController(
    vsync: this,
    duration: Motion.fold,
  )..addListener(() => setState(() => _dx = _from * (1 - _settle.value)));
  double _from = 0;

  @override
  void dispose() {
    _settle.dispose();
    super.dispose();
  }

  bool get _enabled => !widget.route.isFirst && widget.route.isCurrent;

  void _end(double width, double velocity) {
    final go = _dx > width / 3 || velocity > 700;
    _from = _dx;
    if (Motion.reduced(context)) {
      setState(() => _dx = 0);
    } else {
      _settle.forward(from: 0);
    }
    if (go) widget.route.navigator?.maybePop();
  }

  @override
  Widget build(BuildContext context) {
    if (!_enabled) return widget.child;
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final t = (_dx / (w / 3)).clamp(0.0, 1.0);
        final rtl = Directionality.of(context) == TextDirection.rtl;
        return Stack(
          children: [
            Transform.translate(
              offset: Offset((rtl ? -1 : 1) * _dx * .35, 0),
              child: widget.child,
            ),
            if (_dx > 0)
              Positioned(
                left: rtl ? null : 8 + math.min(_dx * .25, 40),
                right: rtl ? 8 + math.min(_dx * .25, 40) : null,
                top: box.maxHeight / 2 - 22,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: .4 + .6 * t,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        shape: BoxShape.circle,
                        boxShadow: const [
                          BoxShadow(blurRadius: 8, color: Color(0x33000000)),
                        ],
                      ),
                      child: Center(
                        child: Transform.scale(
                          scale: .8 + .2 * t,
                          child: GlyphIcon(
                            rtl ? GssGlyph.chevronRight : GssGlyph.chevronLeft,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              key: EdgeSwipeBack.handleKey,
              left: rtl ? null : 0,
              right: rtl ? 0 : null,
              top: 0,
              bottom: 0,
              width: EdgeSwipeBack.edge,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragStart: (_) => _settle.stop(),
                onHorizontalDragUpdate: (d) => setState(
                  () => _dx = math.max(0, _dx + (rtl ? -1 : 1) * d.delta.dx),
                ),
                onHorizontalDragEnd: (d) =>
                    _end(w, (rtl ? -1 : 1) * d.velocity.pixelsPerSecond.dx),
                onHorizontalDragCancel: () => _end(w, 0),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// A quick sideways flick anywhere on a main tab moves between tabs.
class TabSwipe extends StatelessWidget {
  const TabSwipe({
    super.key,
    required this.onNext,
    required this.onPrevious,
    required this.child,
  });
  final VoidCallback? onNext;
  final VoidCallback? onPrevious;
  final Widget child;

  /// Only a flick this fast changes the tab, so slow drags and taps never do.
  static const minVelocity = 600.0;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragEnd: (d) {
        final v = d.velocity.pixelsPerSecond;
        if (v.dx.abs() < minVelocity || v.dx.abs() < v.dy.abs() * 2) return;
        final towardStart = rtl ? v.dx < 0 : v.dx > 0;
        (towardStart ? onPrevious : onNext)?.call();
      },
      child: child,
    );
  }
}
