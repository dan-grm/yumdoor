import 'package:yumdoor/platform/cookieless_requests/cookieless_requests.dart';

/// Answers a request for Tandoor's settings with [settings], every other one
/// with [answer], and records them.
class FakeCookielessRequests implements CookielessRequests {
  FakeCookielessRequests();

  ({int status, String body})? answer;
  ({int status, String body})? settings = (
    status: 200,
    body: '{"version": "2.7.12"}',
  );
  final requests = <(Uri, Map<String, String>)>[];

  @override
  bool get needed => true;

  @override
  Future<({int status, String body})?> get(
    Uri url, {
    Map<String, String> headers = const {},
  }) async {
    requests.add((url, headers));
    return url.path.contains('server-settings') ? settings : answer;
  }
}
