# Architecture

Yumdoor is a Flutter client for self-hosted [Tandoor Recipes](https://github.com/TandoorRecipes/recipes).
It ships first as a PWA served from the Tandoor host, later as native Android and iOS apps.
This document describes the structure and the rules that keep it maintainable. `CLAUDE.md` has the short
version of the rules; `docs/TANDOOR_API.md` has the verified API details.

## Goals that shape the design

1. **Tandoor API changes surface in one place.** Generated API types never leave the data layer.
2. **Platform code is isolated.** The PWA comes first, but wake lock, timers, token storage and connectivity sit
   behind interfaces so native builds can do them properly later.
3. **Domain logic is plain Dart and unit-tested.** Scaling, timer detection, step templates, shopping
   aggregation and recommendations have no Flutter or HTTP dependencies.
4. **Design is swappable.** Widgets read design tokens, never literal colors or sizes.
5. **Untrusted content stays inert.** Nothing from the server is ever injected as HTML.

## Layers

```
┌───────────────────────────────────────────────────────────────┐
│ features/*   screens, widgets, Riverpod controllers           │  Flutter
├───────────────────────────────────────────────────────────────┤
│ domain/      models, value objects, services, repository      │  pure Dart
│              interfaces (RecipeRepository, …)                 │
├───────────────────────────────────────────────────────────────┤
│ data/        repository implementations, mappers, Drift cache │  Dart + IO
│              ↓ only this layer imports package:tandoor_api    │
├───────────────────────────────────────────────────────────────┤
│ packages/tandoor_api   generated client (do not edit)         │
└───────────────────────────────────────────────────────────────┘
  platform/   interfaces + per-platform implementations, used by features and data
  design/     tokens as a ThemeExtension, used by features
```

Dependencies point downward only:

| Layer | May import | Must not import |
|---|---|---|
| `lib/features/` | `domain`, `design`, `platform` interfaces, `core`, `l10n`, Riverpod providers from `app/` | `data`, `tandoor_api`, `drift`, `dio` |
| `lib/domain/` | `core` and pure Dart packages (`freezed_annotation`, `collection`, `meta`) | Flutter, `data`, `tandoor_api`, `platform` |
| `lib/data/` | `domain`, `core`, `tandoor_api`, `drift`, `dio`, `platform` interfaces | `features` |
| `lib/platform/` | `core` | everything else |
| `packages/tandoor_api` | its own generated dependencies | anything in the app |

These rules are checked in CI by `tool/check_imports.dart` (fails the build on a forbidden import), so a Tandoor
schema change shows up as compile errors in `lib/data/mappers/` and nowhere else.

## Repository layout (target after Milestone 1)

```
lib/
  main.dart                 bootstrap: ProviderScope, platform selection
  app/                      MaterialApp.router, go_router config, top-level providers
  core/                     Result/failure types, logging, config (base href, build info)
  design/                   YumdoorTokens ThemeExtension (light/dark), built from docs/design/tokens.json
  domain/
    models/                 Recipe, Step, Ingredient, Food, Keyword, MealPlan, CookLog, ShoppingEntry, …
    repositories/           abstract interfaces
    services/               scaling, step_template, timer_detection, shopping_aggregation, recommendations/
  data/
    api/                    Dio setup, auth interceptor, error mapping
    mappers/                tandoor_api DTO → domain model (the only place DTOs are read)
    repositories/           implementations of domain interfaces
    cache/                  Drift database, tables, DAOs
  platform/
    wake_lock/              WakeLockService + web/native implementations
    timers/                 TimerAlertService (sound, vibration, notification)
    token_store/            TokenStore
    connectivity/           ConnectivityService
  features/
    auth/  search/  recipe/  cooking/  settings/   (M1)
    editor/  planner/  shopping/  home/  books/  feed/   (later milestones)
  l10n/                     app_de.arb, app_en.arb
packages/
  tandoor_api/              generated Dart client + committed schema (schema/openapi-<version>.json)
docker/
  tandoor/                  docker-compose for local Tandoor 2.7.12 + Postgres
  web/                      Dockerfile and nginx config for the PWA image
tool/                       Dart scripts: fetch_schema, generate_api, seed, record_fixtures, check_imports, gen_tokens
test/                       unit/ (domain), widget/, integration/ (against docker Tandoor)
web/                        index.html, manifest.json, icons, service worker, drift worker + sqlite3.wasm
```

## Stack

| Concern | Choice | Notes |
|---|---|---|
| Framework | Flutter stable | Web first. Build with `--no-web-resources-cdn` so CanvasKit is served from our origin, not Google's CDN. |
| State | Riverpod 3 with `riverpod_generator` | Repositories are exposed as providers, so tests override them with fakes. |
| Navigation | go_router | Deep links (`/recipe/42`, `/recipe/42/cook`, `/plan`) work in the PWA. The tabs (`/` for the start screen, `/search`, `/plan`, `/shopping`) are a `StatefulShellRoute` in `AppShell` (bottom bar, rail on wide layouts), one navigator each; recipe, cooking mode, cook log and editor are routes above it and cover the whole screen. Sheets opened from a tab use the root navigator so they cover the bar. Back follows this hierarchy, not the order screens were seen in: on the web, `AppBinding` (`lib/platform/browser_history/`) keeps a single browser history entry, so the browser's back (and the edge swipe in the installed app) reaches the app as a system back, like Android's. Safari skips entries a page adds without a tap, which would leave the app, so the entry is added again on the next tap (`TappedEntry`). A screen opened from a link with nothing below it goes up on back (`UpScope`); on the first screen, back goes to the page before the app, if any (`BrowserHistory.leaveApp`). The browser's forward button has nothing to go to. |
| HTTP | Dio | Used by the generated client; one interceptor adds the token, another maps errors. |
| API client | openapi-generator `dart-dio` with built_value (pinned Docker image), output in `packages/tandoor_api` | Tandoor's own frontend uses openapi-generator on the same schema. Output is committed; CI regenerates and fails on a diff. See [API client](#api-client). |
| Domain models | `freezed` | Immutable, value equality, `copyWith`. |
| Cache | Drift (`drift/wasm.dart` on web, `sqlite3` native) | Web needs `sqlite3.wasm` and `drift_worker.js` in `web/`. |
| Markdown | `markdown` package (parse to AST) rendered to Flutter widgets | No HTML is rendered; see Security. |
| Localization | `flutter_localizations` + `intl` with ARB files, `de` and `en` | Default from the device locale, switchable in settings. |
| Fonts | Nunito bundled as an asset (SIL OFL) | The design README says "hosted font"; we bundle it instead, for offline use and to avoid third-party requests. |

## API client

`packages/tandoor_api` is generated, committed and a member of the pub workspace in the root `pubspec.yaml`, so a
fresh clone needs only `flutter pub get`.

- `tool/fetch_schema.dart` stores the local Tandoor's schema as `schema/openapi-<version>.json`, pretty-printed with
  sorted keys so a re-fetch is byte-identical.
- `tool/generate_api.dart` patches a copy of it (every read-only field optional and nullable, see
  `docs/TANDOOR_API.md#schema`), runs openapi-generator `dart-dio` from a Docker image pinned by digest, then
  build_runner and `dart format`. Running it twice produces no diff.
- The package's `pubspec.yaml` and `README.md` are written by hand (`.openapi-generator-ignore`); its dependencies
  are pinned like the app's.

**Decision (spike for #5, generator 7.26.0, Tandoor 2.6.15): `dart-dio` with its default built_value serialization.**

| Option | Result |
|---|---|
| `dart-dio` + built_value | Compiles as generated (4 lint warnings in generated code, excluded from analysis). Nullable `allOf` refs become nullable fields; enums get a fallback value with `enumUnknownDefaultCase`; unknown keys are ignored. The 6 `oneOf` blank-able URL/email fields become `OneOf` wrappers. |
| `dart-dio` + json_serializable | Does not compile without workarounds: the generated `pubspec.yaml` sets a language version too old for the null-aware map entries json_serializable emits, the 6 `oneOf` fields become empty classes that fail to parse, and a list default (`AutoMealPlan.keywords = []`) is not const. Would need schema patches on top. |
| `swagger_parser` | Not evaluated: the issue makes it the fallback if `dart-dio` fails, and the built_value variant did not. |

built_value's builders and `BuiltList` are more verbose than plain classes, but only the mappers in `lib/data/`
see them. The read-only patch is needed with any generator: both serializers enforce `required`, and Tandoor's schema
over-declares it.

## Authentication and session

1. The login screen asks for the server URL (default: the PWA's own origin, derived from the base href) and
   calls `GET /api/server-settings/current/` to check that it is Tandoor 2.7 or a later 2.x and show its version. On the web, a
   server on another origin is explained instead of requested (the browser would block it silently).
2. The user enters username and password, or pastes an API token.
   - Password: `POST /_allauth/app/v1/auth/login` opens a login session. Yumdoor immediately uses it to create a
     **device token** (`POST /api/access-token/`, scope `read write`), ends the session and keeps only the device
     token. Credentials are never stored.
   - Pasted token: checked with `GET /api/user-preference/`, then used as is.
   - `AuthRepository` (`lib/data/repositories/tandoor_auth_repository.dart`) talks to the server;
     `SessionController` (`lib/app/session.dart`) keeps the session in `TokenStore`, and the router sends everyone
     without a session to `/login`. Starting the app reads the stored session without a request, so it starts
     offline too.
3. The token goes into `TokenStore`:
   - native: `flutter_secure_storage` (Keychain / Keystore).
   - web: `localStorage` via the same package (AES-GCM encrypted, but the key is stored next to it, so this is
     obfuscation, not protection). **There is no real secure storage in a browser**; any script on the
     origin can read it. Because the PWA shares its origin with Tandoor, a stored-XSS bug in Tandoor's own UI
     could read our token, just as it could already act with the user's Tandoor session. This risk is accepted
     and documented in the settings screen's About section.
4. Logout deletes the device token on the server (`DELETE /api/access-token/{id}/`) when online, then clears the
   `TokenStore` and the Drift database. If the token was pasted, Yumdoor does not delete it on the server.
5. A 401 or 403 anywhere (`UnauthorizedFailure`; Tandoor answers an invalid token with 403) makes Yumdoor check
   the token once; if the server rejects it too, the session ends and login opens with the server URL prefilled.
   Tandoor also answers a missing permission with 403, so one rejected request alone doesn't log out.
6. On the web, unsafe requests carry Django's CSRF token from the `csrftoken` cookie, because a Tandoor session in
   the same browser otherwise makes them fail (docs/TANDOOR_API.md#authentication).

## Server URL and deployment

The PWA is deployed **same-origin** with Tandoor, e.g. `https://tandoor.example.com/app/`. That is not just
convenient: Tandoor sends CORS headers only for the bookmarklet endpoint, so a browser cannot call another
origin's Tandoor API. The login screen therefore offers a different server URL only on native builds; on web it
shows the origin and explains the constraint.

- Base path is a runtime setting of the Docker image (`BASE_PATH=/app/`, `docker/web/`). The build uses the
  placeholder base href `/__BASE_PATH__/`; the container entrypoint writes `index.html` with the real one (to `/tmp`,
  so the image runs read-only). `manifest.json` and the service worker use URLs relative to the base href, so they
  need no rewrite: the worker's scope is the base path.
- nginx serves the SPA with a fallback to `index.html` for unknown paths under the base path; missing files (with
  an extension) are a 404. Everything outside the base path is a 404 too: it belongs to Tandoor's side of the proxy.
- Flutter web does not content-hash its file names (`main.dart.js`, `flutter_bootstrap.js`, `canvaskit/`), so
  everything is served with `Cache-Control: no-cache` (revalidate with ETag), fonts included, except the app icons
  copied from `web/` (`icons/`, `favicon.png`), which get a 30-day `max-age`. The build tree-shakes
  `MaterialIcons-Regular.otf` to the icons the app uses, so it changes under the same URL whenever an icon is added;
  a 30-day `max-age` on fonts once left new icons blank in installed apps (#162).
- Security headers: a CSP with `'wasm-unsafe-eval'` but no `'unsafe-eval'` and `'self'` only,
  `X-Content-Type-Options: nosniff`, `Referrer-Policy: same-origin`.
- `tool/finish_web_build.dart` runs after `flutter build web --wasm`: it removes renderer files the loader never
  requests for our build (wimp, webparagraph, `.symbols`), refuses a build with other variants than the two below
  ([Renderer](#renderer)), and stamps the service worker.
- nginx serves `main.dart.mjs` (the WebAssembly build's JS runtime, loaded with `import()`) as JavaScript; its
  `mime.types` doesn't know `.mjs`, and with `nosniff` the browser would refuse it.
- Service worker: Flutter has deprecated its generated service worker, so `web/flutter_bootstrap.js` registers our
  own `web/service_worker.js`. It precaches the app shell (every file except the app variants `main.dart.*` and the
  renderers in `canvaskit/`, of which a browser loads one each; the page reports what it loaded after the first
  frame, and that is cached too) and serves it network first, fetching with
  `cache: 'no-cache'` so the browser's HTTP cache can't answer with an older file; a new deploy is used as soon as
  the server is reachable. Its cache is named after the build (`version.json` plus a hash of all files); a new
  build installs a new worker, which deletes the old cache. It handles only files of the build and navigations under
  its scope; API requests and media are never touched, and offline data lives in Drift.
- Loading screen: `web/loading.js` builds it before the first paint (logo, progress, text; styles in `index.html`) and
  removes it with a 200 ms fade at Flutter's `flutter-first-frame`. The percentage counts the files that arrived
  (`PerformanceObserver`, each with a fixed share); the browser doesn't tell how far a single file is, so in between
  the bar creeps on, up to 99 %. With a service worker in control (a cached start) the content only appears after
  500 ms. A script that fails to load or an unhandled rejection shows an error with a retry button; 20 s without a new
  file shows the button, too, while loading goes on. Its colors and texts are copies of the tokens and the ARB files;
  `test/web_loading_test.dart` compares them. What it loads is listed there by file name: check it when Flutter's
  loader changes.
- Local development has the same constraint. `flutter run -d chrome` serves on its own port (8081), so dev
  requests to Tandoor's paths (`/api/`, `/_allauth/`, `/openapi/`, `/media/`) are proxied to the local
  Tandoor by Flutter's `web_dev_config.yaml` proxy rules (Flutter 3.35+).

## Renderer

The web app is built with `flutter build web --wasm`, which produces two variants, and Flutter's loader
(`flutter.js`, configured in `web/flutter_bootstrap.js`) picks one per browser at start:

| Variant | Files | Who gets it |
|---|---|---|
| dart2wasm + skwasm | `main.dart.mjs`, `main.dart.wasm`, `canvaskit/skwasm.*` (Chromium), `canvaskit/skwasm_heavy.*` (Blink without `ImageDecoder`, e.g. on a page that isn't a secure context; has the image decoders and ICU data built in) | Browsers with WasmGC and WebGL whose engine is allowed: by default Blink only (Chrome, Edge, Android) |
| dart2js + CanvasKit | `main.dart.js`, `canvaskit/chromium/canvaskit.*` (Chromium) or `canvaskit/canvaskit.*` | Everyone else, e.g. Safari, Firefox, browsers without WasmGC |

The WebAssembly build is faster to run (Dart compiled to Wasm, a leaner renderer), which matters most for
scrolling. In Flutter 3.47 the loader leaves out WebKit (`defaultWasmSupport` in `browser_environment.js`:
`webkit: false`; Flutter doesn't test skwasm on Safari in CI), and every browser on iOS is WebKit. We keep it that way.

- **Safari stays on CanvasKit, for good reason (#194, #197).** A trial that let WebKit run skwasm (a URL switch and
  a settings switch) showed no difference on an iPhone. Safari caps pages that draw themselves
  (`requestAnimationFrame`) at 60 fps, and at 30 fps in Low Power Mode, while native apps and native scrolling run
  at 120 Hz. No renderer changes that, so the trial and everything around it are gone. Only a native app would
  get past the cap; that is deferred. `web/flutter_bootstrap.js` still removes the trial's `localStorage` keys
  (`yumdoor.state.renderer`, `yumdoor.state.rendererPending`) on every start, so devices that took part return to
  the default; it can go once they have.
- **Single-threaded.** skwasm can render on a worker thread, but only in a cross-origin isolated page
  (`Cross-Origin-Opener-Policy: same-origin` + `Cross-Origin-Embedder-Policy: require-corp`; Safari has no
  `credentialless`). We don't send these headers: they would apply to every browser, also to Safari on the default
  CanvasKit path, where they bring nothing, and multi-threaded skwasm on WebKit is even less tested than
  single-threaded. A quick check in Chromium behind a same-origin proxy (recipe with an image from `/media/`, Drift
  worker) showed no errors, so it is a candidate for a later step. The loader's warning
  about the missing isolation is turned off (`suppressMultithreadingWarning`).
- CSP: both variants need only `'wasm-unsafe-eval'` (no `'unsafe-eval'`); the worker bootstrapper skwasm would use
  for threads is a `blob:` URL, already allowed by `worker-src`.
- Image decoding is unchanged: images are decoded at their original size in both variants.

## Offline cache

- Read-only offline, except for checking shopping list entries off and adding items (below): recipes the user has opened (and, from M4, the recipes of the meal plans the planner shows), the
  plans of the weeks the planner showed, the last loaded shopping list and the books (with the first pages of the
  books opened) are stored in Drift (`lib/data/cache/`).
- Stored as domain models serialized to JSON (`Recipe.fromJson`/`toJson`) in a `cached_recipe` table (id, name,
  imageUrl, updatedAt, json, lastOpenedAt), plus images as bytes in `cached_image`. Simple, and a domain model change
  only needs a bump of `CacheDatabase.schemaVersion`; any version change (up or down) drops all rows. No need to
  mirror Tandoor's relational schema. A row that no longer decodes is dropped instead of failing.
- `CachingRecipeRepository` wraps the Tandoor repository: network first, cache fallback on `OfflineFailure` for
  recipe detail; every fetched recipe is written through, and its image is downloaded in the background (without
  the token, at most 5 MB). A `NotFoundFailure` removes the recipe from the cache. Search is online only; offline,
  page 1 falls back to the cached recipes (the text against name, ingredient foods and keywords, plus exact
  food/keyword/rating filters without child foods) and `ResultPage.fromCache` makes the UI say so. The universal
  search then uses that one result instead of its separate food and keyword searches.
- Meal plans (M4): `CachingMealPlanRepository` stores each list it reads (`cached_meal_plans`, the `MealPlan`s as JSON
  by first and last day; the 26 most recently read ranges, so the current week and the ones visited). Offline, the same
  days come from the cache with `MealPlanList.cachedAt`, and the planner says "Offline · Stand vom …" above the week
  and reads it again once the server answers (or after 15 s when only a request timed out; the cached week is read-only
  either way); a week never loaded shows the offline failure. After each list from the
  server, the recipes of plans that aren't over yet are stored one after another in the background with their images
  (`CachingRecipeRepository.keepOffline`, skipped without counting as opened when the stored copy has the same
  `updatedAt`); past weeks store none, so browsing them doesn't push opened recipes out of the cache. Plans change only online; the planner reads the week again
  after each change, which stores it anew.
- Shopping list (M4): `CachingShoppingRepository` keeps the list the server last reported: entries as rows of their own
  (`cached_shopping_entry`, `ShoppingEntry` JSON with their position), `syncedAt`, `truncated` and when it was stored in
  `cached_value`, like the supermarkets. Full reads replace it, incremental reads are merged into it, and check-offs,
  added items and deletions are applied once the server accepted them; recipes added to the list come with the next
  read. A read that answers late can't undo that: a full read older than the stored one is dropped, and no read touches
  entries changed on the device, or stored from a newer read, after it started; `syncedAt` never goes back. Offline, a full read answers from it (`ShoppingListSnapshot.cachedAt`, "Offline · Stand vom …" on the list);
  an incremental read fails, pull to refresh on a list already shown says the server can't be reached, and the first
  poll once the server answers reads the list in full. The cache
  holds only what the server has; the offline check-off queue lives in a table of its own and is shown on top of it.
- Books (M6): `CachingBookRepository` stores the list of books (`cached_book`, one row per book as JSON written by
  `BookCache`, since `RecipeBook` has no JSON of its own, with its last recipe count; when the list was read is in
  `cached_value`) and, per book opened, the first 4 pages of its recipes (`cached_book_page`, `RecipeSummary` JSON by
  book, kind, page and page size): those added to it (`addedRecipes`) and, for a dynamic book, those its saved search
  finds (`foundRecipes`, which the book screen reads instead of the universal search so it can be cached the same
  way; the search reads those 100 at a time, so their pages can be larger). A later page is stored only after a first
  page read before it in the same session, and a first page drops the later pages of the same book and kind; a new
  list of books drops the pages and counts of books no longer in it. The books each opened recipe is in
  (`booksContaining`, shown on the recipe screen) are in `cached_value`, by recipe. Offline, the same reads answer from it with
  `RecipeBookList.cachedAt` / `ResultPage.cachedAt` (counts: `BookRecipeCount.cachedAt`); the books tab and the book
  screen say "Offline · Stand vom …" and stay read-only (also after a mere timeout, `OfflineDisabled.fromCache`).
  They read again once the app counts as online (`reloadWhenOnline`); the list of books also after 15 s when only a
  request timed out, the book and the counts not (that would take the user back to the first page, or send every
  count again, every few seconds while the server is slow): pull to refresh reads them. A dynamic book whose found
  recipes weren't stored shows its stored added recipes with a retry below. On a book shown offline, recipes that
  aren't in the recipe cache (`OfflineCache.recipeIds`) say "Nicht offline gespeichert" and don't open; a book not in
  the stored list says the server can't be reached. Book changes are only made online; the screens read the books
  again after each.
- Cook log (M7): `CachingCookLogRepository` stores the first page of the newsfeed (`RecentCookLog`s as JSON in
  `cached_value`, written by `CookLogCache`, since `CookLog` has no JSON of its own; an empty first page with more
  after it isn't stored) and the cook history of each recipe read (`cached_cook_history`, by recipe). Histories are
  kept only for recipes in the recipe cache: each history stored drops those of recipes no longer in it, unless stored
  in the last minute (the recipe is read at the same time and stored after it), and offline a history is read only
  while its recipe is stored. Later feed pages, `recent` and `lastCooked` are online only; what `recent` without a
  date (the start screen's) returns is stored too, as a list of its own (`storedRecent`), unless it is empty. Offline,
  the feed and the history answer from it (`CookLogFeedPage.cachedAt`, `CookLogHistory.cachedAt`): the newsfeed shows
  the stored page without "load more", the recipe screen's "Gekocht" and the full history show the stored history,
  each with "Offline · Stand vom …", and they read again once the server answers (the history also after 15 s when
  only a request timed out; the feed, many requests, then by pull to refresh). The start screen's "Was andere kochen"
  reads `recent` and, while the app counts as offline, the others' entries of that stored list or of the stored feed
  page, whichever was read later, without asking the server, with the same note (after a mere timeout it shows the
  failure with a retry). The own entries' menu is disabled on content from the cache, and the edit screen doesn't open
  an entry from it. Edits and deletions the server accepted (or a deletion of an entry already gone) are applied to
  the stored feed and histories, new entries to the stored history of their recipe (the feed shows them after its next
  read); a read that started before such a change isn't stored. `CachingUserRepository` keeps the current user's id in
  `cached_value` (the server is asked first, offline it answers), so content shown offline still says "Du" and the
  start screen can leave out the user's own entries.
- The caching repositories note `CacheDatabase.clears` when their session starts and store nothing once logout
  cleared the cache, so a request that ends late (or starts before the session's repositories are gone) can't bring
  back the previous user's recipes, saved searches, plans, list, books or cook log. A list shown from the cache is
  read-only even when the app doesn't count as offline (a request that timed out).
- `ConnectivityService` plus requests drive the `isOffline` provider (`lib/app/offline.dart`): a request that can't
  connect sets it, any answer from the server (errors included) or the network coming back clears it. When offline,
  a banner is shown on every screen (`MaterialApp.builder`) and write actions are disabled (not hidden) through
  `OfflineDisabled`, with a tooltip explaining why. No writes are queued, except shopping check-offs and new items (below).
- Shopping list check-offs (`ShoppingList` in `lib/features/shopping/shopping_providers.dart`) are optimistic: the
  check state set on the device is shown over the list read from the server and sent to Tandoor at once (not after
  the undo snackbar), one request after another so an undo can't overtake its check-off. It stays on top until a
  read that started after it was saved; a failure takes it back.
- Checking off (and back on) works offline (decided for M4, #116). Offline, on a list from
  the cache, or when sending fails with `OfflineFailure`, the state goes into the `ShoppingCheckQueue`
  (`pending_shopping_check`: per server and entry id the wanted `checked` and when it was set, `ShoppingCheckCache`) instead of
  being taken back. It survives a reload or restart, and a cache version change keeps its table like the drafts'.
  Setting an entry again replaces its pending state, and going back to what the server has (or will have from what
  was already sent) takes it off the queue, so ticking and unticking offline sends nothing. Queued rows show "wird
  synchronisiert" and a line above the list counts them. The queue is sent when `isOffline` clears (network back or
  any answer from the server) and after every read of the list the server answered, as one bulk request per wanted
  state, after the changes sent before it (one failing doesn't hold back the other). Entries deleted on the server
  meanwhile are ignored by the bulk endpoint and dropped from the queue. A failure, a rejected token (403) included,
  keeps the queue for the next try. An online
  tick on a queued entry is sent at once and replaces its pending state. After a restart with a non-empty queue the
  app shell loads the list in the background, so the queue goes out even if the list isn't opened.
- Adding a typed line is the other write that works offline (#315, `PendingItems` in
  `lib/features/shopping/pending_items.dart`). Every line goes through it: it is stored on the device first
  (`pending_shopping_item`, `PendingShoppingItemCache`, with the rules of the check-off queue for restarts, logout,
  rejected tokens, other servers and rollbacks) and then sent. Online that is all the user notices, unless there is no
  answer within 4 s; then the item shows in the section "Noch nicht gesendet" while sending goes on. The row shows the
  typed text, because amount, unit and food are only found when it is sent. Until then it can be checked off, changed
  and deleted on the device.
- No duplicates: Tandoor has no idempotency key. Before the request, the item stores what it asks for and the newest
  entry id known. If no answer comes, the next try reads the list and takes a newer entry of the same user with the
  same food, unit, amount and note as its own; an equal entry of someone else stays separate. An item changed or
  deleted while its entry may exist is kept, hidden, until that is known, and the entry is then deleted. Items are
  sent one after another, each before its check-off. One the server refuses stays with the reason, and the others
  still go out. Items of another user who logged in on the same device before are dropped, not sent.
- Conflicts: the last check state sent wins. A check-off queued offline is sent even if someone else in the
  household changed the same entry meanwhile, as the bulk endpoint has no condition; their change is overwritten.
- Logout asks before it drops unsent check-offs and items ("Abmelden?"), then clears the queue with the rest of the database.
  A session that ends because the token was rejected (`SessionController.checkToken`) keeps the queue: each row
  carries the server it belongs to, and only a session on the same server reads (and sends) them; another server's
  session deletes them. Whoever logs in there next can only tick entries of their own household (the bulk endpoint
  ignores other ids), so at worst a household member's ticks are sent by another member. Coming back from an app
  version that didn't know the queue (a rollback) drops it, since that version's logout left it behind.
- The recipe editor keeps unsaved changes as drafts in the same database (`editor_draft`, `DraftStore`): one per
  recipe and one for a new recipe, the `RecipeDraft` as JSON plus its pictures with the bytes of new photos (`editor_draft_picture`), written a second after the
  last change and when the editor closes or the app is hidden. Reopening the editor offers a draft that differs from
  the recipe (and says if the recipe changed on the server after it); saving or discarding deletes it. Drafts can't
  be fetched again, so a cache version change keeps their table (changing it needs a real migration). Offline,
  editing and drafts go on; saving waits until the app is online. Leaving the editor with changes asks first
  (`GoRoute.onExit`, so back, "Abbrechen" and any other navigation), and `UnloadGuard` makes the browser ask
  before the tab is closed or reloaded.
- "Aus JSON-LD importieren" (`/recipe/import`, `ImportScreen`) reads a pasted schema.org `Recipe` in the app and
  opens the editor for a new recipe with it. The import becomes that editor's draft at once, so it replaces an older
  one (after asking).
- "Aus URL importieren" (`/recipe/import-url`, `ImportScreen.url`) has Tandoor read the page (`RecipePageReader`) and
  goes on the same way: both share the reading of texts, the splitting of ingredient lines and the warning about a
  recipe that is there already (`RecipeImporter`). Tandoor also loads the pictures of both kinds of
  import, when the recipe is saved (`RecipeDraft.imageUrls`): the app itself must not ask third parties, so until then
  the editor only shows their file names, and they can't be cropped. What an import left missing or uncertain is marked in
  the editor (`DraftReview`) until the user marks it as checked.
- **Pictures:** the editor's "Bilder" row (`PicturesArea`) changes a list of `DraftPicture`s; nothing is sent before
  "Speichern". Then `RecipePictureSaver` brings the server in line with the list, after the recipe itself. A picture
  that fails keeps its place and its reason, the editor stays open, and saving again sends only what is missing. A
  picture is deleted only after what replaces it has arrived. Where they are stored:
  `docs/TANDOOR_API.md#recipe-pictures`.
- Logout (and so switching servers or users) clears the database, drafts and unsent check-offs included. Cache size is capped at 100 recipes (LRU by
  `lastOpenedAt`); images no cached recipe uses are dropped with them.
- What is in season (`SeasonSettings`) is stored on the server, per user (`SeasonRepository`,
  `docs/TANDOOR_API.md#season-settings`), so all devices of a user share it. Only the user's changes to the defaults
  are stored: added keywords and foods by id, removed defaults by name. `SeasonSettingsController` reads the stored
  settings before each change and keeps a copy per account in the `LocalStore` for when the server can't be reached.
  Keywords that earlier versions kept on the device are moved to the server once.
- The recommendation memory (`RecommendationMemoryStore`, see Recommendations) lives in the `LocalStore`,
  keyed by server URL and user id, kept on logout, on this device only.
- Starting the PWA offline also needs the app shell from the service worker (#17); the data side doesn't depend on it.
- Web: `web/drift_worker.js` and `web/sqlite3.wasm` are vendored and must match `pubspec.lock`. After bumping
  `drift` or `sqlite3`, replace them from the releases:
  `gh release download drift-<drift> -R simolus3/drift -p drift_worker.js` and
  `gh release download sqlite3-<sqlite3> -R simolus3/sqlite3.dart -p sqlite3.wasm`.

## Platform abstraction

Each service is an abstract class in `lib/platform/<name>/` with implementations selected at startup
(conditional imports for web vs. IO). Features only see the interface through a provider.

| Service | Web (now) | Native (later) |
|---|---|---|
| `WakeLockService` | Screen Wake Lock API, reacquired on `visibilitychange`, a second after the browser takes it away, and on the next tap if it was refused (Safari wants a recent tap). While the screen may turn off, cooking mode says so and whether a tap helps. In home-screen apps on iOS/iPadOS before 18.4 the lock is granted but has no effect (WebKit bug 254545, seen on iPadOS 17.7.11), so a silent video plays instead. WebKit 17 only counts a video that has a sound track, isn't muted and has no `loop` attribute, so it is rewound by hand. The audio session is `ambient` meanwhile, so music from other apps goes on; the timer chime overrides that while it rings (`WebAudioSession`). The video is a `data:` URL, hence `media-src` in the CSP. | `wakelock_plus` |
| `TimerAlertService` | Timers store their end time, not a countdown, so they survive the tab being suspended; they are recomputed on resume. A chime generated with Web Audio (no audio file) + `navigator.vibrate` where available; a `Notification` while the app is hidden, through the service worker (required on Android Chrome; clicking it focuses the app). Permission is asked when the first timer starts. A finished timer rings every 5 s for up to five minutes, until it is turned off in cooking mode or in `TimerBanner`, which wraps the whole app. iOS mutes Web Audio on silent, so the page's audio session (`navigator.audioSession`, Safari only) is `playback` while the chime plays; that can stop music from other apps. iOS can also leave audio suspended or silent after the app was hidden, so every tap unlocks it again while there are timers, with a new audio context if the page was hidden. If the chime fails, the banner says so. The service reports its capabilities: background alerts work only in desktop browsers (iOS suspends hidden PWAs and tabs, Android's Chrome freezes them), and the UI says so once. The fallback logic is plain Dart over an `AlertChannels` interface, unit-tested with a fake. | Local notifications scheduled at start |
| `TokenStore` | `flutter_secure_storage`: `localStorage`, not secure (see Authentication) | Keychain / Keystore |
| `ConnectivityService` | `navigator.onLine` + request failures | `connectivity_plus` + request failures |
| `LinkOpener` | A temporary `<a target="_blank" rel="noopener noreferrer">`, clicked | `url_launcher` (system browser) |
| `LocalStore` | `localStorage`, keys prefixed `yumdoor.state.` (the token store uses `yumdoor.` too); small non-sensitive state such as ticked-off ingredients | `shared_preferences` |
| `PageBackground` | Sets the CSS property `--page-background` and the page's `theme-color` to the theme's `bg`. `web/index.html` uses it for the page and for `#status-bar-tint`, an invisible fixed strip at the top: iOS 26+ colors the status bar after such an element and blurs the top of a home screen app that has none ([details](https://github.com/rexdotsh/ios-pwa-top-blur)). Installed icons may keep the old status bar style until they are added again. While a sheet or dialog is open, `PageBackgroundSync` darkens the color along with its barrier (`BarrierObserver`, which watches the root navigator; so open sheets with `showAppSheet`). | Nothing; Flutter draws up to the edges |
| `SafeAreaInsets` | Flutter's web engine reports no insets, so this reads CSS's `env(safe-area-inset-*)`; `SafeAreaSync` adds them to `MediaQuery`. They are only set in the installed app: `web/safe_area.js` adds `viewport-fit=cover` there, also to the tag the engine puts in its place. In a browser tab the browser keeps the page clear of the edges | Nothing: Flutter reports them |
| `UnloadGuard` | A `beforeunload` listener that cancels the event while the editor has unsaved changes, so the browser asks before closing or reloading the tab (its own text) | Nothing to ask; the draft is kept |
| `ImagePickerService` | A hidden `<input type="file">` (with `capture="environment"` for the camera, offered on touch devices); the window is a drop target (`dragover`/`drop`) while the editor listens. Files are checked by content (JPEG, PNG, WebP, GIF) and size (`maxImageBytes`) before the UI sees them; rejections are typed. Several can be chosen or dropped at once. Photos go through `ImageProcessor`; animated GIFs stay as they are. | `image_picker` + `desktop_drop` |
| `ImageProcessor` | Decodes with an `<img>` (reads HEIC in Safari, applies the EXIF orientation), draws the crop to a canvas and saves it as JPEG, at most `maxPhotoSide` and about `maxPhotoBytes`. The metadata, such as the location, is lost on the way | Flutter's decoder; PNG output until a native encoder is chosen |

## Domain services

- **Scaling:** `factor = chosenServings / recipe.servings`. Ingredient amounts are scaled and formatted with
  sensible rounding (fractions for small amounts, no `0.333333`). `no_amount` and header ingredients are untouched.
  Servings are chosen on the recipe screen and passed to cooking mode as a read-only value.
- **Step templates:** a small parser for Tandoor's `{{ ingredients[n](.amount|.unit|.food|.note) }}` and
  `{{ scale(x) }}`, producing text spans with scaled values. It never evaluates code; anything else is left as text.
- **Timer detection:** finds durations in step text in German and English ("10 Minuten", "1½ Stunden",
  "5-7 min", "1 hour 20 minutes", "über Nacht" is ignored). Returns spans with a duration (a range's upper
  bound) so the text can be highlighted (butter token) and tapped to start a timer, in cooking mode only.
  The "Timer starten" button below a step uses `Step.time`, or else the first detected duration.
- **Shopping aggregation:** builds entries for one or more meal plans (scaled, minus on-hand and ignored foods),
  and groups existing entries by supermarket category and store order, merging amounts per food and unit.
- **Vegan and vegetarian recipes:** `dietMatch` judges a recipe by its foods' classification
  (`docs/TANDOOR_API.md#vegan-and-vegetarian-foods`). Only a recipe whose foods all suit is a match; one with a food
  nobody classified is "unclear" and reported apart (`ResultPage.unclear`). Offline, the stored recipes' foods decide.
  `suggestDiet` guesses from a food's German or English name with a bundled word list; it only fills in the
  suggestions on the page "Zutaten einordnen".
- **Recommendations:** see below.

## Recommendations

```dart
abstract interface class RecommendationProvider {   // domain/services/recommendation_provider.dart
  String get id;
  Future<List<Recommendation>> recommend(RecommendationContext context, {int limit = 10});
}

class Recommendation {                    // domain/models/recommendation.dart (freezed)
  final RecipeSummary recipe;
  final double score;                       // 0..1, only comparable within one provider
  final List<RecommendationReason> reasons; // rendered by the UI, localized
}

sealed class RecommendationReason { … }   // highlyRated(rating), notCookedSince(date), inSeason(item),
                                          // cookedRecentlyBy(user, date), similarTo(recipe), neverCooked(),
                                          // newlyAdded(date), freeText(text)
```

- `RecommendationContext` carries the day (`CalendarDay`), the current user's id, this week's meal plans, the
  recipes not to suggest (`excludedRecipeIds`), an
  optional free-text wish and the `round` of the day's draw (0 by default; another round gives other suggestions).
- `recommend` returns the suggestions in the order to show them, which need not be by score.
- `seasonDefaults` lists what is usually in season per month, by generic German names. `SeasonResolver` finds the
  space's keywords and foods with these names (singular or plural, ignoring case; none are created) and applies the
  user's `SeasonChanges`.
- The first implementation, `RuleBasedRecommendationProvider` (`domain/services/`), works on the repositories:
  - **Highly rated, not cooked for a while:** own rating ≥ 4 and not cooked in the last 21 days (search with
    `rating_gte`, `cookedon_lte`, by rating); the last-cooked date for the reason comes from the cook log.
  - **In season:** recipes with a keyword or food that is in season this month (one `keywords_or` or
    `foods_or` search each).
  - **Cooked recently by others:** cook log entries of other people in the last 14 days (`CookLogRepository.recent`),
    one reason per person, labelled by name.
  - **Similar to liked** ("Weil dir „X“ geschmeckt hat", reason `similarTo`): Jaccard index ≥ 0.2 over foods and
    keywords against up to 3 recipes the user rated ≥ 4. The sources come from one search (`rating_gte=4`, the
    newest 100: `created_at` has no ties, unlike `rating`, so the same data gives the same sources) and are drawn
    per day and round with the seed of the draw below (`seededShuffle`; `excludedRecipeIds` stay sources, so
    skipping one card doesn't replace others), those the user didn't cook in the last 7 days or plan this week
    first, so they rotate. Users who rate nothing get no similar recipes. A source in the cook log is taken from there (it was loaded with its foods); the others are
    loaded with `fetchRecipe(opened: false)`, which neither stores them in the offline cache nor looks up their
    last-cooked date. Candidates come from `foods_or`/`keywords_or` searches (50 each, by the user's rating);
    search results carry no ingredients, so the best by keywords are loaded the same way. At most 8 recipes are
    loaded in all, sources first. The rule makes at most 3 searches and 8 recipe requests (before #202, when it compared with the
    last cooked recipes and repeated what the user just ate, 2 and 8). It runs without the cook log too.
  - **Never cooked** ("Noch nie gekocht", reason `neverCooked`): recipes the user never cooked (`timescooked=0`,
    which counts only the user's own cook log). The candidates rotate per day and round: of the never-cooked recipes
    by `created_at` (no ties, so pages don't overlap), the page of 100 chosen by the draw's seed (plus the page
    before it when the drawn one holds fewer than 20, and the first page when a request for another fails), then 20 of them in a seeded order (`seededShuffle`). One search,
    two or three in a collection of more than 100 never-cooked recipes. Score 0.15 (`neverCookedScore`), the lowest
    of all rules: there are usually many, so they mix in rather than take over. A recipe another rule finds too
    keeps only that rule's reasons and score, so whether it is among the day's never-cooked candidates doesn't
    move it up or down.
  - **Newly added** ("Neu seit 12. Nov.", reason `newlyAdded(createdAt)`): recipes added in the last 30 days, today
    included (`newlyAddedWithinDays`), and never cooked by the user (`createdon_gte` with `timescooked=0`, the newest
    20, not rotated: after a big import the older ones of it only come up as never cooked).
    Tandoor compares the day in its own time zone, so the search asks for one day more and the dates are checked on
    the device's calendar. Score 0.25 for one added today, falling evenly towards 0.15 at 30 days
    (`newlyAddedScore`, `newlyAddedOldestScore`): below highly rated (0.3 and up). `RecipeSummary.createdAt` carries the date
    (`RecipeQuery.createdAfter` the filter; neither search links nor saved searches use it).
  - The cook log is read once (`recent`, the newest 100 entries of the last 6 weeks) for other people's cooking,
    the user's own recent cooking and which similarity sources were cooked lately or are already loaded; in a very
    active space older entries are missed.
  - Each rule scores a recipe 0–1; a recipe found by several rules gets all their reasons, strongest first, and the
    score `1 − Π(1 − sᵢ)`. Recipes planned this week and recipes the user cooked in the last 7 days are left out
    (the latter only when the cook log could be read).
  - **Variety after cooking:** a recipe with a Jaccard index ≥ 0.2 to one the user cooked in the last 3 days has its
    score × 0.3 (`varietyAfterCookingDays`, `varietyAfterCookingFactor`): drawn less often, not removed. Recipes
    whose foods are unknown (search results) are compared by keywords only, and then only count as similar with
    at least 2 shared keywords, so one generic keyword ("Hauptgericht") doesn't lower everything.
  - **Draw** (`domain/services/recommendation_draw.dart`): all remaining hits of all rules form the pool, and the
    list is drawn from it by weighted random draw without replacement (weight = score), so better fits come up more
    often but not every day. Each recipe gets an Efraimidis–Spirakis key `ln(u) / score`, with `u` from a 32-bit
    hash (exact on the web too) of the recipe id and a seed from the day and `RecommendationContext.round`; picks go
    by key. The same day and round give the same list, another day or round an unrelated one, and a recipe that
    drops out during the day (cooked, planned) keeps the others in their order (only the cap below may move one
    up). The round is `RecommendationRound`, kept in memory per day (a new day starts at 0) and shared by the start
    and list screens; the shuffle button on both raises it and is disabled offline and while loading. Pull to
    refresh reloads the data and keeps the round.
  - **Variety cap:** within each block of 10 places (1–10, 11–20) at most 3 suggestions share the kind of their
    strongest reason (`similarTo`, `inSeason`, `highlyRated`/`notCookedSince`, `cookedRecentlyBy`, `neverCooked`,
    `newlyAdded`, other). Picks
    come from the kinds still below the cap; only when none is left is the cap relaxed. The constants are
    `RuleBasedRecommendationProvider.varietyCap` and `varietyWindow`.
  - The rules run in parallel, each with at most 4 requests at once. A failing rule is left out; `recommend` throws
    only if every rule fails, or if nothing is left and one failed. Results from the offline cache count as offline.
- "Cooked recently by household members" cannot be exact: normal users cannot list their household. The rule
  provider uses cook logs from **everyone in the space** and labels them by name ("Anna hat das letzte Woche
  gekocht"), for space admins too: no narrowing to the household (decided 2026-11-26).
- **Order of the start screen:** greeting, search bar, today's planned meal, "Eure Bücher" (the first 3 books, each
  with up to 4 pictures of its recipes), suggestions with the seasonal hint, "Was andere kochen". Everything loads at
  once, but a section shows only when those above it have their final height, so nothing moves.
- **Search bar:** a button on the start screen that turns into the field of the search tab
  (`features/search/search_handoff.dart`). The two are tabs, not routes, so there is no `Hero`: the tab changes at once
  and the new bar is drawn from the old one's place to its own. The search tab is built ahead (`preload`), as iOS opens
  the keyboard only if the field gets the focus within the tap. Going back reverses it; reduced motion skips it.
- **Users** are shown with `UserAvatar` (`features/common/user_avatar.dart`): the profile picture, or initials.
  `userPicturesProvider` (keepAlive) loads all pictures of the space once, so a change shows everywhere at once
  (docs/TANDOOR_API.md#user-files). The picture on the start screen opens `/settings`, which leads on
  to `/settings/profile`.
- **Start screen:** "Vorschläge für dich" shows the first 10 suggestions as cards (image, name, first reason);
  "Mehr" opens `/recommendations` with all 20 and every reason. `recommendationsProvider(day)` (keepAlive, by day)
  computes them once per day, shared by both screens; pull to refresh invalidates it (with the same data, the same
  draw). Reasons are worded from the sealed type in `features/recommendations/reason_text.dart` (ratings and "not
  cooked since" share one line).
  Offline the section is replaced by one line saying suggestions need the server.
- **"Saisonal im …"** below it shows up to 10 recipes with a keyword or food in season this month; "Mehr" opens
  `/seasonal` with all. `seasonalRecipesProvider(day)` (keepAlive) makes one search for the keywords and one for the
  foods and shuffles the result per day. It leaves out what the user rejected, but not recipes paused for fatigue,
  and doesn't record its cards as shown. Recipes already among the suggestions above are left out where others are
  left; without a match there is no section.
- **Memory and fatigue** (`domain/models/recommendation_memory.dart`): `RecommendationMemory` remembers per recipe
  and day what Yumdoor suggested: the days it was shown (a card at least half on screen for a second, on the start screen
  or `/recommendations`, on the current route (no dialog or sheet over it) and a visible tab, with the app in the
  foreground: `ShownRecorder`; once per recipe
  and day), the last day it was opened (the recipe screen, from a suggestion or anywhere) or cooked (a new cook log
  entry), "Heute nicht" (that day only) and "Nicht mehr vorschlagen" (until undone; the card actions for these two
  are not there yet). A recipe shown on at least 3 different days within 14 days
  and not opened in that time is paused for 7 days, from the day after the third day (so the list already on
  screen keeps it); opening or cooking it ends the pause, and days shown before an opening or a pause's end no
  longer count. The constants are on `RecommendationMemory`. Entries older than 60 days are pruned (blocked recipes
  are kept).
  - `recommendationsProvider` passes what the memory hides on its day as `RecommendationContext.excludedRecipeIds`;
    providers leave them out before the draw, so the list is refilled and the variety cap holds. It is computed
    again when that set changes, not when a suggestion is recorded as shown. `RecommendationMemoryController`
    (keepAlive) holds the memory and saves every change; if it can't be loaded (user unknown offline at the first
    start) it is loaded again with the next computation of the suggestions and once online, and nothing is hidden
    meanwhile.
  - **It stays on the device; there is no tracking.** `RecommendationMemoryStore` keeps it in the `LocalStore`
    (`recommendation-memory.<server>.<user id>`, JSON), is never sent to Tandoor or anywhere else and is kept on
    logout. Every read and write is guarded: missing or unreadable data is an empty memory
    (an unreadable recipe entry is skipped), a refused write leaves the stored one as it was.
- An LLM provider later implements the same interface (OpenAI-compatible endpoint, URL and key in settings) and
  returns `freeText` reasons. The UI does not change.

## Security

- Recipe content is untrusted. Markdown is parsed to an AST and rendered to Flutter widgets; raw HTML nodes are
  shown as text. Server-rendered HTML fields (`instructions_markdown`, `note_markdown`) are ignored.
- Links in markdown open only `http`/`https` URLs, in a new tab or the system browser, after showing the host.
- Images load only from the configured server origin or `http(s)` URLs through `Image.network`; no `HtmlElementView`
  or `dart:js_interop` DOM injection with server data.
- No analytics, no crash reporting services, no third-party requests at runtime (CanvasKit and fonts are
  self-hosted).
- Tests never run against a production instance. The integration test harness refuses to run unless the server
  URL is `localhost` or the CI service name.

## Localization

ARB files in `lib/l10n/`, German first (the design's voice: short, friendly, du-form). Every user-visible string
goes through `AppLocalizations`. Units stay metric; numbers and dates use the active locale. Layouts are tested
with German strings at 390 px width.

## Design tokens

`docs/design/tokens.json` is the source. `tool/gen_tokens.dart` generates `lib/design/tokens.g.dart`:
a `YumdoorTokens` `ThemeExtension` with a light and dark instance (colors, text styles, spacing, radii, sizes,
shadow). `ThemeData` is built from it once. Widgets use `context.tokens.sage`, `context.tokens.spaceL` etc.
A redesign replaces `tokens.json` (and possibly component widgets in `lib/design/components/`), not feature code.

## Testing

| Kind | Where | Runs against |
|---|---|---|
| Unit | `test/unit/` | Domain services, mappers (with JSON fixtures recorded from the seeded Tandoor by `tool/record_fixtures.dart`) |
| Widget | `test/widget/` | Key screens with fake repositories via provider overrides; golden tests for cooking mode in DE at 390 px |
| Integration | `test/integration/` | Repositories against the dockerized Tandoor 2.7.12 with seed data (`flutter test --tags integration`, Dart VM, no browser, so no CORS) |

UI end-to-end tests in a browser are not part of M1.
