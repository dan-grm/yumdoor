import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'design.dart';

/// Width of the shadow at the edge of a moving page.
const _edge = 12.0;

/// How screens open and close: the new page slides in from the end of the
/// screen over the one below, which stays still; closing slides it out again.
/// With reduced motion Flutter shortens it to a moment.
class SlidePageTransitionsBuilder extends PageTransitionsBuilder {
  const SlidePageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 300);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 250);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _Slide(animation: animation, child: child);
}

/// The transitions of the theme. On the web every platform slides the same
/// way: the browser on iOS has its own swipe back, and Flutter's would move
/// the page a second time. The native app on Apple devices keeps the system's
/// slide with that swipe.
const pageTransitions = PageTransitionsTheme(
  builders: {
    TargetPlatform.iOS: kIsWeb
        ? SlidePageTransitionsBuilder()
        : CupertinoPageTransitionsBuilder(),
    TargetPlatform.macOS: kIsWeb
        ? SlidePageTransitionsBuilder()
        : CupertinoPageTransitionsBuilder(),
    TargetPlatform.android: SlidePageTransitionsBuilder(),
    TargetPlatform.windows: SlidePageTransitionsBuilder(),
    TargetPlatform.linux: SlidePageTransitionsBuilder(),
  },
);

class _Slide extends StatefulWidget {
  const _Slide({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  State<_Slide> createState() => _SlideState();
}

class _SlideState extends State<_Slide> {
  late CurvedAnimation _curve = _curved();

  CurvedAnimation _curved() => CurvedAnimation(
    parent: widget.animation,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  @override
  void didUpdateWidget(_Slide oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation != widget.animation) {
      _curve.dispose();
      _curve = _curved();
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return SlideTransition(
      textDirection: Directionality.of(context),
      position: _curve.drive(
        Tween(begin: const Offset(1, 0), end: Offset.zero),
      ),
      child: Stack(
        fit: StackFit.passthrough,
        clipBehavior: Clip.none,
        children: [
          // Outside the page, so it only shows while the page moves. Pages
          // have the same background; this tells them apart.
          PositionedDirectional(
            start: -_edge,
            top: 0,
            bottom: 0,
            width: _edge,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.centerStart,
                  end: AlignmentDirectional.centerEnd,
                  colors: [t.line.withValues(alpha: 0), t.line],
                ),
              ),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}
