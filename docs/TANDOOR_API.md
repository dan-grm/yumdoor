# Tandoor API notes (verified against 2.7.12)

What Yumdoor relies on in the Tandoor API, checked against the source at tag
[`2.7.12`](https://github.com/TandoorRecipes/recipes/tree/2.7.12) (commit `53a109d`).
Paths below are relative to the Tandoor repo. When the pinned version is bumped, re-check
every section and update this file in the same PR.

"Checked on 2.6.15" marks what was measured on that version. For 2.7.12, the source changes since then were reviewed and
the integration tests run; where neither showed a difference, the note was left as it is.

## Schema

- `GET /openapi/` serves the schema (drf-spectacular, `cookbook/urls.py:125`). It is **not** under `/api/`.
  YAML by default; `?format=json` for JSON. No authentication needed (spectacular's default `SERVE_PERMISSIONS`).
- Tandoor does not commit a schema. Its own Vue client (`vue3/src/openapi/`) is generated with
  openapi-generator from this endpoint, so that generator is known to handle the schema.
- A custom post-processing hook (`cookbook/helper/drf_spectacular_hooks.py`) makes **every `id` field optional
  and writable** so nested writes work. In generated Dart code every `id` is nullable; the mappers in
  `lib/data/` turn that into non-null ids on domain models.
- **Read-only fields are declared required and non-null, but often aren't.** drf-spectacular marks every read-only
  field required. Against the seeded 2.6.15, Tandoor sends `null` for `Food.parent` and `Keyword.parent` (root
  nodes) and `User.display_name`, and leaves out `MealPlan.recipe_name` for a plan without a recipe (its source is
  `recipe.name`) and `RecipeOverview.recent` unless `num_recent` is set (it is a queryset annotation, `cookbook/helper/recipe_search.py`;
  DRF skips a read-only field whose attribute is missing). 138 read-only fields are affected, so
  `tool/generate_api.dart` makes **every read-only field optional and nullable** before generating. The committed
  schema stays as fetched.
- The schema models auth as an API key in the `Authorization` header (`ApiKeyAuth`), so the generated client
  takes the whole header value: `setApiKey('ApiKeyAuth', 'Bearer <token>')`.
- Blank-able Django URL and email fields are `oneOf: [uri/email string, empty string]` (6 fields, e.g.
  `ConnectorConfig.url`, `InviteLink.email`). `dart-dio` with built_value wraps them in a `OneOf` class.
- `makenow` on the recipe search is a boolean in the schema, but the server reads an int: the number of foods that
  may be missing (`true` means `0`, `false` or anything else that isn't a number turns the filter off;
  `RecipeSearchParams._parse_makenow`, checked on 2.6.15). `tool/generate_api.dart` patches it to an integer, so the
  generated client sends `makenow=0` for "cookable now" and `makenow=1` for "one food missing".

## Authentication

- Auth classes, tried in this order (`recipes/settings.py:447`): OAuth2 bearer token (`Authorization: Bearer <token>`),
  django-allauth's `X-Session-Token`, Django session.
- **Password login:** `POST /_allauth/app/v1/auth/login` with JSON `{username, password}`, django-allauth's headless API
  for apps. It isn't in the schema, so `TandoorAuthRepository` calls it with plain Dio. `/api-token-auth/` is gone
  since 2.7.0. Checked on 2.7.12:
  - Success: 200, `meta.session_token`. Sent as `X-Session-Token`, it works for `/api/` too. `username` also takes the
    email address.
  - Wrong credentials: **400** `{"status": 400, "errors": [{"code": "username_password_mismatch", …}]}`.
  - Limits: 5 logins per minute and IP address, then **429** `{"status": 429}` (`ACCOUNT_RATE_LIMITS`). allauth's own
    defaults also allow only 10 wrong ones per minute and IP address and 5 in 5 minutes per account; by its source
    that is a 400 with the code `too_many_login_attempts`. Yumdoor shows both as "too many attempts". Tests must log in
    sparingly.
  - **401** with `data.flows` means that the password alone isn't enough, e.g. with
    `ACCOUNT_EMAIL_VERIFICATION=mandatory` and an unconfirmed address (from the source). Yumdoor then points to Tandoor
    itself and to API tokens, as it does for accounts that only use SSO.
  - `DELETE /_allauth/app/v1/auth/session` ends the session and answers **401** when it worked. Tokens created with it
    stay valid.
  - The app endpoints ignore cookies and need no CSRF token.
- **Behind a proxy** `/_allauth/` must reach Tandoor. The limits count the client's IP address, which allauth takes from
  `X-Forwarded-For`, skipping `ALLAUTH_TRUSTED_PROXY_COUNT` (default 1) proxies. With one more proxy in front of the
  image's nginx (a tunnel, for example) everyone shares one limit unless it is set to 2 (from the source, not tried).
- Per-device tokens: with a valid token or login session, `POST /api/access-token/` `{scope: "read write", expires}` creates a new
  token. The full token is returned only within 15 seconds of creation; afterwards it is masked
  (`cookbook/serializer.py:2262`). Yumdoor uses this to get its own token per device, so logout can
  `DELETE /api/access-token/{id}/` without logging out other devices.
  - `expires` is required (400 `{"expires": ["This field is required."]}` without it). Yumdoor asks for 5 years.
  - A token can delete itself (204); afterwards it gets 403. Other tokens of the user keep working.
- A cheap request to check a token: `GET /api/user-preference/` returns a list with only the caller's own row.
- **A valid bearer token beats a session cookie** (checked on 2.7.12; it was the other way round before 2.7). If the
  browser also holds a Tandoor session (the web build shares its origin with Tandoor's UI), requests still act as
  Yumdoor's user, and unsafe ones need no CSRF token. But an **invalid** token falls back to the session, and requests act as the
  session's user. So `TandoorAuthRepository.verify` also asks without cookies (`lib/platform/cookieless_requests/`),
  at login, at every start of the web app and when it is back online. Unsafe requests then need the
  `csrftoken` cookie as `X-CSRFToken` (`lib/data/api/csrf_interceptor.dart`, `lib/platform/csrf/`). The space is taken
  from the session's user (`ScopeMiddleware`), which only matters if the two users are in different spaces. Native apps
  don't share cookies and are not affected.
- Scope check: safe methods need `read`, everything else `write` (`CustomTokenHasReadWriteScope`).
  The meal-plan endpoints also accept a `mealplan`-only scope.
- **A missing or invalid token gets 403, not 401** (checked on 2.7.12): `ScopeMiddleware`
  (`cookbook/helper/scope_middleware.py`) refuses every `/api/` request without a user, except for a few public ones. A
  valid token without permission also gets 403, so the two can't be told apart. Yumdoor treats every 401 and 403 as
  `UnauthorizedFailure` (`lib/data/api/api_failures.dart`).
- `GET /api/server-settings/current/` is public and returns `version`; used for the login version check.
  Unknown paths outside `/api/` redirect (302) to Tandoor's HTML login page (`/account/login/`), so a wrong base path gets HTML with
  status 200 after the redirect, not a 404.

## CORS and deployment

- CORS headers are sent **only for `/api/bookmarklet-import*`** (`CORS_URLS_REGEX`, `recipes/settings.py:743`),
  and this is not configurable by environment variable.
- Consequence: **the web build only works same-origin with its Tandoor server** (served from the same host, e.g.
  under `/app/`, or behind a reverse proxy that serves both). A server URL that differs from the PWA's origin
  is only usable from native builds. The login screen explains this instead of failing with an opaque
  network error.

## Recipe search

`GET /api/recipe/` (`cookbook/views/api.py:1726`, logic in `cookbook/helper/recipe_search.py`, `cookbook/managers.py`).
Paginated: `page`, `page_size` (default 25, max 100). List items use `RecipeOverview` (no steps; keywords only as
`{id, label}`). A page past the end is a 404; use `next` to know whether there is another page.

| Need | Parameters |
|---|---|
| Text | `query` (search mode and fields come from the user's `SearchPreference`; fuzzy/trigram only on Postgres) |
| Food ("contains carrots") | `foods`/`foods_or`, `foods_and`, `foods_or_not`, `foods_and_not` (ids, repeat param). `include_children` (default true) includes child foods of the food tree. |
| Keyword | `keywords`/`keywords_or`, `keywords_and`, `keywords_or_not`, `keywords_and_not` |
| Book | `books`/`books_or`, `books_and`, … (only recipes added by hand, see below) |
| Rating | `rating` (exact; `0` = unrated), `rating_gte`, `rating_lte` |
| Last cooked | `cookedon_gte`, `cookedon_lte` (dates) |
| Times cooked | `timescooked`, `timescooked_gte`, `timescooked_lte` |
| Created / updated / viewed | `createdon*`, `updatedon*`, `viewedon_gte/lte`, `createdby` |
| Cookable from on-hand foods | `makenow` (true, or an int = number of allowed missing foods) |
| Saved filter | `filter` (CustomFilter id). **Replaces every other parameter**, paging aside (see below) |
| Sort | `sort_order`: one of `score, name, lastcooked, favorite, rating, created_at, lastviewed` (prefix `-` for descending), or `random=true`. `favorite` is how often it was cooked, **not** `times_cooked` (see below) |

**Text search only matches recipe names by default.** A new user's `SearchPreference` is `plain` with `icontains`,
`trigram` and `unaccent` on `name` only and no fulltext fields (checked on a fresh 2.6.15). `query=Karotte` does not
find a recipe that only has carrots as an ingredient; "contains carrots" needs the `foods` filter.

**Every parameter is combined with AND** (checked on 2.6.15): `query=Suppe&foods_or=<Karotte>` returns only recipes
that match both, and `foods_and` with `foods_or` (or `keywords_and` with `keywords_or`) means "all of these and at
least one of those". One request cannot mean "name **or** ingredient **or** keyword", so the universal search
(`lib/domain/services/universal_search.dart`) runs three: `query=<text>`, `foods_or=<foods matching the text>` and
`keywords_or=<keywords matching the text>`, each with the user's other filters, and merges them page by page, each recipe
once: by name, rating or newest (the id) in that order over all three, otherwise name matches first. The total is counted with inclusion–exclusion (`page_size=1` requests for the
overlaps) when the results don't fit on the first pages. `foods_or` and `keywords_or` include child foods and
keywords (`include_children`), and a `RecipeOverview` has no ingredients, so a food match can't tell which of the
foods the recipe contains.

**Unknown ids** (deleted foods or keywords; `RecipeQuerySet.by_keywords`/`by_foods`, `managers.py:215`, checked on
2.6.15): `keywords_and` and `foods_and` look the ids up and filter by each object found, so an unknown id is
**ignored** and `keywords_and=<deleted>` returns every recipe. `keywords_or` and `foods_or` filter by the found set,
so an unknown id matches nothing. The recommendations search what is in season with `keywords_or` and `foods_or` for this
reason.

**Sort order** (`cookbook/helper/recipe_search.py`, `_build_sort_order`; checked on 2.6.15): `sort_order` takes a
**single** key; a second key or an unknown one (also a comma list) is a 500. Without `sort_order` the order is
`-score, name` when the search preference scores text (trigram or full text), else `name`; `score` is dropped
without a text search. `name` is `Lower(name)`. `rating`, `lastcooked` and `lastviewed` sort nulls last in both
directions and, like the filters, count only the caller's own cook logs and views. Sorting by `rating` fills in the
overview's `rating` (otherwise it can be `null`), and so do the `rating`, `rating_gte` and `rating_lte` filters
(`RecipeQuerySet.by_rating`, `managers.py:164`); `lastcooked` and `lastviewed` are not in the response.
**`times_cooked` and `-times_cooked` are a 500** (on 2.7.12 an `AttributeError`: the method they call doesn't exist),
but `favorite` and `-favorite`, new in 2.7, sort by how often the caller cooked a recipe (`with_favorite`; checked on
2.7.12 against the cook logs of two users). The count isn't in the response, so Yumdoor can't sort by it offline. There
is no tie-breaker, so recipes with the same key can move between pages. `random=true` (or `sort_order=random`) orders by `?` **on every request**: pages
overlap and some recipes never show; the universal search drops the repeats. Views are recorded only by
`POST /api/view-log/ {recipe}`, which Tandoor's web UI sends when a recipe is opened, and so does Yumdoor when it
loads a recipe. Tandoor keeps at most one view per recipe and user every 5 minutes (`ViewLogSerializer.create`), and
`GET /api/view-log/` lists only the caller's own.

**Time:** there is no parameter and no sort key for `working_time` or `waiting_time` (`recipe_search.py`, 2.6.15; an
unknown parameter is ignored). Overviews carry both, so the "Schnell" filter reads every page the rest of the search
finds, 100 recipes each, and keeps those of 1 to 30 minutes in total (`TandoorRecipeRepository._searchQuick`). For
the same reason a search with it can't be stored as a saved search.

**Times cooked:** `timescooked_lte` adds `.exclude(favorite=0)` (`managers.py:179`), so it never returns recipes
cooked 0 times; "never cooked" is `timescooked=0` (exact, which also wins over `_gte`/`_lte`). Overviews carry no cook
count, so the offline cache can only separate cooked (`lastCooked` set, filled in from the cook log when a recipe is
opened) from never cooked; "at least n times" offline shows every recipe cooked at least once.

**Created on (`createdon`, `createdon_gte`, `createdon_lte`):** dates (`YYYY-MM-DD`), compared with the day of
`created_at` in Tandoor's time zone (`created_at__date__gte`, `RecipeQuerySet.by_created_on`, `managers.py:117`;
`TIMEZONE`, default `Europe/Berlin`), not the device's. An exact `createdon` wins over the range. Overviews carry
`created_at`. Checked on 2.6.15. The recommendations' "newly added" rule uses `createdon_gte` with `timescooked=0`.

**Cookable (`makenow`):** a recipe matches if at most `makenow` of its distinct foods are missing
(`RecipeQuerySet.cookable`, `managers.py:377`). A food counts as there if anyone in the user's household has it on
hand (or it is in a household inventory), if a substitute is on hand, through `substitute_children`/
`substitute_siblings`, or if it is `ignore_shopping` (and not itself a recipe). A user without a space membership
gets no results. Checked on 2.6.15 with `makenow=0` and `makenow=1`. Offline, Yumdoor counts the `food_onhand`
flags stored with each recipe and ignores substitutes.

**Books (`books_or`):** matches recipes added to any of the books (`RecipeBookEntry`, `managers.py:243`).
A dynamic book's saved filter (`RecipeBook.filter`) is **not** applied, so it only finds the recipes added to it by
hand (checked on 2.6.15). Tandoor's own book page shows both: the entries, then every recipe the filter finds
(`vue3/src/pages/BookViewPage.vue`). A dynamic book that has no entries finds nothing with `books_or`
(issue #71). `GET /api/recipe-book/` lists only books the user created or that are shared with them (paginated),
each with its `filter` (`id`, `name`, `search`) or `null`. Book entries aren't stored offline, so an offline book
filter finds nothing.

**Saved filters (`filter=<id>`)** replace the request's parameters with the filter's `search`, a JSON object of
search parameters (`{"keywords_or": [3], "version": "2"}`, `_resolve_params` in
`cookbook/helper/recipe_search.py`). Every other parameter except `page`/`page_size` is ignored: `filter=1&query=x`
returns the same as `filter=1` (checked on 2.6.15). It is ignored if the user can't see the filter (not the
creator, not shared with them, not on a book shared with them). So Yumdoor never sends `filter` for a dynamic
book. It reads the book's filter (`GET /api/recipe-book/<id>/`, once per search) and sends the decoded `search`
parameters next to its own, without the ones that only order or pin (`sort_order`, `random`, `new`, `num_recent`,
`version`). `keywords`, `foods` and `books` are read only when `keywords_or` (and so on) is missing, so they count
as the same parameter. Where both use the same parameter (Yumdoor's `keywords_or` for search text, say), or an
exact value and a range of the same field (`timescooked` and `rating` win over their `_gte`/`_lte`, checked on
2.6.15), it sends its own and keeps only the recipes whose ids the saved search finds on its own. It does the same
if the saved search has `include_children: false`, which would change Yumdoor's food and keyword parameters too.
Loading those ids takes one request per 100 recipes the saved search finds (sorted by `created_at`, as names can
tie). When Yumdoor's parameters are much broader than the saved search, most pages filtered that way come back
empty. The union of a book's entries and its filter needs separate searches: the universal search runs each of its
searches (name, foods, keywords) once more per selected book and merges them.

### Saved searches

`/api/custom-filter/` (`CustomFilterViewSet`, `cookbook/views/api.py:2615`; checked on 2.6.15): `{id, name, search,
shared, created_by}`, paginated. `search` is a JSON **string** of search parameters. The list holds the filters the
user created or that are shared with them (`shared`, a list of users), dynamic books' filters included (they are
the same model). The permission is `CustomIsOwner`: only the **creator** can retrieve, change or delete one by id;
someone it is shared with gets **403** even for `GET /api/custom-filter/<id>/`, but can list it and search with it.
So Yumdoor reads a filter's `search` from the list. `type` exists on the model but not in the serializer. The list
is ordered by id. **Names are unique per space** (`cf_unique_name_per_space`), including filters the user can't
see: a taken name is a **500** (`IntegrityError`), not a validation error. Yumdoor refuses the names it can see and
explains a 500 on save or rename as a probably taken name.

Tandoor's search page (`vue3/src/pages/SearchPage.vue`) saves the parameters that differ from their defaults, in
snake case, plus `"version": "2"`: `query`, `keywords`/`keywords_and`/…, `foods…`, `books…`, `units`,
`rating`/`rating_gte`/`rating_lte`, `timescooked…`, `makenow` (`"true"`), `cookedon_gte`/`_lte` (a JSON date-time
of local midnight, e.g. `2026-10-31T23:00:00.000Z`), `createdby`, `sort_order` (`random` is a sort order there),
`include_children`. A filter without `version` is in the 1.x format, which the page converts on load. Yumdoor
writes the same format, so its saved searches open in Tandoor: `query`, `foods_and`, `keywords_and`, `books`,
`rating_gte`, `cookedon_lte` (`YYYY-MM-DD`), `timescooked: 0` or `timescooked_gte`, `makenow` (`"true"` for
cookable now, as the search page reads it; else the number of missing foods), `createdby`, `sort_order` (`-score` for relevance) and `version`. Yumdoor's search text matches ingredients
and keywords too; saved, it is `query`, which Tandoor matches by name only.

A saved search whose parameters all have a chip in Yumdoor is applied as chips (a single "any of" food or keyword
counts as one chip). Otherwise it is applied the way a dynamic book's is: its parameters are sent next to Yumdoor's
own (never as `filter=<id>`, which drops every other parameter), and where they clash, only the recipes the saved
search finds on its own are kept (see above). Applying both a saved search and a dynamic book works the same way;
the book's parameters go first. A saved search's own parameters never clash with each other (`timescooked` and
`timescooked_gte` together are sent as they are; Tandoor lets the exact one win).

Writing a book with a nested `filter` object (`POST`/`PATCH /api/recipe-book/`) **updates that CustomFilter**
with the fields given (`WritableNestedModelSerializer`). A POST needs (and overwrites) its `name` and `search`; a PATCH
with only `{"id": …}` attaches it unchanged (see [Recipe books](#recipe-books)).

**Creator (`createdby`):** one user id, exact. `GET /api/user/` lists every user of the space, **not paginated**
(a plain array).

**Mismatch with our assumption:** `rating`, `lastcooked` and `timescooked` are computed **only from the requesting
user's own cook logs** (`managers.py:51-75`), not the household's or the space's. "Highly rated" in search means
"rated highly by me". Recommendations that need other people's ratings or cooking history read `/api/cook-log/`
directly.

Food and keyword pickers use `GET /api/food/?query=` and `GET /api/keyword/?query=` (trees; `root`, `tree` params).
`query` matches `name` with `icontains` (plus `unaccent` if the search preference has it on that model), names
starting with the text first; the plural name is not searched (`Karotten` doesn't find `Karotte`). **With a fuzzy
search preference** (`lookup`, or `trigram` on the model) it doesn't filter at all and only orders by trigram
similarity (`FuzzyFilterMixin`, `cookbook/views/api.py:289`), so `query=Karotte` can return `Kartoffel`. The
universal search keeps only foods and keywords whose name contains the text.
`parent` is read-only (also on create); the tree is changed with `PUT /api/food/{id}/move/{parent_id}/` (`0` = root,
see [Shopping items](#shopping-items)).
`POST /api/food/`, `/api/keyword/`, `/api/unit/` and the nested writes in a recipe are get-or-create **by name**,
ignoring case (foods and units also match the plural name; keywords go through `TreeManager.get_or_create`,
`cookbook/models.py:73`, which uses `name__iexact`): if the name exists, the existing object is returned and the
other fields in the request are ignored. The status is `201` either way, so the response doesn't say whether
anything was created. A new unit gets its name as plural name too (`serializer.py:745`). The unit list
(`GET /api/unit/?query=`) uses the same `FuzzyFilterMixin` as foods and keywords; Yumdoor's unit autocomplete
keeps only units whose name contains the text and asks for the maximum page size (`200`) when there
is a text, since fuzzy ordering of a short text puts matches anywhere in the list.

### Season settings

Tandoor has no place for settings of other apps: `UserPreference` has only its own fields (`cookbook/models.py:481`).
A `CustomFilter` is per user (`created_by`), readable on every device, and its `search` takes any text, so Yumdoor
keeps the season settings in one: `{"yumdoor_season": {"4": {"foods": {"12": "Spargel"}, "removed_keywords":
["ostern"]}}, "version": "2"}`, named `Yumdoor Saison #<user id>` (names are unique per space). Yumdoor finds it by
the key, not the name, and leaves it out of the saved searches. In Tandoor's own search page it shows up as a saved
search without filters; deleting it there resets the seasons. If a search was saved over
it there, Yumdoor leaves that alone and creates one with another name. Checked on 2.6.15.

## Recipe detail and step text

- `GET /api/recipe/{id}/` returns steps, and each step has its **own** `ingredients` list, which matches
  "ingredients per step" in cooking mode directly. `Step.time` is an explicit duration in minutes (use it as a
  timer in addition to durations detected in the text).
- `Recipe.servings` is the base for scaling. `Ingredient` has `amount`, `no_amount`, `is_header`, `unit`, `food`,
  `note` and `original_text`; there are no plural flags in 2.6.15 (`Food` and `Unit` have `plural_name`). A header
  ingredient has its title in `note`, no food or unit, and `no_amount` set.
- Empty text fields come as `""` rather than `null` (`description`, `servings_text`, `note`).
  `User.display_name` is first and last name joined by a space, so it can end in one ("Anna ").
- **Do not use `instructions_markdown`.** It is server-rendered HTML that contains Vue-only custom elements
  (`<scalable-number>`, `<plural-name>`, `cookbook/helper/template_helper.py`). Render the raw `instruction`
  ourselves with a safe Markdown renderer.
- Step text can contain Jinja templates: `{{ ingredients[0] }}`, `{{ ingredients[0].amount }}`, `.unit`, `.food`,
  `.note`, and `{{ scale(100) }}`. Yumdoor implements this small subset in the domain layer (pure Dart,
  no template execution) so the values scale with servings. Unknown template syntax is shown as plain text.
  - `ingredients[n]` indexes the step's ingredients in `['order', 'pk']` order, **headers included**; a header
    renders as empty text (verified on 2.6.15). `ingredients[n]` alone is `amount unit food`, without the note.
  - Tandoor replaces the **whole step** with "Could not parse template code" on a Jinja error and strips every
    leftover `{` and `}`. Yumdoor keeps the step and shows unknown expressions as written instead.
- Same for `MealPlan.note_markdown`: use `note`, not the HTML.
- Images: `PUT /api/recipe/{id}/image/`, see [Recipe images](#recipe-images).

## Recipe images

`PUT /api/recipe/{id}/image/` (`RecipeViewSet.image`, `cookbook/views/api.py:1859`; `RecipeImageSerializer`,
`cookbook/serializer.py:1491`; `cookbook/helper/image_processing.py`). Verified on 2.6.15:

- **Multipart only** (`MultiPartParser`); JSON is a 415. The file goes in `image`; `image_url` instead makes the
  server download it. The generated client types `image` as a string, so Yumdoor sends the form with plain Dio
  (`TandoorRecipeRepository.uploadImage`).
- **Formats:** the file name must end in `.jpg`, `.jpeg`, `.png`, `.webp` or `.gif` (any case); without one, or
  with another (`photo.heic`), it's a 400 from Django's `ImageField`. The content must be an image Pillow can
  open, else 400 ("Upload a valid image"). Since 2.7.10 the content decides: anything but JPEG, PNG, WebP or GIF, or an
  image of **more than 15 megapixels**, is a **400** `{"error": true, "msg": "Unsupported image type."}` and leaves the old
  image. A PNG named `.jpg` is accepted and stored as PNG. Yumdoor sniffs the
  type from the content and sends a matching name (`PickedImage.fileName`).
- **Size:** Tandoor has no limit of its own; the nginx in the official image allows 512 MB. A reverse proxy in
  front of it often allows less (nginx's default is 1 MB) and answers **413**, which Yumdoor explains as "too large
  for the server". Such a proxy may also close the connection while the body is still being sent, so the client
  sees a reset rather than the 413 (`connectionError` on the web, a `SocketException` on native). An upload that
  ends without an answer is an `UploadInterruptedFailure`, and the editor names the size as a likely cause. Yumdoor
  therefore shrinks photos before the upload to at most 2048 px and, if possible, 900 KB (`ImageProcessor`); it accepts files up to
  50 MiB (`maxImageBytes`).
- **Processing:** files over 500 KB are scaled to **1020 px wide** (aspect kept, also upscaled if narrower; JPEG at
  quality 90, EXIF orientation applied). Smaller ones are re-encoded without metadata. Animated GIFs stay animated.
  A 6 MB 3000×2000 JPEG came back as 1020×680, 360 KB.
- **Response:** 200 with `{"image": "/media/recipes/<uuid>_<id>.<ext>", "image_url": null}`, the path relative to
  the server's origin (whatever `MEDIA_URL` makes it); `GET /api/recipe/{id}/` has the same path as an absolute URL
  (`build_absolute_uri`). Yumdoor resolves the path against the server URL instead of fetching the recipe again. Every upload gets a
  new file name, so cached copies never go stale. Media under `/media/` is served without authentication.
- **From a URL:** with `image_url` the server loads the image itself. If it can't, it answers 200 with
  `"image": null`, and the recipe has no photo afterwards. If it loads something it doesn't take (see Formats), it's the
  400, and the old photo stays; `TandoorRecipeRepository.importImage` then removes it, so both end the same way.
- **Removing:** a PUT with an empty form (no `image`, no `image_url`) sets the image to `null` (200). An `image`
  field with an empty value is a **500**.
- **Permissions:** like a recipe update: 403 for a user who may not change the recipe (also for someone else's
  private recipe), 404 for a recipe that doesn't exist.

## Recipe writes

`POST /api/recipe/` creates a recipe, `PATCH /api/recipe/{id}/` changes one, both with steps, ingredients, foods,
units and keywords nested in the body. `RecipeSerializer` and the nested serializers are drf-writable-nested
(0.7.2) `WritableNestedModelSerializer`s (`cookbook/serializer.py:71`, `:1054`, `:1193`). Verified on 2.6.15:

- **Required:** `name` and `steps` on create (`steps` may be one empty step, not missing). A new step needs
  `ingredients` (may be `[]`); a new ingredient needs `food`, `unit` (both may be `null`) and `amount`. A PATCH
  needs nothing; fields it leaves out keep their value.
- **Nested lists are matched by `id`.** An item with an `id` updates that step, ingredient or keyword; one
  without is created. Items left out of a list that is sent are **removed from the recipe but not deleted**: steps
  and ingredients are many-to-many, so drf-writable-nested only removes the link (`mixins.py:298`). They stay in the
  database as orphans; the API no longer finds them (404). A list that isn't sent at all is left alone.
- **Partial all the way down.** On a PATCH, nested items that have an `id` are updated partially too
  (`mixins.py:85`), so a step sent as `{id, name, instruction, time, order, ingredients}` keeps its
  `step_recipe` (sub-recipe), `file`, `show_as_header` and `show_ingredients_table`. New items are created with
  model defaults: `show_as_header` and `show_ingredients_table` `true`, `time` and `order` `0`, `note` `null`.
- **`order`** is stored as sent and nothing renumbers it. Steps and ingredients come back sorted by
  `['order', 'pk']` (`cookbook/models.py:957`, `:986`), so a save sends every item's position as its `order`.
- **`original_text`** is kept only when an ingredient is created; an update drops it (`serializer.py:1009`).
- **Foods, units and keywords are get-or-create by name** when sent without an `id`: keywords by name
  (`serializer.py:725`; on the PostgreSQL setup `{"name": "backen"}` found "Backen"), units by name or plural name ignoring case (`:747`), foods by name or plural name
  ignoring case (`:922`; `{"name": "karotte"}` finds "Karotte"). **With an `id` they are updated**: the
  name sent renames the food, unit or keyword everywhere it is used, so send the current name. A unit with an `id`
  but no `name` is a 500 (`UnitSerializer.update` reads `name`).
- **What a PATCH keeps when left out:** `nutrition`, `properties`, `private`, `shared`, `internal`,
  `show_ingredient_overview`, `image` and so on. An empty `source_url` (`""`) clears it; `null` fields are
  left out by the generated client.
- **`internal`** defaults to `false` through the API; Tandoor's own editor sets it to `true` on recipes it
  creates (`vue3/src/components/model_editors/RecipeEditor.vue`), and Yumdoor does the same.
- The PATCH response is the saved recipe in the same shape as `GET /api/recipe/{id}/`, so no second request is
  needed. `food_properties` is `{}` in the create response.
- A private recipe (`private: true`) is invisible to other users of the space (403 by id, absent from searches)
  unless they are in `shared`. The integration tests rely on that to keep their recipes out of other tests.

**What Yumdoor sends** (`lib/data/mappers/recipe_draft_mapper.dart`): on update a PATCH with `name`,
`description`, `servings`, `servings_text`, `working_time`, `waiting_time`, `source_url`, `keywords` and `steps`;
each step with `id` (if saved), `name`, `instruction`, `time`, `order` and `ingredients`; each ingredient with
`id` (if saved), `food` and `unit` as `{id?, name}`, `amount`, `no_amount`, `is_header`, `note`, `order` and
`original_text` (and `checked: false`, a default of the generated client; read-only on the server).
Everything else of the recipe, its steps and its ingredients is left out and so survives a save.
On create the same without step and ingredient ids (a draft made from another recipe would otherwise share its
steps and ingredients) plus `internal: true`.

## Deleting a recipe

`DELETE /api/recipe/{id}/` (verified on 2.6.15, models in `cookbook/models.py`):

- **204** on success; **404** for a recipe that doesn't exist; **403** for a user who may not change it.
- **Deleted with it** (`on_delete=CASCADE`): the recipe's cook log entries, view log, meal plans, book entries
  (`RecipeBookEntry`), shopping list recipes and the shopping entries built from them (`ShoppingListRecipe`, its
  `entries`), share links and comments. Checked: after the DELETE a cook log and a meal plan of the recipe are gone
  (404 / empty list). Dynamic books and saved filters only store a search, so nothing is left to delete there.
- **Not deleted:** the steps and ingredients (many-to-many, they stay as orphans, like recipe writes), foods, units,
  keywords, and the image file.
- **A recipe used as a step of another recipe** (`Step.step_recipe`, `on_delete=PROTECT`) can't be deleted: the
  server answers **500** (an unhandled `ProtectedError`). Because the steps of a deleted or edited recipe stay in
  the database as orphans, the recipe stays undeletable even after the other recipe is deleted or changed. Yumdoor
  shows a hint for a 500 on delete.

## Cook log (ratings, comments, feed)

- `CookLog` fields: `recipe`, `servings` (decimal since 2.7, 4 places, nullable), `rating` (integer, nullable), `comment` (text,
  nullable), `created_by`, `created_at` (settable, defaults to now) (`cookbook/models.py:1489`).
  `POST /api/cook-log/` with `{recipe, servings, rating?, comment?}` creates an entry for the caller (201).
- **`rating` is not validated:** the server stores any integer (`6` and `0` are accepted). Yumdoor only sends 1–5
  (`NewCookLog`).
- `GET /api/cook-log/` returns the **whole space**, readable by every member; only the owner or an admin may
  edit or delete (others get 403). The only filter is `recipe`. Ordering is by **id ascending** with no ordering
  parameter, so a newest-first feed reads `count` and then fetches pages from the end. `page_size` max 200.
- **Recent activity** (`CookLogRepository.recent`, checked on 2.6.15; `CookLogViewSet` in `cookbook/views/api.py`,
  `CookLog` in `cookbook/models.py:1489`):
  - The order is `Meta.ordering = ('pk',)`; `DefaultPagination` takes 50 by default and silently caps `page_size` at
    200. A page past the end is a **404** (`Invalid page.`). Reading from the end costs one extra request for the
    count (Yumdoor reads page 1 with its page size, which is the whole log in small spaces) and an `OFFSET` query
    per page, which is cheap at the sizes a household reaches. Yumdoor reads at most the 5 newest pages of 100
    by the count, stopping early at the limit or at a full page entirely before `since`. Pages shift when entries are
    added or deleted between requests: Yumdoor reads one page past the counted end if the last one has a `next`,
    skips a page that is gone and drops entries it already has.
  - `created_at` is settable, so ids and dates disagree (the seed backdates its entries). Yumdoor sorts the pages it
    read by `created_at`; an entry created long ago with a newer date than everything on those pages is missed.
  - Entries carry only the recipe **id** and the author as a nested user (`display_name`). There is no way to load
    several recipes by id (the recipe list has no id filter), so Yumdoor loads each recipe it shows once
    (`GET /api/recipe/<id>/`), or takes the copy stored for offline use.
  - A **deleted recipe or user** leaves nothing behind: `recipe` and `created_by` are `on_delete=CASCADE`, so their
    entries are gone from the list (checked: the count drops after deleting a recipe).
  - Entries of **someone else's private recipe** are left out by Tandoor since 2.7 (`CookLogViewSet.get_queryset`).
    `GET /api/recipe/<id>/` answers **403** to everyone but its author and the users it is shared with; Yumdoor
    leaves out entries whose recipe it can't load.
- **Feed** (`CookLogRepository.feed`): reads pages of 25 from the end, as `recent` does, until it has 20 entries
  it can show, and returns a cursor with the next page number and the lowest id shown. New entries get higher ids
  and land after the pages already read; a deletion moves the later entries one place towards page 1, so the next
  page may repeat entries already shown (dropped by the id) but never skips one. Entries are sorted by
  `created_at` within each feed page only, so an entry logged later with an old date appears on the page of when it
  was logged, at the bottom. Own entries are included. One call reads at most 8 pages (a log of mostly private
  recipes) and leaves the rest to the cursor, so a page can be empty with a cursor. A recipe the server failed to
  send is asked for once more before its entries are left out, and again on the next call.
- **History** (`CookLogRepository.history`): `GET /api/cook-log/?recipe=<id>` with `page_size=200`, all pages, sorted
  by `created_at` on the client. With more than one page it reads from the counted last page (and any after
  it, entries logged meanwhile) back to page 1, so a deletion meanwhile can only repeat an entry (dropped by id),
  not skip one.
- **Editing** (checked on 2.6.15): `PATCH /api/cook-log/<id>/` changes only the fields sent. `servings`, `rating`
  and `comment` are cleared with an explicit `null` (the generated `PatchedCookLog` leaves `null` out, so Yumdoor
  sends JSON through Dio); `comment: ""` is stored as `""`. `created_at` is settable on create and PATCH, with no
  range check: `1990-01-01` and `2099-01-01` are both accepted, a time without zone is read in the server's time
  zone (Yumdoor always sends UTC), and responses carry the server's zone offset. `created_by` is read-only;
  `recipe` can be changed (Yumdoor never sends it). Someone else's entry gets **403**, except for space admins,
  who may edit and delete anyone's. Yumdoor lets everyone, admins included, edit and delete only their own: it
  reads the entry first and throws `UnauthorizedFailure` itself. Changing `created_at` doesn't change the id, so
  the entry keeps its place in the id-ordered list.
- **`last_cooked` on recipes is always `null`** in 2.7.12, in the list and the detail: the queryset annotates
  `lastcooked` (`managers.py:60`), but `RecipeSerializer` reads `last_cooked`. The `cookedon_*` filters and the
  `lastcooked` sort order work. Yumdoor reads the recipe's cook log instead (`GET /api/cook-log/?recipe=<id>`,
  newest pages first, at most 300 entries back) and takes the caller's newest `created_at`. It stops at a page with
  their entries that has nothing newer than the pages before, not at the first, since a backdated entry can sit
  on a newer page; search results have no
  last-cooked date. `rating` on recipes works (the caller's own average).
- There is no "current user" endpoint. `GET /api/user-preference/` returns only the caller's own preferences
  (`views/api.py:795`), each with the `user`, for every user.
- The legacy `Comment` model has no API in v2. Comments live in `CookLog.comment`, as assumed.
- **Mismatch with the mockups:** CookLog has **no image field**. Screen 08 ("Fertig gekocht") shows a photo; that
  is not possible in 2.7.12 without a workaround, so Yumdoor drops the photo (see the roadmap, M2).

## Households, meal plans and sharing

- **Mismatch with our assumption:** meal-plan "sharing" in v2 is **household-based**. `MealPlan` still has a `shared`
  many-to-many field, but the serializer does not expose it and the queryset ignores it. A user sees meal plans
  created by themselves and by anyone in their household (`cookbook/views/api.py:1507`). There is nothing to
  configure per plan.
- Same for shopping list entries and shopping-list recipes: visible to the creator and their household.
- A **normal user cannot list household members.** `/api/household/` is space-owner only, and `/api/user-space/`
  returns only the caller's own row for non-admins (that row does include their `household`). `/api/user/` lists all
  users in the space without household information. "What my household cooked" can only be approximated
  (see `docs/ARCHITECTURE.md`, Recommendations).

## Meal plans

Checked on 2.6.15 (`MealPlanViewSet` in `cookbook/views/api.py`, `MealPlanSerializer` in `cookbook/serializer.py`).
Yumdoor's side is `lib/data/repositories/tandoor_meal_plan_repository.dart` and `lib/data/mappers/meal_plan_mapper.dart`.

- `GET /api/meal-plan/?from_date=&to_date=&meal_type=` (paginated: `{count, results}`, `page_size` up to 200).
  Ordered by id, so paging is stable.
  Fields: `recipe` (a `RecipeOverview` or `null`), `title` (`""` if not set, at most 64 characters), `servings`
  (decimal: at most 4 decimal places and 8 digits, more gets 400),
  `note`, `from_date`, `to_date` (datetimes), `meal_type` (nested), `created_by` (a user **id**, not an object),
  `shopping` (read-only: it has a `ShoppingListRecipe`), `addshopping` (write-only). `recipe_name` is left out
  entirely for a plan without a recipe.
- **The date filter only looks at `to_date`**, as the server's calendar day (`to_date__date__gte=from_date` and
  `to_date__date__lte=to_date`). Defaults without the parameters: today − 90 days to today + 360 days. A plan over
  several days is therefore returned only by a query whose range contains its **last** day: a plan from Saturday
  to Sunday is missing from a query for Saturday alone. Yumdoor asks for two more days before the range (time zones can
  differ by up to 26 hours) and 33 more after it, then keeps the plans that overlap the range on the device's calendar.
- **Time zones:** datetimes are stored with a time zone and returned in the server's `TIME_ZONE`
  (default `Europe/Berlin`, `TZ`/`TIMEZONE` env), e.g. `2026-11-16T18:30:00+01:00`. A datetime without an offset is
  read as server time. On **create** only, a datetime that is exactly midnight in server time gets the meal type's
  `time` (noon without one): `from_date: "2026-11-23T00:00:00"` (what the seed sends) becomes 12:30 for a
  "Mittagessen" at 12:30. Midnight UTC is 01:00 in Berlin, so it is kept as 01:00. Update never applies a time.
  Tandoor's own frontend works in the browser's time zone: it puts the meal type's time on the chosen day locally
  and sends UTC. Yumdoor does the same, and a plan is on the day its datetime falls on in the device's time zone.
  If that local time happens to be midnight on the server, the create moves it to another day; Yumdoor then PATCHes
  the dates it sent.
  The generated client parses datetimes to UTC and can only send UTC, so the server's offset is not kept.
- `to_date` is optional on create (defaults to `from_date`), `meal_type` is required (400 without it). Recipe and
  meal type may be sent as plain ids (`"recipe": 12, "meal_type": 3`) on create and update; a nested recipe needs
  `name` but is not changed by it.
- **Gotcha: a nested `meal_type` renames the meal type.** `{"meal_type": {"id": 3, "name": "x"}}` in a meal plan
  PATCH saves "x" as that meal type's name for the whole space (writable nested serializer). Yumdoor sends the id
  only, through Dio, because the generated `MealPlan` can't leave out `name`.
- **Gotcha: PATCH without `servings` fails with 500** for a plan on the shopping list
  (`MealPlanSerializer.update` reads `validated_data['servings']` to rescale its entries). Always send `servings`.
- Permissions: the creator and their household can read, change and delete a plan (`CustomIsOwner |
  CustomIsHousehold`). A user without a household, like the seed's `admin`, sees only their own.
- **Deleting a plan deletes its shopping list recipe and that recipe's entries** (`ShoppingListRecipe.mealplan` and
  `ShoppingListEntry.list_recipe` are `on_delete=CASCADE`; checked: after the DELETE both are gone, loose entries
  stay).

### Meal types

- `GET /api/meal-type/` (paginated) returns **every meal type of the space**, whoever created it, ordered by
  `time`, then id; Yumdoor sorts the usual meals first (breakfast, lunch, dinner, snack, known by their
  names), then by `order` and name. Fields: `name`, `order` (int, default 0), `color`
  (`#rrggbb` or `null`), `time` (`HH:MM:SS` or `null`), `created_by` (id). `name` has at most 128 characters. Any
  member can use any type.
- `POST /api/meal-type/ {name}` trims the name and returns an existing type only if **the same user** created one
  with that name (case-insensitive). Names are unique per space, but case-sensitively: Ben creating "abendessen"
  next to Anna's "Abendessen" gets a second type, and creating "Abendessen" fails with 500 (unique constraint).
  Yumdoor checks the list first and returns the existing one.

## On-hand foods

- `Food.food_onhand` is a boolean that is true if **any household member** has marked the food on hand
  (`CustomOnHandField`, `cookbook/serializer.py:233`). Writing it via `PATCH /api/food/{id}/ {food_onhand}` (no
  other field needed) sets or clears it for the whole household; checked on 2.6.15, the other member sees the
  change at once. Clearing removes every household member, whoever set it. An unknown food gets 404.
- `Food.ignore_shopping` marks foods that never go on the list (salt, water).
- Side effect: if the user preference `shopping_add_onhand` is on, checking a shopping entry marks its food on hand
  for the household, and unchecking clears it. **Gotcha:** `ShoppingListEntrySerializer.update` clears on-hand
  whenever `checked` is missing or false in a PATCH (`serializer.py:1602`). Use the bulk endpoint for checking off,
  and include `checked` in every entry PATCH.
- Yumdoor uses the flag as a tag, "Normalerweise zuhause" (usually at home), not as a stock. So checking off must
  not touch it: before the first check-off of a session it turns `shopping_add_onhand` off for the user
  (`PATCH /api/user-preference/{user}/ {shopping_add_onhand: false}`, no other field needed) if it is on.
- Setting or clearing the flag changes nothing on the shopping list: open entries stay open, with the same amount
  and `updated_at`, for every household member. With the preference off, neither the bulk check-off nor a PATCH of
  an entry changes the flag. Checked on 2.6.15.

## Vegan and vegetarian foods

Tandoor has no field for this. Yumdoor classifies each **food** with a property (`FoodRepository.setDiet`,
`lib/data/mappers/diet_mapper.dart`) and works out from it which recipes are vegan or vegetarian. Checked on 2.6.15
as a normal user, unless it says otherwise:

- **The property type is recognized by a marker in its `description`**, `[yumdoor:diet]`, not by its name ("Vegan/Vegetarisch
  (Yumdoor)", the same in every language). `property_amount` is 1 = vegan, 2 = vegetarian, 3 = neither; no property
  (or another value) means nobody classified the food. It applies to the whole space.
- `POST /api/property-type/` gets or creates by name, ignoring case, so two devices can't create two types. Guests get
  403 for `/api/property-type/`, `/api/ingredient/` and food writes; they can read foods, so the search works for them
  (by the source).
- `GET /api/food/` and the foods in a recipe include `properties`. **A PATCH of a food with `properties` replaces the
  whole list**: Yumdoor reads the food first and sends the other properties back with their ids. Other fields
  (on hand, category) stay. `properties: []` only unlinks them; the `Property` rows stay. Saving a recipe leaves the
  properties of its foods alone.
- **Deleting a property type that is in use is a 500** (`PROTECT`): its rows (`DELETE /api/property/{id}/`) go first.
- Every property type shows up in Tandoor's own app and in a recipe's `food_properties`, added up like nutrition.
- **The recipe search can't filter by it.** `foods_or_not` with all foods that don't suit leaves out the right
  recipes, but a request line may have 4094 characters (230 four-digit ids are a 400, 600 a 414), and there is no POST.
  `filter=<id>` of a saved search has no such limit but ignores all other parameters. So Yumdoor
  (`lib/data/repositories/recipe_diets.dart`) asks for the recipes with foods of each kind, `foods_or=<ids>` in
  batches, keeps their ids for 5 minutes or until a recipe or food is changed, and leaves the others out of the
  results. `RecipeOverview` has no foods. Like the quick filter, a search then reads every page.
- These requests send `include_children=false`, which applies to every food parameter of a request: otherwise "Milch"
  would also rule out recipes with its child "Hafermilch".
- **A step that embeds another recipe** (`step_recipe`) isn't looked into: only the recipe's own ingredients count.
  A food that is itself a recipe counts by its own classification.
- `GET /api/ingredient/?simple=true` (`simple` isn't in the schema) lists all ingredients of recipes the user can see
  with `{id, name, plural_name}` of the food, about 0.3 KB each; without it 1 KB, with `used_in_recipes`. Yumdoor
  counts them to list the most used foods first, and only those some recipe has.

## Meal plan → shopping list

There are two server paths and one client path:

1. Creating a meal plan with `addshopping: true` makes the server add the recipe's ingredients. It honors the
   **creator's** preferences `mealplan_autoexclude_onhand` (default true) and `mealplan_autoinclude_related`, and
   skips `ignore_shopping` foods. Updating a meal plan's servings rescales its linked entries,
   but only those of its oldest `ShoppingListRecipe` (see Notes in [Shopping list](#shopping-list)).
2. `PUT /api/recipe/{id}/shopping/` exists, but its `mealplan` argument is read from raw request data (not in the
   schema) and an integer id does not work (`shopping_helper.py:48`). Do not use it for meal plans.
3. What Tandoor's own Vue frontend does, and what Yumdoor does:
   compute the entries client-side (scale by servings, skip `food_onhand` and `ignore_shopping`), then
   `POST /api/shopping-list-recipe/ {recipe, servings, mealplan}` followed by
   `POST /api/shopping-list-recipe/{id}/bulk_create_entries/ {entries: [{amount, food_id, unit_id, ingredient_id}], shopping_lists_ids}`.
   `shopping_lists_ids` is optional in the schema, but the view reads it unconditionally
   (`ShoppingListRecipeViewSet.bulk_create_entries`), so always send it (`[]` for none): without it, it's a 500.

Checked on 2.6.15 (Yumdoor's side is `TandoorShoppingRepository.addRecipe`):

- The meal plan's `shopping` flag means "has a `ShoppingListRecipe`", nothing more. It is true as soon as the
  `ShoppingListRecipe` exists, before any entries, and **stays true when all its entries are deleted** (the
  `ShoppingListRecipe` remains, invisible in the list). Deleting the `ShoppingListRecipe`
  (`DELETE /api/shopping-list-recipe/{id}/`, only its creator; 403 for the household) deletes its entries and clears
  the flag. **It can't be unlinked any more:** on 2.7.12, `mealplan: null` in a POST or PATCH is a **500**
  (`validate_mealplan` reads the creator of `None`). Leave `mealplan` out when there is no plan.
  Yumdoor deletes the `ShoppingListRecipe` again when `bulk_create_entries` fails. After deleting entries of a meal
  plan it checks `GET /api/shopping-list-entry/?mealplan=<id>` and, when nothing is left, deletes the plan's
  `ShoppingListRecipe`s (`GET /api/shopping-list-recipe/?mealplan=<id>`). The count only covers what the caller's list
  shows, so this also deletes entries checked off longer ago than their `shopping_recent_days`. A recipe added without a meal plan keeps an empty `ShoppingListRecipe`; it does no harm.
- `bulk_create_entries` answers 200 with the request echoed, not the created entries. Entries with an unknown
  food, unit or ingredient, or without a food, are **skipped silently** (a 500 before 2.7).
  Yumdoor therefore reads the recipe first and adds nothing if its ingredients have changed.
- `servings` and entry `amount`s are rounded to 4 decimal places by the server; more is not an error.

Each meal plan becomes its own `ShoppingListRecipe` with one entry per ingredient. The server does **not** merge
amounts across recipes; merging per food and unit for display is our job. "Add the week" skips meal plans whose
`shopping` flag is already true, to avoid duplicates.

## Shopping list

- `GET /api/shopping-list-entry/`: entries created by the user or anyone in their household
  (`ShoppingListEntryViewSet.get_queryset`, `cookbook/views/api.py:2352`), unchecked ones plus those completed
  within the user's `shopping_recent_days` (max 14), ordered by id. Each entry embeds `food` (with
  `supermarket_category`, no on-hand flag), `unit` (`null` for none), `created_by` and `list_recipe_data`: `null`
  for an item added by hand, else the `ShoppingListRecipe` with `recipe_data`, `servings` and `meal_plan_data`
  (its `name` is empty; the recipe has the name). A user without a household, like the seed's `admin`, sees only
  their own entries.
- **Capped at 1000 rows**, before pagination (`queryset[:1000]`, `max_page_size` 200): `count` is then exactly
  1000 and the **oldest** 1000 entries come back, so the newest are missing. Checked on 2.6.15 with 1024 entries.
  Yumdoor reports such a list as truncated.
- The page response has a `timestamp` (server time, taken after the query ran).
- `updated_after` (incremental sync) filters `updated_at >= value`, on top of the filters above. Checked on 2.6.15:
  - It returns entries created, changed, checked or unchecked by **anyone in the household** since then (the bulk
    endpoint sets `updated_at`).
  - **Deleted entries are not reported** (they are deleted from the database), and neither are checked entries
    that drop out of the recent days. A client needs a full read now and then.
  - Format: Django's `parse_datetime`, ISO 8601 with an offset: `2026-11-20T09:27:06.742162Z`, `…+00:00`, or with
    milliseconds. **A time without an offset is read in the server's time zone** (`TIME_ZONE`, Europe/Berlin by
    default); a date alone works as midnight there. Send UTC with `Z`.
  - **An unparsable value is ignored silently** (the exception is caught and printed) and the full list comes back.
    That includes an unencoded `+` in the offset, which arrives as a space. URL-encode the value.
  - Yumdoor passes the first page's `timestamp` minus a minute as the next `updated_after`, so a change between
    the query and the timestamp (serializing a page can take a while) isn't missed. An entry may come twice.
  - Tandoor has no push channel. While the shopping list is in view and online, Yumdoor polls with
    `updated_after` every 5 s and reads the whole list every 3 minutes, on pull to refresh and when coming back to
    it (tab, app or connection), to drop deleted entries (`lib/features/shopping/shopping_sync.dart`). With
    `shopping_recent_days` 0, an entry checked off elsewhere drops out of the list at once, so a poll doesn't
    report it either; it goes with the next full read.
- Pages are offsets into the list ordered by id: an entry deleted between two page requests shifts the later pages
  and one entry is skipped. Yumdoor starts the read over when `count` changes between pages. That misses a delete
  plus an add between two pages, and any delete in a list at the cap (`count` stays 1000).
- An incremental read can hit the cap, too, and then leaves out the changed entries with the highest ids, not the
  newest changes. Yumdoor then keeps the old `updated_after` for the next read.
- Check off: `POST /api/shopping-list-entry/bulk/ {ids, checked}`. It sets `checked`, `updated_at` and
  `completed_at` (cleared on uncheck) for the ids the household has; unknown ids, and an empty list, are ignored
  with 200. The response echoes the request with a `timestamp`. Any household member can check off anyone's entries.
  All entries of one call get the **same** `completed_at` (one queryset `update`, `cookbook/views/api.py:2443`);
  Yumdoor's done section merges checked entries of a food and unit only when it matches.
- Add an item by hand: `POST /api/shopping-list-entry/ {food: <id>, unit: <id or null>, amount}` (201, the new
  entry). `amount` is required (0 for none). **Gotcha: nested `food`/`unit` objects rename them.**
  `{"food": {"id": 711, "name": "x"}}` saves "x" as that food's name for the whole space (writable nested
  serializer), and `name` is required in the nested form. Plain ids work and change nothing; that is what Yumdoor
  sends. An unknown food id gets a 500.
- **Edit an item** ("Artikel bearbeiten", checked on 2.6.15): an entry has no name of its own, only its `food`.
  Tandoor's own entry editor (`vue3/src/components/model_editors/ShoppingListEntryEditor.vue`) lets you pick or create another food;
  Yumdoor does the same, and never renames the food itself (`PATCH /api/food/{id}/ {name}` would rename it in every
  recipe of the space).
  - `POST /api/food/ {name}` is get-or-create (`FoodSerializer.create`): the name is trimmed, and a food whose
    `name` or `plural_name` matches ignoring case is returned as it is (201 either way, nothing else changes). A
    blank name gets 400; `name` has at most 128 characters.
  - For a new food, `supermarket_category: {name}` puts it in the category of that name, got or created by name
    (category names are unique per space). Send the name only: a nested category with an `id` and another `name`
    would rename the category. Yumdoor passes the category shown in the sheet: the old food's, unless another one is
    picked, so the item stays in its aisle.
  - `PATCH /api/shopping-list-entry/{id}/ {food: <id>, unit: <id or null>, amount, checked}` changes the entry; plain
    ids work here as on create (an unknown id gets a 500), fields left out stay, the recipe link too, and the
    response is the changed entry. `unit: null` clears the unit; `amount: 0` is "no amount" (it can't be null).
    Send `checked` (see [On-hand foods](#on-hand-foods)); even so, for an open entry with the preference
    `shopping_add_onhand` on, this clears the **old** food's on-hand flag (`ShoppingListEntrySerializer.update` runs
    before the food changes). Yumdoor reads the old food's `food_onhand` first and sets it again afterwards.
    A checked entry needs `checked: true` (`false` would open it again) and then keeps its `completed_at`, but only
    with that preference off, so Yumdoor turns it off first. It changes the entries merged into the edited row, one
    PATCH each, and reads each entry first (`GET /api/shopping-list-entry/{id}/`) to leave one alone that someone
    ticked off or on or deleted meanwhile. There is
    no conditional update, so a check-off between that GET and the PATCH is still undone. If a PATCH fails, the ones
    sent are moved back (best effort; a newly created food stays).
  - A row can stand for several entries. A new amount for the row is shared among them in proportion to what they had,
    so entries from a recipe stay linked to it (`distributeAmount`, `lib/domain/services/shopping_edit.dart`).
  - A category belongs to the food, for the whole space (see [below](#supermarket-categories)), also when it is
    changed in this sheet.
  - Only the case differs, or the name is the food's plural: Tandoor returns the same food, so nothing changes.
    Changing how a food is written would mean renaming the food itself, in every recipe; Yumdoor doesn't offer that.
- **Notes:** Tandoor has none. `ShoppingListEntry` (2.7.12) has no note or comment field (`list_recipe`,
  `shopping_lists`, `food`, `unit`, `ingredient`, `amount`, `order`, `checked`, `created_by`, `created_at`,
  `updated_at`, `completed_at`, `delay_until`), and Tandoor's own UI offers none. Yumdoor keeps the note of an entry
  in the **name of its `ShoppingListRecipe`**, so a note never makes a food of its own. Tandoor leaves that name empty
  for recipes and shows it nowhere; every read of the list embeds it (`list_recipe_data.name`). Checked on 2.6.15:
  - Add: `POST /api/shopping-list-recipe/ {"name": "groß", "recipe": null, "servings": 1}`, then the
    entry with `list_recipe: <id>`. One with neither recipe nor meal plan is no source: the entry counts as added by
    hand. The name has at most **32 characters** (400 beyond); Yumdoor says so and never cuts a note.
  - Change or remove: only who created a `ShoppingListRecipe` may rename it (others in the household get **403**), so
    Yumdoor creates another one with the same recipe, meal plan and servings and moves the entry there:
    `PATCH /api/shopping-list-entry/{id}/ {"list_recipe": <id>, "checked": false}` (`null` for an item added by hand
    without a note). Everyone in the household may do that, and it changes `updated_at`. The old one, once empty, is
    invisible (404) and does no harm.
  - An entry from a recipe keeps its links that way, but its plan then has several `ShoppingListRecipe`s, and
    **changing the plan's servings rescales only the oldest one**. Yumdoor rescales the others itself
    (`TandoorMealPlanRepository.update`): by PATCHing `servings`, or for someone else's by moving its entries to a new
    one. Tandoor's own UI doesn't, so a change made there leaves entries with a note as they were,
    until the servings are changed in Yumdoor.
  - If someone else created one of them, the plan stays marked as on the list (`shopping`) after its last entry is
    deleted, as only they can delete it. Yumdoor can't tell that from a plan whose entries were bought a while ago
    (Tandoor no longer lists those), so "add the week" skips it.
  - Rows merge entries of the same food, unit **and** note; different notes stay separate rows.
  - Typing "Burger Patties, von Vegetarian Butcher" makes the food "Burger Patties" with the note after the first
    `", "` (`ShoppingItems.itemFor`). A food whose own name has the comma ("Kreuzkümmel, gemahlen") is used as it is;
    a [shopping item](#shopping-items) isn't.
  - **Older entries** have the note in the food's name, from when Yumdoor kept it there. They show the same
    (`lib/domain/services/food_note.dart`), and saving a change in the edit sheet moves them to the food without the
    note. The foods left over ("Zucchini, groß" in the shopping items group) aren't suggested when there is a food
    "Zucchini"; Yumdoor doesn't delete them.
- **Adding a line** does **not** use the ingredient parser (it creates units, see
  [Ingredient parser](#ingredient-parser)): the app splits the line itself (`lib/domain/services/shopping_line.dart`):
  amount at the start, then the next word as the unit only if the space already has a unit with that name or plural
  name (ignoring case; read with `GET /api/unit/`), all the rest is the item with its note. No unit is created from
  this field. What the parser
  would make of it on 2.6.15, and why it isn't used here:

  | Line | amount | unit | food | note |
  | --- | --- | --- | --- | --- |
  | `4,0 Burger Patties, von Vegetarian Butcher` | 4.0 | Burger | Patties | von Vegetarian Butcher |
  | `1,5 kg Mehl, Type 405` | 1.5 | kg | Mehl | Type 405 |
  | `1,000 g Zucker, fein` | 1.0 | g | Zucker | fein |
  | `2 EL Öl, kaltgepresst, bio` | 2.0 | EL | Öl | kaltgepresst, bio |
  | `3 Eier, groß` | 3.0 | none | Ei | groß |
  | `Kreuzkümmel, gemahlen` | 0 | none | Kreuzkümmel | gemahlen |
  | `Milch, laktosefrei (1 l)` | 1.0 | l | Milch, laktosefrei | none (the bracket is the amount) |

  **Gotcha:** with an amount and a multi-word food, the parser takes the **first word as the unit** ("4 Burger
  Patties" is unit "Burger", food "Patties") and creates that unit, which then shows up in the recipe editor's unit
  suggestions. That is why "Artikel hinzufügen" parses in the app. Units the parser created stay in the space.
- Delete: `DELETE /api/shopping-list-entry/{id}/` (204; 404 when already gone). There is no bulk delete.
- Supermarket categories: `Food.supermarket_category`, see [Supermarket categories](#supermarket-categories).
  Per-store ordering: `GET /api/supermarket/` (all of the space's) → each has `category_to_supermarket` relations
  with an `order`. Group by category, order by the chosen supermarket, uncategorized last.
- v2 also has named lists (`/api/shopping-list/`, `ShoppingListEntry.shopping_lists` many-to-many). A food can
  have default lists. Yumdoor shows all entries in M3 and adds list filtering later.

## Supermarket categories

A category belongs to the **food**, for the whole space: changing it moves every shopping entry of that food, in
every household, and future ones. Checked on 2.6.15 as a normal user:

- `GET /api/supermarket-category/`: all of the space's (`{id, name, description, open_data_slug}`), paginated
  (200 per page at most); they came back ordered by name. Yumdoor sorts them by name itself as well.
- `POST /api/supermarket-category/ {name}` is get-or-create (`SupermarketCategorySerializer.create`): the name is
  trimmed and one whose name matches **ignoring case** is returned as it is (201 either way). A blank name gets
  400; `name` has at most 128 characters.
- Set a food's category: `PATCH /api/food/{id}/ {"supermarket_category": {"id": <id>}}` works on its own
  (`FoodSerializer` is a writable nested serializer): the response is the food, nothing else changes, its on-hand
  flag included. `{"supermarket_category": null}` clears it. Also accepted: a nested `{name}` without an `id`
  (gets or creates the category by name) and, though the schema doesn't say so, a plain id. **Gotcha:** a nested
  category with an `id` **and** another `name` renames that category for the space. Yumdoor sends `{id}` only, or
  `null`.
- The shopping entries embed the food, so the next read of the list shows the new category. Their `updated_at`
  does **not** change, so `updated_after` doesn't report them: Yumdoor shows the change on the device until the
  next full read (`ShoppingList.setFoodCategory`, `CachingShoppingRepository.setFoodCategory`).

## Shopping items

Things on the list that aren't food ("Oropax", "Sprühenteiser") still need a `Food`: an entry has no name of its
own. Yumdoor keeps such foods out of its ingredient contexts by putting them under one parent food, the **shopping
items group** (`lib/domain/services/shopping_items.dart`). Checked on 2.6.15 as a normal user:

- **The group is recognized by a marker in its `description`**, `[yumdoor:shopping-items]`, never by its name: it is
  created in the language of the first device that needs it ("Einkaufsartikel", "Shopping items"), with an
  explanation before the marker. Yumdoor looks it up by its names in the app's languages first, then reads every
  food at the top of the tree (`GET /api/food/?root=0`, 200 per page) in case it was renamed. Of several groups
  found by name (or, if none is, of all), the one with the lowest id is used; all of them and their children are
  hidden.
- **Creating it is race-safe by name:** food names are unique per space (`f_unique_name_per_space`), and
  `POST /api/food/` returns the existing food of that name. Two devices in the same language that both find no group
  get the same food; Yumdoor reads again before creating, so another device's group in another language is found.
  If the name is taken by a food without the marker, Yumdoor uses "<name> (Yumdoor)".
- **A food can't be created as a child:** `parent` is read-only, and `POST /api/food/ {name, parent}` makes a food at
  the top. Yumdoor creates it, then moves it: `PUT /api/food/{id}/move/{parent_id}/` (no body; 200 with
  `{"msg": …}`, not the food). Any user of the space may move foods. A missing food or parent gets 404, moving a food
  to itself **403** (which Yumdoor would read as an expired token, so it never sends that). `0` moves to the top.
- **"Artikel hinzufügen" and "Artikel bearbeiten"** use a food or shopping item whose name matches ignoring case
  (`GET /api/food/?query=`); only a new name is created and moved into the group. `query` doesn't search plural
  names, so a typed plural ("Karotten") reaches `POST /api/food/`, which returns that food ("Karotte"); a returned
  food with another name, one that has a parent, or one that a recipe has, is left where it is (the POST answers 201
  either way, and with a fuzzy search preference `query` may not list the food). If moving fails, the new food stays
  at the top and the item is added all the same. A food someone else creates with the same name between the lookup
  and the POST, in no recipe yet, would be moved into the group, too.
- **"Kein Lebensmittel"** moves the food of a row into the group, only if no recipe the user can see has it:
  `GET /api/recipe/?foods_or=<id>&page_size=1` (`count`), which includes the food's children. Recipes that are
  private to someone else don't count, so such a food could be moved. A shopping entry's nested `food` has no
  `parent`, so the row's food is read (`GET /api/food/{id}/`), and its parents up to the group.
- **Hidden** in the recipe editor's food picker and the search's food picker and text search (each food's parents
  are read once per session to find the group). Cookable now and the similarity recommendations work on recipes'
  ingredients, which the group's foods aren't. A food of the group created by name in the recipe editor's food picker
  (Tandoor returns the existing one) is moved back to the top, as it is an ingredient now. One that comes into a
  recipe through a typed ingredient line (the parser and the recipe write get foods by name) stays in the group, but
  isn't hidden: a shopping item that would be left out is checked with the recipe search first (once per session).

## Recipe books

`/api/recipe-book/` (`RecipeBookViewSet`, `RecipeBookSerializer`) and `/api/recipe-book-entry/?book=&recipe=`
(`RecipeBookEntryViewSet`, `RecipeBookEntrySerializer`), models in `cookbook/models.py:1202`. Checked on 2.6.15.
Search can also filter by `books`, which leaves out what a dynamic book's filter finds (see
[Recipe search](#recipe-search)).

Yumdoor treats books like playlists (`BookRepository`): recipes are added to a book directly, as entries
(`RecipeBookEntry`). A saved search (`filter`) is optional and only makes a book dynamic.

- **Fields:** `id, name, description, shared` (users), `created_by` (read-only), `filter` (a nested CustomFilter or
  `null`; when written, Tandoor takes its `id` as `filter_id`), `filter_id`, `order`. The list holds the books the user created or that are shared with them, ordered by `order`, then
  `id` (`order_field`/`order_direction` can change it to `id` or `name`).
- **`order` is one value per book**, set by its owner, not per user: someone a book is shared with sees it at the
  owner's position and can't change it.
- **Permissions** (`(CustomIsOwner | (CustomIsShared & IsReadOnlyDRF))` on both view sets): someone a book is shared
  with can only **read** it. Since 2.7 they can't add entries any more either (**404**,
  `RecipeBookEntrySerializer.create` checks the owner). Editing or deleting the book and removing an entry is a **403**.
  Yumdoor offers none of that for someone else's book, unless it is [open](#open-books).
- **Writing the saved search:** `filter_id` (new in 2.7, also on create), `null` for a plain book.
  A saved search that doesn't exist (any more) is a **400** `{"filter_id": [...]}`, as is one of someone else that isn't
  shared with the caller. Yumdoor then writes the book without the field, so a new book is plain and a changed one keeps
  what it has. `shared` is written as `[{"id": <user>}]`.
- **Deleting a book** deletes its entries (`on_delete=CASCADE`) but **keeps its saved search**, which stays in the
  creator's saved searches. **Deleting the saved search** makes the book plain (`RecipeBook.filter` is `SET_NULL`);
  its entries stay.
- **Entries:** unique per book and recipe (`rbe_unique_name_per_space`). Adding a recipe twice is a **400**
  (`The fields recipe, book must make a unique set.`); Yumdoor treats it as done. Removing means finding the entry
  (`?book=&recipe=`) and deleting it by id. Each entry carries `book_content` (the whole book) and `recipe_content` (a
  `RecipeOverview`; `get_recipe_content` raises `NotFound` for a recipe the user can't see, so by the source the
  whole list is then a 404, not checked).
- **Entries have no date.** They are ordered by `pk` (`Meta.ordering`), so the id is the order they were added in:
  a book can be sorted like a playlist, oldest or newest first, by entry id. There is no "added at" time to show.
- **Showing a book** (`BookRepository.addedRecipes`, the book screen): the entries come from
  `GET /api/recipe-book-entry/?book=<id>&page=&page_size=` and are mapped from `recipe_content`, in entry order
  (oldest first), which a recipe search can't give (it sorts by a recipe field, not by entry). For a dynamic book the
  screen then pages through the search with the book's saved search (`RecipeQuery.savedSearchOfBook`, by name) and
  leaves out the recipes already shown as entries. The entry list isn't limited to recipes the user can see (see
  Counting below), so the count in the header can be lower than the cards shown.
- **Searching in a book** is the normal search with the book's id (`RecipeQuery.bookIds`), so it isn't possible offline.
  It doesn't say which recipes of a dynamic book are entries; the same search without its saved search does.
- **Counting** (`BookRepository.recipeCount`): a plain book is one `GET /api/recipe/?books_or=<id>&page_size=1`
  (`count`; only recipes the user can see, unlike the entry list). A dynamic book is the entries plus what the filter
  finds minus both: three such searches, the last two with the filter's own parameters (as for a dynamic book in
  search) and the last also with `books_and=<id>`, plus `GET /api/recipe-book/<id>/` for the filter's current
  `search`. `filter=<id>` would also count the filter (it works for someone a book is shared with, even if the filter
  isn't shared with them and is missing from their `/api/custom-filter/`), but can't be combined with `books_and`.

### Open books

So that the people a book is shared with can add recipes, its owner can open it (`BookRepository.setOpen`). Yumdoor then
creates a keyword `📖 <book name> #<book id>` and a saved search of the same name for it, and makes that the book's
saved search (`RecipeBook.openKeywordId`). Checked with two users on 2.7.12:

- **Adding and removing** is `PUT /api/recipe/batch_update/` with `{"recipes": [id], "keywords_add": [id]}` or
  `keywords_remove`. It changes nothing else of the recipe, and every member of the space may do it for each recipe
  they can see (`RecipeViewSet.batch_update`); Tandoor's guests can't. Unknown recipes and keywords are **ignored** with a
  200, so Yumdoor asks for the keyword first.
- So everyone in the space can change what is in an open book, not only those it is shared with.
- **Entries** from before stay entries; only the owner can remove them.
- **Closing** adds the recipes as entries, then deletes the keyword, and the saved search. Recipes the owner can't see
  (someone else's private ones) are lost from the book.
- **The keyword is hidden** (`isBookKeyword`) in pickers, lists, search and on recipes. `Recipe.keywords` still has it,
  because saving a recipe writes all its keywords. Tandoor's own app shows it.
- **Names are unique per space** for keywords (at most 64 characters) and saved searches, hence the book's id in them.

## Recipe import

`POST /api/recipe-from-source/` with `{"url": "…"}` reads the recipe on a web page
(`RecipeUrlImportView`, `cookbook/views/api.py:2646`; `cookbook/helper/recipe_url_import.py`). Tandoor loads the page,
not the client. With `{"data": "<html or JSON-LD>"}` it takes the page from the request. Verified on 2.6.15:

- **200:** `{"recipe": …, "images": […], "duplicates": [{"id", "name"}], "recipe_id": null, "error": false, "msg": ""}`.
  `duplicates` are the space's recipes with exactly this `source_url`; the recipe's own `source_url` is the page's
  canonical address and may differ. All ingredients are at the first step; each has its line in `original_text`.
- **The schema is wrong:** `unit`, `servings` and others are `null` where it says they are required, and a page
  without servings gives the text `"None"` as `servings_text` (a number `"4"`, a list `"['4 Portionen']"`). Yumdoor reads the answer as plain JSON
  (`recipe_page_mapper.dart`), passes it through its JSON-LD reader and splits `original_text` itself, so both ways to
  import give the same result.
- `waiting_time` is the page's cooking time. A description of more than 256 characters is also put before the first
  step, as `*…*`. The site's host and the author are added to `keywords`; those the space doesn't have come with
  `import_keyword: false`. It folds their case before looking them up, so it misses those with an "ß".
- **It writes nothing, with two exceptions:** a link to a shared Tandoor recipe (`/recipe/<id>/?share=<uuid>`,
  `/view/recipe/<id>/<uuid>`) is **saved at once** (`recipe_id`), and a YouTube link creates the keyword "YouTube".
  Yumdoor refuses both (`parseImportUrl`).
- **Errors:** 400 with `error: true` and a `msg` in the request's language, without a code: the page couldn't be loaded
  (also with the page's status), or it has no recipe. `TandoorRecipePageReader` tells them apart by the text, asking again in English for one in
  another language than German and English. **500** for a page that
  answers too slowly (10 s) and for addresses in the local network, which Tandoor doesn't open.
- **Limit:** 60 requests per hour and user (`DRF_THROTTLE_RECIPE_URL_IMPORT`), then 429.

## Ingredient parser

`POST /api/ingredient-parser/post/` splits ingredient lines into amount, unit, food and note
(`IngredientParserView`, `cookbook/views/api.py:3355`; the parser is `cookbook/helper/ingredient_parser.py`).
Tandoor's own editor uses it for its "paste ingredients" dialog (`vue3/src/components/inputs/StepEditor.vue`),
and so does Yumdoor's recipe editor. The shopping list's "Artikel hinzufügen" does not: a multi-word item such as
`4,0 Burger Patties, …` became unit "Burger" + food "Patties" and left a bogus unit in the space. Neither does the
JSON-LD import, which must not write anything before the user saves: it splits the lines in the app and only looks
foods, units and keywords up (`lib/domain/services/recipe_importer.dart`, `ingredient_line.dart`). `GET /api/food/`
doesn't search plural names, so it searches without a plural ending ("Karott" for "Karotten").
Verified on 2.6.15:

- **Request:** `{"ingredient": "<line>"}` and/or `{"ingredients": ["<line>", …]}` (both optional). Lines are sent
  as typed; the server trims them. Any space member may call it, guests included.
- **Response:** `{"ingredient": IngredientSimple | null, "ingredients": [IngredientSimple, …]}`, 200. Each result
  has `amount` (`0` without one), `unit` and `food` (full objects **with `id`**, or `null`), `note` (`""` if none),
  `original_text` (the line as sent), `id: null`, `no_amount: false`, `is_header: false`. Nothing is saved as an
  ingredient.
- **Unknown foods and units are created.** The parser gets or creates both (`get_food`, `get_unit`): a food by
  exact name or plural name, else `Food.objects.create`, which returns an existing food whose name matches
  ignoring case (`models.py:73`), so `KAROTTE` finds "Karotte" but `karotten` (plural, other case) creates a new
  food. Units by exact name or plural name only: `G` or `el` create new units next to "g" and "EL". The space's
  automations (food/unit aliases, replacements, never-unit, transpose) are applied first. So parse a line once it
  is finished, not on every keystroke, and treat parsing as a write (it needs to be online).
- **Blank lines in `ingredients` are left out** of the response, so results line up with the non-blank lines
  only. A blank `ingredient` is a 400 (`"This field may not be blank."`).
- **A line the parser can't handle is a 500** (HTML, not JSON), and in `ingredients` it fails the **whole
  list**. Seen with lines that are only symbols after stripping leading `,.-_=+#*|\/` (`-`, `,`), lines over 512
  characters, and an empty food (`"1 g\t,\tSalz"`). Yumdoor skips the first two without a request and turns a 500
  into a food-less line with the text as note, once a request to `/api/server-settings/current/` shows that the
  server itself works; a list that fails is split in halves until the failing line is
  found.
- **Amounts:** decimal comma or point (`1,5`, `1.5`), vulgar fractions (`½`), `1/2`, `1 1/2`, `1 ½`, and an amount
  glued to the unit (`200g`). A range `2-3 Zwiebeln` gives amount `2` and the range as note. No amount: `0`
  (`Salz` → food "Salz", amount 0, no unit). The parser doesn't depend on the user's language.
- **Note:** what follows the food after a comma, semicolon or colon (`Karotten, geschält`), or in trailing
  brackets (`Butter (weich)`). Words before the food that aren't a unit become the food ("a pinch of salt" is one
  food).
- The old `POST /api/ingredient-from-string/` is commented out in `urls.py`.

## User files

`/api/user-file/` (`UserFileViewSet`, `cookbook/views/api.py:2543`; `UserFile`, `cookbook/models.py:1636`), the
"file area" of the space. Yumdoor keeps pictures there that Tandoor has no field for. Verified on 2.6.15:

- **Create:** `POST`, multipart, `name` (max. 128 characters) and `file` → 201 with `id`, `name`, `preview`,
  `file_download`, `file_size_kb`, `created_by`, `created_at`. `created_by` is set by the server and can't be forged. The generated client types
  `file` as a string, so Yumdoor sends the form with plain Dio (`UserFiles.upload`).
- **Formats** are checked by the file name's ending only: images (`.png`, `.jpg`, `.jpeg`, `.gif`, `.webp`) and some
  documents. Images are stored as sent, unlike [recipe images](#recipe-images).
- **`preview`** is the absolute media URL (`/media/files/<uuid>.<ext>`), empty if the file is no image. Like all media
  it opens **without login** for whoever knows the URL. `file_download` needs a login.
- **Rights:** regular members of the space only; guests get a 403 even for reading. Every member sees all files and
  can **rename (`PATCH` with only `name`), replace and delete those of others**.
- `?query=` filters by name (contains, any case); paginated.
- **Limit:** the space's `max_file_storage_mb`: 0 is unlimited, −1 switches uploads off, both that and a full space
  are a 400.

**Profile pictures:** Tandoor's own `UserPreference.image` is readable only by its user, and the user object has no
picture. So Yumdoor stores a file called `yumdoor-avatar` (512 × 512); its user is `created_by`, the newest per user
wins (`TandoorUserPictureRepository`). A new one is uploaded before the old ones are deleted, so a failure keeps the
old picture. Guests have no pictures and see initials.

## Recipe pictures

A recipe has **one** image in Tandoor ([Recipe images](#recipe-images)). It is Yumdoor's title picture. Further
pictures are [user files](#user-files), found by their name (`TandoorRecipePictureRepository`):

| File name | What it is |
|---|---|
| `yumdoor-recipe-<recipe>-<key>-<position>` | A further picture; `key` is 8 random hex digits, `position` its place |
| `yumdoor-recipe-<recipe>-<key>-original` | The whole photo of that picture, if it was cropped |
| `yumdoor-recipe-<recipe>-title-<file>` | The whole photo of the title picture with that file name |

- `?query=yumdoor-recipe-<recipe>-` finds them all in one request. Reordering only renames files.
- Tandoor gives the title picture a new file name with every upload, so an original whose title was replaced in
  Tandoor itself no longer matches. It is deleted the next time the pictures are saved, as are other leftovers.
- The rights of user files apply: guests see only the title picture, and every regular member can change or delete
  the pictures. Tandoor's own app shows only the title picture with the recipe. Deleting a recipe there leaves its
  files behind; deleting it in Yumdoor deletes them.
- **Pictures from another site** can only be loaded by the server, and only as the recipe's image
  (`image_url`), so `RecipePictureSaver` loads each that way, moves it to the file area and sets the title picture
  last. The old title picture is downloaded first, because a failed `image_url` leaves the recipe without one.
- **Uploads that failed** before: photos straight from a phone are several MB, more than nginx's default limit of
  1 MB (413, or a cut connection), and HEIC is refused by Tandoor. Both are avoided by shrinking and converting
  photos in the browser first. A title photo over 500 KB is made smaller by Tandoor, so the photo is kept as an
  original as well.

## Other useful endpoints

`/api/user/` (space members, `display_name`), `/api/user-preference/{user_id}/`, `/api/space/current/`,
`/api/view-log/` (own views only), `/api/unit/`, `/api/supermarket-category/`.
