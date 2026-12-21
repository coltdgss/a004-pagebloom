// © 2026 G-SS CO.,LTD
// A004-CR-035 wave 2: opening a page in the Notebook style turns a sheet
// (diary3d/lat-trang-cong-co-bong-do, rebuilt for touch: one turn on open,
// motion level 2, 420 ms, none with reduced motion). The sheet bends on its
// left hinge and its shadow sweeps across the page underneath.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/motion.dart';
import '../../theme/swipe_back.dart';

class PageTurnRoute<T> extends PageRouteBuilder<T> {
  PageTurnRoute({required WidgetBuilder builder, super.settings})
    : super(
        transitionDuration: Motion.count,
        reverseTransitionDuration: Motion.fold,
        pageBuilder: (context, _, _) => builder(context),
        transitionsBuilder: (context, anim, _, page) {
          // CR-040: the left-edge back swipe works here too.
          final child = EdgeSwipeBack(
            route: ModalRoute.of(context)!,
            child: page,
          );
          if (Motion.reduced(context)) return child;
          return AnimatedBuilder(
            animation: anim,
            child: child,
            builder: (context, child) {
              final t = Curves.easeOutCubic.transform(anim.value);
              final angle = (1 - t) * math.pi / 2.2;
              return Stack(
                fit: StackFit.expand,
                children: [
                  Transform(
                    alignment: Alignment.centerLeft,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, .0012)
                      ..rotateY(angle),
                    child: child,
                  ),
                  // The sheet's shadow on the page below, fading as it lands.
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.black.withValues(alpha: .28 * (1 - t)),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      );
}
