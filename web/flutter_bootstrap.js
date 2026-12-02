{{flutter_js}}
{{flutter_build_config}}

// Renderer (docs/ARCHITECTURE.md#renderer). The build has two variants:
// dart2wasm + skwasm and dart2js + CanvasKit. Flutter's loader picks skwasm
// only where the browser has WasmGC and its engine is allowed (by default
// Blink only), and CanvasKit everywhere else.
//
// WebKit (Safari, and every browser on iOS) is not allowed by default in
// Flutter 3.47. A trial (#194) opts this browser in: `?renderer=wasm` or the
// switch in the settings turns it on, `?renderer=default` or the switch turns
// it off. The choice is kept in localStorage (lib/platform/web_renderer/).
//
// If two opted-in starts in a row never draw their first frame (skwasm fails
// on this browser), the next one drops the opt-in, so the app can't stay
// blank. One start is not enough: the app may just have been closed early.
// Offline the opt-in is kept: the other variant may not be cached.
const RENDERER_PARAM = 'renderer';
// Must match WebRenderer.storageKey and _pendingKey in lib/platform/web_renderer/.
const RENDERER_KEY = 'yumdoor.state.renderer';
const RENDERER_PENDING_KEY = 'yumdoor.state.rendererPending';

function readRendererParam() {
  try {
    const url = new URL(window.location.href);
    const choice = url.searchParams.get(RENDERER_PARAM);
    if (choice !== null) {
      // Drop the switch from the address, so it isn't bookmarked or shared.
      // Only this pair is removed; the rest of the query stays as it was.
      const search = url.search
        .slice(1)
        .split('&')
        .filter((pair) => pair.split('=')[0] !== RENDERER_PARAM)
        .join('&');
      url.search = search;
      window.history.replaceState(window.history.state, '', url.href);
    }
    return choice;
  } catch (error) {
    return null;
  }
}

function webKitWasmOptIn() {
  let choice = readRendererParam();
  try {
    const storage = window.localStorage;
    if (choice === 'wasm') {
      storage.setItem(RENDERER_KEY, 'wasm');
      storage.removeItem(RENDERER_PENDING_KEY);
    } else if (choice === 'default') {
      storage.removeItem(RENDERER_KEY);
    } else if (storage.getItem(RENDERER_KEY) === 'wasm') {
      const failedStarts = Number(storage.getItem(RENDERER_PENDING_KEY)) || 0;
      if (failedStarts >= 2 && navigator.onLine) {
        console.warn('Yumdoor: the last starts with ?renderer=wasm did not draw; back to the default renderer.');
        storage.removeItem(RENDERER_KEY);
        storage.removeItem(RENDERER_PENDING_KEY);
        return false;
      }
      choice = 'wasm';
    }
    if (choice === 'wasm') {
      // Counts the starts since the last first frame; cleared when one draws.
      const failedStarts = Number(storage.getItem(RENDERER_PENDING_KEY)) || 0;
      storage.setItem(RENDERER_PENDING_KEY, String(failedStarts + 1));
    } else {
      storage.removeItem(RENDERER_PENDING_KEY);
    }
  } catch (error) {
    // Storage blocked (e.g. private mode): the switch applies to this load only.
  }
  return choice === 'wasm';
}

const wasmOptIn = webKitWasmOptIn();

function clearRendererPending() {
  try {
    window.localStorage.removeItem(RENDERER_PENDING_KEY);
  } catch (error) {
    // Nothing stored, nothing to clear.
  }
}

// No serviceWorkerSettings: Flutter's own service worker is deprecated. We
// register web/service_worker.js instead; the relative URL resolves against
// <base href>, so its scope is the base path.
// Passing `preferWebParagraph` or `enableWimp` would need canvaskit/ files that
// tool/finish_web_build.dart removes.
_flutter.loader.load({
  config: {
    // Only WebKit is changed; other engines keep Flutter's default.
    ...(wasmOptIn ? { wasmAllowList: { webkit: true } } : {}),
    // Multi-threaded skwasm needs cross-origin isolation (COOP + COEP), which
    // we don't send (docs/ARCHITECTURE.md#renderer); without the flag the
    // loader warns about it on every start.
    suppressMultithreadingWarning: true,
  },
});
window.addEventListener('flutter-first-frame', clearRendererPending, { once: true });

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
