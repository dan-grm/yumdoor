import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'barrier_observer.g.dart';

/// Watches the root navigator for sheets and dialogs, to dim what lies outside
/// the app's own surface the way their barriers dim the app
/// (`PageBackgroundSync`). Notifies on every step of their fades.
///
/// Only sees what opens over the whole app, as all sheets (`showAppSheet`) and
/// dialogs do.
class BarrierObserver extends NavigatorObserver with ChangeNotifier {
  /// The routes from bottom to top, also those still animating out.
  final _routes = <ModalRoute<Object?>>[];

  /// [color] under the barriers that are open now.
  Color dim(Color color) {
    var result = color;
    for (final route in _routes) {
      if (route.opaque) {
        // A page opened from a sheet covers its barrier once it is there.
        if (route.animation?.isCompleted ?? true) result = color;
        continue;
      }
      final barrier = route.barrierColor;
      if (barrier == null) continue;
      // As ModalRoute.buildModalBarrier draws it.
      final shown = route.barrierCurve.transform(route.animation?.value ?? 1);
      result = Color.alphaBlend(
        barrier.withValues(alpha: barrier.a * shown),
        result,
      );
    }
    return result;
  }

  void _add(Route<Object?>? route, {Route<Object?>? above}) {
    if (route is! ModalRoute<Object?>) return;
    // go_router also reports the routes of the tabs' navigators.
    if (!identical(route.navigator, navigator)) return;
    final index = _routes.indexWhere((other) => identical(other, above));
    _routes.insert(index < 0 ? _routes.length : index + 1, route);
    route.animation?.addListener(notifyListeners);
    notifyListeners();
  }

  void _remove(Route<Object?>? route) {
    if (!_routes.remove(route)) return;
    (route! as ModalRoute<Object?>).animation?.removeListener(notifyListeners);
    notifyListeners();
  }

  @override
  void didPush(Route<Object?> route, Route<Object?>? previousRoute) =>
      _add(route, above: previousRoute);

  @override
  void didPop(Route<Object?> route, Route<Object?>? previousRoute) {
    final animation = route is ModalRoute<Object?> ? route.animation : null;
    if (animation == null || animation.isDismissed) return _remove(route);
    // It fades out first.
    void ended(AnimationStatus status) {
      if (!status.isDismissed) return;
      animation.removeStatusListener(ended);
      _remove(route);
    }

    animation.addStatusListener(ended);
  }

  @override
  void didRemove(Route<Object?> route, Route<Object?>? previousRoute) =>
      _remove(route);

  @override
  void didReplace({Route<Object?>? newRoute, Route<Object?>? oldRoute}) {
    _add(newRoute, above: oldRoute);
    _remove(oldRoute);
  }
}

@Riverpod(keepAlive: true)
BarrierObserver barrierObserver(Ref ref) {
  final observer = BarrierObserver();
  ref.onDispose(observer.dispose);
  return observer;
}
