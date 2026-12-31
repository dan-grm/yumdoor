# platform

Platform services behind interfaces (`wake_lock/`, `timers/`, `token_store/`, `connectivity/`, `csrf/`,
`link_opener/`, `local_store/`, `image_picker/`, `image_processor/`, `unload_guard/`, `browser_history/`, `cookieless_requests/`), with web and native implementations chosen by conditional imports. The only place `dart:html`, `package:web` or `dart:io` may
appear. May import `core` only.

- Each service's interface file picks the implementation:
  `import 'x_stub.dart' if (dart.library.js_interop) 'x_web.dart';` and a factory constructor redirects to it.
  The `_stub` files are the native placeholders until the native builds land.
- Providers live in `lib/app/platform_providers.dart` (not `browser_history/`: `AppBinding` uses it before `runApp`). Tests override them with the fakes in `test/fakes/`.
- `test/platform/contracts.dart` describes what every implementation must do. It runs against the fakes on the VM
  and against the web implementations with `flutter test --platform chrome test/web/`.
- `TokenStore` on the web is **not secure** (localStorage); see `secure_storage_token_store.dart`.
- `LocalStore` shares `localStorage` with the token store: its keys are prefixed `yumdoor.state.`, the token store's
  `yumdoor.`. Only small, non-sensitive state goes there.
