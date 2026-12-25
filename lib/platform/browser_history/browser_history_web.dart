import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui' as ui;
import 'dart:ui_web' as ui_web;

import 'package:web/web.dart' as web;

import 'browser_history.dart';
import 'tapped_entry.dart';

/// `window.history`, with Flutter's single-entry history in it.
///
/// In single-entry mode the engine keeps two entries: an "origin" entry and
/// the app's entry above it. By the time the app is asked to leave, the
/// browser's back has landed on the origin entry and the engine has put the
/// app's entry back on top, dropping any forward entries. So the app's entry
/// is the last one, and the page before the app is two back, or more with the
/// entries of [TappedEntry].
class PlatformBrowserHistory implements BrowserHistory {
  PlatformBrowserHistory() {
    // Capturing, so it runs before the engine hands the back to the app.
    web.window.addEventListener(
      'popstate',
      ((web.Event event) {
        // Not in every browser yet.
        final animated = event.getProperty('hasUAVisualTransition'.toJS);
        _backWasAnimated = animated.dartify() == true;
      }).toJS,
      true.toJS,
    );
    // Every browser on iOS is Safari inside, and says so here. The others
    // don't skip entries once the page has been tapped.
    if (web.window.navigator.vendor.startsWith('Apple')) _keepTappedEntry();
  }

  void _keepTappedEntry() {
    final strategy = _TappedEntryStrategy(ui_web.urlStrategy!);
    final entry = _entry = strategy.entry
      ..started(strategy.getState(), strategy.getPath());
    ui_web.urlStrategy = strategy;
    // Capturing, so the entry is there before the tap changes the location.
    final onTap = ((web.Event _) => entry.tapped()).toJS;
    for (final type in ['pointerup', 'touchend', 'click', 'keydown']) {
      web.window.addEventListener(type, onTap, true.toJS);
    }
    web.window.addEventListener(
      'pageshow',
      ((web.PageTransitionEvent event) {
        if (!event.persisted) return;
        entry.started(
          strategy.getState(),
          strategy.getPath(),
          shownAgain: true,
        );
      }).toJS,
    );
  }

  /// `null` in browsers that don't need it.
  TappedEntry? _entry;

  var _backWasAnimated = false;

  @override
  bool get backWasAnimated => _backWasAnimated;

  @override
  bool get supported => true;

  @override
  void leaveApp() {
    final history = web.window.history;
    // An earlier load of the app in the same tab (a typed URL) also counts
    // as the page before; back from its first screen leads on from there.
    final by = _entry?.leaveBy ?? 2;
    if (history.length > by) history.go(-by);
  }
}

/// The engine's way to the browser's history, with [entry] in between.
class _TappedEntryStrategy implements ui_web.UrlStrategy {
  _TappedEntryStrategy(this._inner);

  final ui_web.UrlStrategy _inner;

  late final entry = TappedEntry(
    push: _inner.pushState,
    replace: _inner.replaceState,
    tapped: _userActivation,
  );

  /// Older versions of Safari don't have it.
  static bool? _userActivation() {
    final activation = web.window.navigator.getProperty<web.UserActivation?>(
      'userActivation'.toJS,
    );
    return activation?.isActive;
  }

  @override
  ui.VoidCallback addPopStateListener(ui_web.PopStateListener fn) =>
      _inner.addPopStateListener((state) {
        entry.arrived(state);
        fn(state);
      });

  @override
  String getPath() => _inner.getPath();

  @override
  Object? getState() => _inner.getState();

  @override
  String prepareExternalUrl(String internalUrl) =>
      _inner.prepareExternalUrl(internalUrl);

  @override
  void pushState(Object? state, String title, String url) =>
      entry.push(state, title, url);

  @override
  void replaceState(Object? state, String title, String url) =>
      entry.replace(state, title, url);

  @override
  Future<void> go(int count) => _inner.go(count);
}
