{{flutter_js}}
{{flutter_build_config}}

// Renderer (docs/ARCHITECTURE.md#renderer). The build has two variants:
// dart2wasm + skwasm and dart2js + CanvasKit. Flutter's loader picks skwasm
// only where the browser has WasmGC and its engine is allowed (by default
// Blink only), and CanvasKit everywhere else, Safari included. There is no
// way to choose: WebKit caps canvas rendering at 60 fps (30 in Low Power
// Mode), so skwasm brings nothing there (#197).
//
// A WebKit trial (#194) stored its choice in localStorage. Remove what it left
// on devices that took part, so they are back to the default. Can go once
// those devices have started the app a few times.
try {
  window.localStorage.removeItem('yumdoor.state.renderer');
  window.localStorage.removeItem('yumdoor.state.rendererPending');
} catch (error) {
  // Storage blocked: nothing was stored.
}

// No serviceWorkerSettings: Flutter's own service worker is deprecated. We
// register web/service_worker.js instead; the relative URL resolves against
// <base href>, so its scope is the base path.
// Passing `preferWebParagraph` or `enableWimp` would need canvaskit/ files that
// tool/finish_web_build.dart removes.
_flutter.loader.load({
  config: {
    // Multi-threaded skwasm needs cross-origin isolation (COOP + COEP), which
    // we don't send (docs/ARCHITECTURE.md#renderer); without the flag the
    // loader warns about it on every start.
    suppressMultithreadingWarning: true,
  },
});

if ('serviceWorker' in navigator) {
  navigator.serviceWorker.register('service_worker.js').catch((error) => {
    console.warn('Service worker registration failed:', error);
  });
  // Files loaded before the worker was in control (the first visit), e.g. the
  // build and the renderer this browser uses, are handed to it for offline
  // start. Again when a new worker (a new deploy) takes over: it starts with a
  // new cache, and the old worker's is deleted.
  const reportLoaded = async () => {
    const registration = await navigator.serviceWorker.ready;
    registration.active?.postMessage({
      type: 'loaded',
      urls: performance.getEntriesByType('resource').map((entry) => entry.name),
    });
  };
  window.addEventListener(
    'flutter-first-frame',
    () => {
      reportLoaded();
      navigator.serviceWorker.addEventListener('controllerchange', reportLoaded);
    },
    { once: true }
  );
}
