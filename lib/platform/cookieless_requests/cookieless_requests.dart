import 'cookieless_requests_stub.dart'
    if (dart.library.js_interop) 'cookieless_requests_web.dart';

/// GET requests that never carry the browser's cookies.
///
/// The web build shares its origin with Tandoor's own UI, so ordinary requests
/// also carry that login. Tandoor falls back to it when a token is invalid
/// (docs/TANDOOR_API.md#authentication), so only a request without cookies
/// tells whether the token itself works.
abstract interface class CookielessRequests {
  /// The implementation for the current platform.
  factory CookielessRequests() = PlatformCookielessRequests;

  /// Whether ordinary requests may carry cookies of someone else's making.
  /// `false` in native apps, where [get] isn't needed.
  bool get needed;

  /// The answer to a GET of [url] with [headers], or `null` if there was none,
  /// or a redirect.
  Future<({int status, String body})?> get(
    Uri url, {
    Map<String, String> headers = const {},
  });
}
