import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'safe_area_insets.dart';

/// Reads CSS's `env(safe-area-inset-*)` from the padding of an invisible
/// element. They are only set where the page covers the whole screen, which
/// `web/safe_area.js` turns on for the installed app.
class PlatformSafeAreaInsets implements SafeAreaInsets {
  PlatformSafeAreaInsets() {
    _probe.setAttribute('aria-hidden', 'true');
    _probe.style.cssText =
        'position:fixed;top:0;left:0;width:0;height:0;visibility:hidden;'
        'pointer-events:none;box-sizing:content-box;'
        'padding:env(safe-area-inset-top,0px) env(safe-area-inset-right,0px) '
        'env(safe-area-inset-bottom,0px) env(safe-area-inset-left,0px)';
    web.document.body!.append(_probe);
    _current = _read();
    // Its size changes with the insets. Turning the phone upside down swaps
    // left and right, which only the window tells.
    _observer.observe(_probe, web.ResizeObserverOptions(box: 'border-box'));
    _resizes = web.EventStreamProviders.resizeEvent
        .forTarget(web.window)
        .listen((_) => _update());
  }

  final _probe = web.HTMLDivElement();
  final _changes = StreamController<EdgeInsetsValues>.broadcast();
  late final _observer = web.ResizeObserver(
    ((JSAny _, JSAny _) => _update()).toJS,
  );
  late final StreamSubscription<web.Event> _resizes;
  late EdgeInsetsValues _current;

  @override
  EdgeInsetsValues get current => _current;

  @override
  Stream<EdgeInsetsValues> get changes => _changes.stream;

  EdgeInsetsValues _read() {
    final style = web.window.getComputedStyle(_probe);
    double px(String value) =>
        double.tryParse(value.replaceFirst('px', '')) ?? 0;
    return (
      left: px(style.paddingLeft),
      top: px(style.paddingTop),
      right: px(style.paddingRight),
      bottom: px(style.paddingBottom),
    );
  }

  void _update() {
    final insets = _read();
    if (insets == _current || _changes.isClosed) return;
    _changes.add(_current = insets);
  }

  @override
  void dispose() {
    _observer.disconnect();
    unawaited(_resizes.cancel());
    unawaited(_changes.close());
    _probe.remove();
  }
}
