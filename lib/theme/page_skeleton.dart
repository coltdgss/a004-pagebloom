// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import 'brand.dart';
import 'motion.dart';

/// A004-CR-048 rev 3 (UI pick P-1IQY, KB `states/khung-xuong-khi-tai`):
/// while pages load, grey shapes in the layout of a page card (mood dot,
/// title, a short line, a photo) with a soft light sweeping across. The
/// sweep runs a few times then rests, and never runs with reduced motion,
/// so nothing moves for long (motion level 2, never next to an ad: the
/// History ad only appears once rows are loaded).
class PageSkeleton extends StatefulWidget {
  const PageSkeleton({
    super.key,
    this.count = 3,
    this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 0),
  });

  final int count;
  final EdgeInsetsGeometry padding;

  @override
  State<PageSkeleton> createState() => _PageSkeletonState();
}

class _PageSkeletonState extends State<PageSkeleton>
    with SingleTickerProviderStateMixin {
  late final _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduced(context)) {
      _sweep.stop();
    } else if (!_sweep.isAnimating && _sweep.value == 0) {
      _sweep.repeat(count: 5);
    }
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final base = s.surfaceContainerHigh;
    final light = Color.lerp(base, s.surface, .7)!;
    Widget bone(double w, double h, {double r = 6}) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: base,
        borderRadius: BorderRadius.circular(r),
      ),
    );
    final card = Container(
      height: 88,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: s.surfaceContainerLow,
        borderRadius: Brand.signature(16),
      ),
      child: Row(
        children: [
          bone(40, 40, r: 20),
          const SizedBox(width: 12),
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) => Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  bone(c.maxWidth * .75, 12),
                  const SizedBox(height: 10),
                  bone(c.maxWidth * .35, 10),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          bone(52, 52, r: 10),
        ],
      ),
    );
    return ExcludeSemantics(
      child: Padding(
        padding: widget.padding,
        child: AnimatedBuilder(
          animation: _sweep,
          builder: (context, child) => ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (r) {
              final t = _sweep.isAnimating ? _sweep.value : -1.0;
              return LinearGradient(
                begin: Alignment(-1.6 + 3.2 * t, -.3),
                end: Alignment(-.6 + 3.2 * t, .3),
                colors: [base.withAlpha(0), light, base.withAlpha(0)],
              ).createShader(r);
            },
            child: child,
          ),
          child: Column(
            children: [for (var i = 0; i < widget.count; i++) card],
          ),
        ),
      ),
    );
  }
}

/// Content that fades and rises in, row by row, once it has loaded.
class RevealIn extends StatelessWidget {
  const RevealIn({super.key, required this.index, required this.child});
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (index > 7 || Motion.reduced(context)) return child;
    final total = 260 + index * 70;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(index * 70 / total, 1, curve: Motion.enter),
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 8 * (1 - t)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
