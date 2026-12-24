import 'package:flutter/material.dart';

/// Where a new page starts, as a share of its width.
const _shift = 0.08;

/// How screens open and close, on platforms without a transition of their own
/// that people know: the new page fades in while it moves a short way from
/// the end; closing is the reverse. With reduced motion Flutter shortens it
/// to a moment.
class FadeSlidePageTransitionsBuilder extends PageTransitionsBuilder {
  const FadeSlidePageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 250);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 200);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => FadeTransition(
    opacity: animation.drive(CurveTween(curve: Curves.easeOut)),
    child: SlideTransition(
      textDirection: Directionality.of(context),
      position: animation.drive(
        Tween(
          begin: const Offset(_shift, 0),
          end: Offset.zero,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
      ),
      child: child,
    ),
  );
}
