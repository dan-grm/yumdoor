import 'cookieless_requests.dart';

/// Native apps don't share cookies with Tandoor's web UI.
class PlatformCookielessRequests implements CookielessRequests {
  @override
  bool get needed => false;

  @override
  Future<({int status, String body})?> get(
    Uri url, {
    Map<String, String> headers = const {},
  }) async => null;
}
