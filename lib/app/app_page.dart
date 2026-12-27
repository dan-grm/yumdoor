import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../platform/browser_history/single_entry_history.dart';

/// Builds the page of a route from its screen, sliding in over the page below
/// and out again ([PageTransitionsTheme] of the theme).
///
/// Every route of the app needs it: with only a `builder`, go_router picks the
/// page by looking for a `MaterialApp` of `package:material_ui`. It doesn't
/// find the one of `package:flutter/material.dart` and falls back to pages
/// without any transition.
///
/// With [slides] false the page is there at once, for the start of the app and
/// the login.
GoRouterPageBuilder appPage(
  GoRouterWidgetBuilder builder, {
  bool slides = true,
}) =>
    (context, state) =>
        AppPage<void>.of(state, slides: slides, child: builder(context, state));

/// The page [appPage] builds.
class AppPage<T> extends MaterialPage<T> {
  const AppPage({
    required super.child,
    this.slides = true,
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
  });

  AppPage.of(GoRouterState state, {required super.child, this.slides = true})
    : super(
        key: state.pageKey,
        name: state.name ?? state.path,
        arguments: {...state.pathParameters, ...state.uri.queryParameters},
        restorationId: state.pageKey.value,
      );

  final bool slides;

  @override
  Route<T> createRoute(BuildContext context) => _AppPageRoute<T>(page: this);
}

class _AppPageRoute<T> extends PageRoute<T>
    with MaterialRouteTransitionMixin<T> {
  _AppPageRoute({required AppPage<T> page}) : super(settings: page);

  AppPage<T> get _page => settings as AppPage<T>;

  @override
  Widget buildContent(BuildContext context) => _page.child;

  @override
  bool get maintainState => _page.maintainState;

  @override
  bool get fullscreenDialog => _page.fullscreenDialog;

  @override
  Duration get transitionDuration =>
      _page.slides ? super.transitionDuration : Duration.zero;

  /// None after the browser's own swipe back, which has shown the page
  /// leaving already.
  @override
  Duration get reverseTransitionDuration =>
      _page.slides && !BrowserBack.wasAnimated
      ? super.reverseTransitionDuration
      : Duration.zero;

  @override
  String get debugLabel => '${super.debugLabel}(${_page.name})';
}

/// Opens [builder]'s page over the whole app, with the transition of the other
/// pages, for a step within a screen that has no location of its own.
/// Completes with what it is closed with.
Future<T?> pushAppPage<T>(BuildContext context, WidgetBuilder builder) =>
    Navigator.of(
      context,
      rootNavigator: true,
    ).push(_StepRoute<T>(builder: builder));

class _StepRoute<T> extends MaterialPageRoute<T> {
  _StepRoute({required super.builder});

  /// As for [AppPage].
  @override
  Duration get reverseTransitionDuration =>
      BrowserBack.wasAnimated ? Duration.zero : super.reverseTransitionDuration;
}

/// A [GoRouter] that opens a page once when it is tapped twice: until the page
/// is on the screen, where it takes the taps, pushing the same location again
/// does nothing and completes with `null`.
class AppRouter extends GoRouter {
  AppRouter({
    required List<RouteBase> routes,
    GoRouterRedirect? redirect,
    super.refreshListenable,
    super.initialLocation,
    super.observers,
  }) : super.routingConfig(
         routingConfig: ValueNotifier(
           RoutingConfig(routes: routes, redirect: redirect ?? (_, _) => null),
         ),
       );

  String? _opening;

  @override
  Future<T?> push<T extends Object?>(String location, {Object? extra}) {
    if (_opening == location) return Future.value();
    _opening = location;
    WidgetsBinding.instance.endOfFrame.then((_) => _opening = null);
    return super.push<T>(location, extra: extra);
  }
}
