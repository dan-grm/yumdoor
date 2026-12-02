import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'web_renderer.dart';

/// Reads the running build from the compiler and the trial from
/// `localStorage`, as `web/flutter_bootstrap.js` does.
class PlatformWebRenderer implements WebRenderer {
  // Must match RENDERER_PENDING_KEY in web/flutter_bootstrap.js.
  static const _pendingKey = 'yumdoor.state.rendererPending';

  @override
  WebBuild get running => const bool.fromEnvironment('dart.tool.dart2wasm')
      ? WebBuild.wasm
      : WebBuild.javaScript;

  /// WebKit, as Flutter's loader detects it (`browser_environment.js`), with
  /// WasmGC (the loader skips the WebAssembly build without it, e.g. before
  /// Safari 18.2) and storage to keep the choice in.
  @override
  late final bool offersTrial =
      web.window.navigator.vendor == 'Apple Computer, Inc.' &&
      _supportsWasmGC() &&
      _storageWritable();

  /// The loader's WasmGC probe: a module that validates only with WasmGC.
  static bool _supportsWasmGC() {
    try {
      return _validate(
        Uint8List.fromList(const [
          0, 97, 115, 109, 1, 0, 0, 0, 1, 5, 1, 95, 1, 120, 0, //
        ]).toJS,
      );
    } catch (_) {
      return false;
    }
  }

  static bool _storageWritable() {
    try {
      const probe = 'yumdoor.state.rendererProbe';
      web.window.localStorage
        ..setItem(probe, '1')
        ..removeItem(probe);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  bool get trialOn {
    try {
      return web.window.localStorage.getItem(WebRenderer.storageKey) == 'wasm';
    } catch (_) {
      return false;
    }
  }

  @override
  void setTrial({required bool on}) {
    try {
      final storage = web.window.localStorage;
      storage.removeItem(_pendingKey);
      if (on) {
        storage.setItem(WebRenderer.storageKey, 'wasm');
      } else {
        storage.removeItem(WebRenderer.storageKey);
      }
    } catch (_) {
      // Storage blocked: nothing to switch.
      return;
    }
    web.window.location.reload();
  }
}

@JS('WebAssembly.validate')
external bool _validate(JSUint8Array bytes);
