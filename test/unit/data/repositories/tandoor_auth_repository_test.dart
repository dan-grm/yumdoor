import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/data/api/tandoor_dio.dart';
import 'package:yumdoor/data/repositories/tandoor_auth_repository.dart';
import 'package:yumdoor/domain/models/session.dart';

import '../../../fakes/fake_cookieless_requests.dart';
import '../../../fakes/fake_http_adapter.dart';

// TandoorAuthRepository against canned responses shaped like Tandoor 2.7.12's
// (checked with curl against the local Tandoor). The real thing is in
// test/integration/auth_repository_test.dart.
void main() {
  final serverUrl = Uri.parse('https://example.com/tandoor');
  const password = 'secret-password';

  late FakeHttpAdapter adapter;
  late ResponseBody Function(RequestOptions request) respond;
  late TandoorAuthRepository repository;

  setUp(() {
    respond = (_) => jsonResponse({});
    adapter = FakeHttpAdapter((request) => respond(request));
    repository = TandoorAuthRepository(
      dioFor: (url, {token}) =>
          createTandoorDio(url, token: token)..httpClientAdapter = adapter,
    );
  });

  ResponseBody tandoor(RequestOptions request) =>
      switch ((request.method, request.uri.path)) {
        ('POST', '/tandoor/_allauth/app/v1/auth/login') => jsonResponse({
          'status': 200,
          'data': {
            'user': {'id': 8, 'display': 'anna', 'username': 'anna'},
            'methods': [
              {'method': 'password', 'at': 1798652011.5, 'username': 'anna'},
            ],
          },
          'meta': {'is_authenticated': true, 'session_token': 'login-session'},
        }),
        ('DELETE', '/tandoor/_allauth/app/v1/auth/session') => jsonResponse({
          'status': 401,
          'data': {
            'flows': [
              {'id': 'login'},
            ],
          },
          'meta': {'is_authenticated': false},
        }, status: 401),
        ('POST', '/tandoor/api/access-token/') => jsonResponse({
          'id': 11,
          'token': 'tda_device',
          'expires': '2031-10-23T02:00:00+02:00',
          'scope': 'read write',
          'created': '2026-10-23T22:34:14.169606+02:00',
          'updated': '2026-10-23T22:34:14.169617+02:00',
        }, status: 201),
        _ => jsonResponse({'detail': 'Not found.'}, status: 404),
      };

  group('loginWithPassword', () {
    test('creates a device token and ends the login session', () async {
      respond = tandoor;

      final session = await repository.loginWithPassword(
        serverUrl,
        username: 'anna',
        password: password,
      );

      expect(
        session,
        Session(serverUrl: serverUrl, token: 'tda_device', deviceTokenId: 11),
      );
      final [login, create, end] = adapter.requests;
      expect(login.data, {'username': 'anna', 'password': password});
      expect(login.headers, isNot(contains('Authorization')));
      expect(login.headers, isNot(contains('X-Session-Token')));
      expect(create.headers['X-Session-Token'], 'login-session');
      expect(end.method, 'DELETE');
      expect(end.headers['X-Session-Token'], 'login-session');
      final body = create.data as Map<String, dynamic>;
      expect(body['scope'], 'read write');
      final expires = DateTime.parse(body['expires'] as String);
      expect(
        expires.difference(DateTime.now()),
        greaterThan(const Duration(days: 4 * 365)),
      );
    });

    test('reports wrong credentials', () async {
      respond = (_) => jsonResponse({
        'status': 400,
        'errors': [
          {
            'message': 'The username and/or password are not correct.',
            'code': 'username_password_mismatch',
            'param': 'password',
          },
        ],
      }, status: 400);

      await expectLater(
        repository.loginWithPassword(
          serverUrl,
          username: 'anna',
          password: password,
        ),
        throwsA(isA<InvalidCredentialsFailure>()),
      );
      expect(adapter.requests, hasLength(1));
    });

    test('reports throttling', () async {
      respond = (_) => ResponseBody.fromString(
        '{"detail": "Request was throttled."}',
        429,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
          'retry-after': ['3600'],
        },
      );

      await expectLater(
        repository.loginWithPassword(
          serverUrl,
          username: 'anna',
          password: password,
        ),
        throwsA(
          isA<ThrottledFailure>().having(
            (f) => f.retryAfter,
            'retryAfter',
            const Duration(hours: 1),
          ),
        ),
      );
    });

    test('reports too many wrong passwords for the account', () async {
      respond = (_) => jsonResponse({
        'status': 400,
        'errors': [
          {'message': 'x', 'code': 'too_many_login_attempts'},
        ],
      }, status: 400);

      await expectLater(
        repository.loginWithPassword(
          serverUrl,
          username: 'anna',
          password: password,
        ),
        throwsA(isA<ThrottledFailure>()),
      );
    });

    test('reports that Tandoor wants another step', () async {
      respond = (_) => jsonResponse({
        'status': 401,
        'data': {
          'flows': [
            {'id': 'verify_email', 'is_pending': true},
          ],
        },
        'meta': {'is_authenticated': false},
      }, status: 401);

      await expectLater(
        repository.loginWithPassword(
          serverUrl,
          username: 'anna',
          password: password,
        ),
        throwsA(isA<UnauthorizedFailure>()),
      );
    });

    test('logs in although ending the login session fails', () async {
      respond = (request) => request.method == 'DELETE'
          ? jsonResponse({}, status: 500)
          : tandoor(request);

      final session = await repository.loginWithPassword(
        serverUrl,
        username: 'anna',
        password: password,
      );

      expect(session.token, 'tda_device');
    });

    test('never puts the password into a failure', () async {
      respond = (_) => jsonResponse({'detail': 'boom'}, status: 500);

      final failure = await repository
          .loginWithPassword(serverUrl, username: 'anna', password: password)
          .then<Object?>((_) => null, onError: (Object e) => e);

      expect(failure, isA<ServerFailure>());
      expect(failure.toString(), isNot(contains(password)));
    });

    test('rejects a device token response without the token', () async {
      respond = (request) => request.uri.path.endsWith('/access-token/')
          ? jsonResponse(
              {
                'id': 11,
                'token': 'tda_****',
                'expires': '2031-10-23T02:00:00+02:00',
              }..remove('token'),
              status: 201,
            )
          : tandoor(request);

      await expectLater(
        repository.loginWithPassword(
          serverUrl,
          username: 'anna',
          password: password,
        ),
        throwsA(isA<ServerFailure>()),
      );
    });
  });

  group('loginWithToken', () {
    test('checks the token and does not own it', () async {
      respond = (_) => jsonResponse([]);

      final session = await repository.loginWithToken(serverUrl, 'tda_pasted');

      expect(session, Session(serverUrl: serverUrl, token: 'tda_pasted'));
      expect(session.ownsToken, isFalse);
      final request = adapter.requests.single;
      expect(request.uri.path, '/tandoor/api/user-preference/');
      expect(request.headers['Authorization'], 'Bearer tda_pasted');
    });

    test('reports a rejected token', () {
      respond = (_) => jsonResponse({
        'detail': 'Authentication credentials were not provided.',
      }, status: 403);

      expect(
        repository.loginWithToken(serverUrl, 'tda_wrong'),
        throwsA(isA<UnauthorizedFailure>()),
      );
    });
  });

  group('revoke', () {
    final device = Session(
      serverUrl: serverUrl,
      token: 'tda_device',
      deviceTokenId: 11,
    );

    test('deletes the device token with itself', () async {
      respond = (_) => ResponseBody.fromString('', 204);

      await repository.revoke(device);

      final request = adapter.requests.single;
      expect(request.method, 'DELETE');
      expect(request.uri.path, '/tandoor/api/access-token/11/');
      expect(request.headers['Authorization'], 'Bearer tda_device');
    });

    test('leaves a pasted token alone', () async {
      await repository.revoke(Session(serverUrl: serverUrl, token: 'tda_x'));

      expect(adapter.requests, isEmpty);
    });

    test('accepts a token that is already gone', () async {
      for (final status in [403, 404]) {
        respond = (_) => jsonResponse({'detail': 'x'}, status: status);
        await repository.revoke(device);
      }
    });

    test('reports being offline', () {
      respond = (request) => throw DioException.connectionError(
        requestOptions: request,
        reason: 'offline',
      );

      expect(repository.revoke(device), throwsA(isA<OfflineFailure>()));
    });
  });

  group('with a Tandoor login in the same browser', () {
    late FakeCookielessRequests cookieless;

    setUp(() {
      // What the cookie's user gets, whatever the token.
      respond = (_) => jsonResponse(<Object?>[]);
      cookieless = FakeCookielessRequests();
      repository = TandoorAuthRepository(
        dioFor: (url, {token}) =>
            createTandoorDio(url, token: token)..httpClientAdapter = adapter,
        cookieless: cookieless,
      );
    });

    test('refuses a token that only works by the cookie', () async {
      cookieless.answer = (
        status: 403,
        body: '{"detail": "Authentication credentials were not provided."}',
      );

      await expectLater(
        repository.loginWithToken(serverUrl, 'tda_typo'),
        throwsA(isA<UnauthorizedFailure>()),
      );
      final (url, headers) = cookieless.requests.first;
      expect('$url', 'https://example.com/tandoor/api/user-preference/');
      expect(headers['Authorization'], 'Bearer tda_typo');
    });

    for (final (name, settings) in [
      ('refused', (status: 403, body: '{"detail": "Login required"}')),
      ('answered with a page', (status: 200, body: '<h1>Log in</h1>')),
      ('not answered', null),
    ]) {
      test('accepts a token if a proxy needs a cookie ($name)', () async {
        cookieless
          ..answer = (status: 403, body: '{"detail": "Login required"}')
          ..settings = settings;

        final session = await repository.loginWithToken(serverUrl, 'tda_ok');

        expect(session.token, 'tda_ok');
      });
    }

    for (final (name, answer) in [
      ('works', (status: 200, body: '{"results": []}')),
      ('gets a server error', (status: 502, body: '{"detail": "x"}')),
      ('gets no answer', null),
    ]) {
      test('accepts a token if the check without cookies $name', () async {
        cookieless.answer = answer;

        final session = await repository.loginWithToken(serverUrl, 'tda_ok');

        expect(session.token, 'tda_ok');
      });
    }
  });
}
