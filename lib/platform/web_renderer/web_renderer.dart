import 'web_renderer_stub.dart'
    if (dart.library.js_interop) 'web_renderer_web.dart';

/// The two variants of the web build (docs/ARCHITECTURE.md#renderer).
enum WebBuild {
  /// dart2wasm + skwasm.
  wasm,

  /// dart2js + CanvasKit.
  javaScript,
}

/// Which web build runs, and the WebKit trial switch for the WebAssembly
/// build (#194).
///
/// Flutter's loader doesn't give WebKit (Safari, every browser on iOS) the
/// WebAssembly build by default. `web/flutter_bootstrap.js` opts it in while
/// the trial is on; the choice is kept in `localStorage`, under the key both
/// read ([storageKey]).
abstract interface class WebRenderer {
  /// The service for the current platform.
  factory WebRenderer() = PlatformWebRenderer;

  /// The `localStorage` key of the trial; `web/flutter_bootstrap.js` reads it.
  static const storageKey = 'yumdoor.state.renderer';

  /// The build that runs; `null` in native apps.
  WebBuild? get running;

  /// Whether the trial applies to this browser: a WebKit browser, where the
  /// loader chooses the JavaScript build unless the trial is on.
  bool get offersTrial;

  /// Whether the trial is on.
  bool get trialOn;

  /// Turns the trial on or off and reloads the page, so the loader chooses
  /// again.
  void setTrial({required bool on});
}
