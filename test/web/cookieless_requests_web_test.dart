@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:web/web.dart' as web;
import 'package:yumdoor/platform/cookieless_requests/cookieless_requests.dart';

// Whether cookies are left out can only be seen on a server; here only what
// comes back.
void main() {
  final requests = CookielessRequests();
  final here = Uri.parse(web.window.location.href);

  test('is needed in a browser', () => expect(requests.needed, isTrue));

  test('returns status and body', () async {
    final found = await requests.get(here, headers: {'Accept': 'text/html'});
    expect(found?.status, 200);
    expect(found?.body, contains('<html'));

    final missing = await requests.get(here.resolve('/no/such/file.json'));
    expect(missing?.status, 404);
  });

  test('returns nothing if the server cannot be reached', () async {
    expect(await requests.get(Uri.parse('http://localhost:1/')), isNull);
  });
}
