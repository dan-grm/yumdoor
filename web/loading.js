// The loading screen: logo, progress and, if loading takes too long or fails,
// a way to try again. index.html runs this file before anything else is drawn
// (the CSP allows no inline scripts) and holds its styles. It is built here, so
// that without this file there is none that would stay over the app.
{
  // Copies of webLoading* and retry in lib/l10n/app_*.arb, which can't be read
  // before the app runs; test/web_loading_test.dart compares them.
  const texts = {
    de: {
      loading: 'Deine Lieblingsrezepte werden geladen …',
      slow: 'Das Laden dauert länger als sonst.',
      failed: 'Yumdoor konnte nicht geladen werden. Prüfe deine Verbindung und versuch es nochmal.',
      retry: 'Nochmal versuchen',
    },
    en: {
      loading: 'Loading your favorite recipes …',
      slow: 'Loading takes longer than usual.',
      failed: "Yumdoor couldn't be loaded. Check your connection and try again.",
      retry: 'Try again',
    },
  };

  // What has to be loaded, with its share of the progress. The browser doesn't
  // say how far a file has got, so between two of them the bar creeps on.
  const milestones = [
    [/\/flutter_bootstrap\.js$/, 5],
    [/\/canvaskit\/.*\.js$/, 10],
    [/\/canvaskit\/.*\.wasm$/, 25],
    // The JavaScript build is one file, the WebAssembly build two.
    [/\/main\.dart\.(js|wasm)$/, 35],
    [/\/FontManifest\.json$/, 5],
    [/\/fonts\//, 5],
  ];
  /** How far past the last milestone the bar creeps, in percent. */
  const creep = 45;
  /** How long nothing may arrive before the retry button shows. */
  const stallAfter = 20000;
  /** Matches the transition of #loading in index.html. */
  const fadeOut = 200;

  // The language as in lib/app/locale.dart: chosen in the settings, else the
  // first of the browser's that the app has, else German.
  let language;
  try {
    language = window.localStorage.getItem('yumdoor.state.settings.language');
  } catch (error) {
    // Storage blocked: the browser's language applies.
  }
  if (!Object.hasOwn(texts, language ?? '')) {
    language =
      navigator.languages
        .map((tag) => tag.split('-')[0])
        .find((code) => Object.hasOwn(texts, code)) ?? 'de';
  }
  const text = texts[language];

  const element = (tag, id, parent) => {
    const created = document.createElement(tag);
    created.id = id;
    parent.append(created);
    return created;
  };
  const screen = element('div', 'loading', document.body);
  screen.lang = language;
  // With a service worker the files are on the device: the app is there in a
  // moment, and only if it isn't, the content shows.
  if (navigator.serviceWorker?.controller) screen.classList.add('cached');
  // As on the login screen (docs/design/mockups/screens/01-anmelden.html).
  const logo = element('div', 'loading-logo', screen);
  logo.setAttribute('aria-hidden', 'true');
  for (let i = 0; i < 3; i++) logo.append(document.createElement('span'));
  element('div', 'loading-name', screen).textContent = 'Yumdoor';
  const progress = element('div', 'loading-progress', screen);
  const track = element('div', 'loading-track', progress);
  track.setAttribute('role', 'progressbar');
  track.setAttribute('aria-label', text.loading);
  const bar = element('div', 'loading-bar', track);
  const percent = element('div', 'loading-percent', progress);
  percent.setAttribute('aria-hidden', 'true');
  const message = element('div', 'loading-message', screen);
  message.setAttribute('role', 'status');
  message.textContent = text.loading;
  const retry = element('button', 'loading-retry', screen);
  retry.type = 'button';
  retry.hidden = true;
  retry.textContent = text.retry;
  retry.addEventListener('click', () => window.location.reload());

  let reached = 0;
  let shown = 0;
  let done = false;
  let failed = false;
  let stall;

  const show = (value) => {
    shown = value;
    const whole = Math.floor(value);
    bar.style.transform = `scaleX(${value / 100})`;
    percent.textContent = `${whole} %`;
    track.setAttribute('aria-valuenow', whole);
  };

  const offerRetry = (reason) => {
    message.textContent = reason;
    retry.hidden = false;
    screen.classList.remove('cached');
  };

  /** Something arrived: loading goes on. */
  const alive = () => {
    clearTimeout(stall);
    if (done || failed) return;
    message.textContent = text.loading;
    retry.hidden = true;
    stall = setTimeout(() => offerRetry(text.slow), stallAfter);
  };

  let last = performance.now();
  const tick = (now) => {
    if (done || failed) return;
    const passed = Math.min(Math.max(now - last, 0), 100);
    last = now;
    // Quickly to what is reached, then ever slower towards the next.
    const target = shown < reached ? reached : Math.min(reached + creep, 99);
    const pace = shown < reached ? 150 : 6000;
    show(Math.min(shown + (target + 0.5 - shown) * (1 - Math.exp(-passed / pace)), 99));
    requestAnimationFrame(tick);
  };

  const pending = new Set(milestones);
  const observer = new PerformanceObserver((list) => {
    for (const { name } of list.getEntries()) {
      const path = name.split(/[?#]/)[0];
      for (const milestone of pending) {
        if (!milestone[0].test(path)) continue;
        reached += milestone[1];
        pending.delete(milestone);
        break;
      }
    }
    alive();
  });
  observer.observe({ type: 'resource', buffered: true });

  const fail = () => {
    if (done || failed) return;
    failed = true;
    clearTimeout(stall);
    offerRetry(text.failed);
  };
  const onError = (event) => {
    // A script that didn't load; errors of running scripts may be harmless.
    if (event.target instanceof HTMLScriptElement) fail();
  };
  window.addEventListener('error', onError, true);
  // The app, its renderer or its start.
  window.addEventListener('unhandledrejection', fail);

  // Also after a failure that turned out to be none.
  window.addEventListener(
    'flutter-first-frame',
    () => {
      done = true;
      clearTimeout(stall);
      observer.disconnect();
      window.removeEventListener('error', onError, true);
      window.removeEventListener('unhandledrejection', fail);
      show(100);
      screen.classList.add('done');
      setTimeout(() => screen.remove(), fadeOut);
    },
    { once: true }
  );

  show(0);
  alive();
  requestAnimationFrame(tick);
}
