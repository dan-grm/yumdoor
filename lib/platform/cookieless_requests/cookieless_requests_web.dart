import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'cookieless_requests.dart';

/// `fetch` with `credentials: "omit"`; an `XMLHttpRequest`, which Dio uses,
/// always sends the cookies of its own origin.
class PlatformCookielessRequests implements CookielessRequests {
  static const _timeout = Duration(seconds: 10);

  @override
  bool get needed => true;

  @override
  Future<({int status, String body})?> get(
    Uri url, {
    Map<String, String> headers = const {},
  }) async {
    final jsHeaders = web.Headers();
    for (final MapEntry(:key, :value) in headers.entries) {
      jsHeaders.append(key, value);
    }
    final abort = web.AbortController();
    try {
      return await () async {
        final response = await web.window
            .fetch(
              url.toString().toJS,
              web.RequestInit(
                headers: jsHeaders,
                credentials: 'omit',
                cache: 'no-store',
                redirect: 'manual',
                signal: abort.signal,
              ),
            )
            .toDart;
        // A redirect that wasn't followed has the status 0.
        if (response.status == 0) return null;
        return (
          status: response.status,
          body: (await response.text().toDart).toDart,
        );
      }().timeout(_timeout);
    } on Object {
      // Offline, timed out, or refused by the browser.
      abort.abort();
      return null;
    }
  }
}
