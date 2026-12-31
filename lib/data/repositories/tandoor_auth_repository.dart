import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:tandoor_api/tandoor_api.dart' as api;

import '../../core/failures.dart';
import '../../domain/models/session.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../platform/cookieless_requests/cookieless_requests.dart';
import '../api/api_failures.dart';
import '../api/tandoor_dio.dart';
import '../mappers/mapping.dart';

/// Creates the [Dio] for a request to [serverUrl], with [token] if given.
typedef TandoorDioFactory = Dio Function(Uri serverUrl, {String? token});

class TandoorAuthRepository implements AuthRepository {
  /// [csrfToken] reads the browser's CSRF cookie (see `CsrfInterceptor`);
  /// tests pass [dioFor] instead. [cookieless] checks a token without the
  /// browser's cookies.
  TandoorAuthRepository({
    TandoorDioFactory? dioFor,
    String? Function()? csrfToken,
    this._cookieless,
  }) : _dioFor =
           dioFor ??
           ((serverUrl, {token}) =>
               createTandoorDio(serverUrl, token: token, csrfToken: csrfToken));

  final TandoorDioFactory _dioFor;
  final CookielessRequests? _cookieless;

  /// What the device token may do: everything but Tandoor's `app` scope.
  static const deviceTokenScope = 'read write';

  /// So long that a device in use doesn't have to log in again.
  static const deviceTokenLifetime = Duration(days: 5 * 365);

  static const _sessionTokenHeader = 'X-Session-Token';

  @override
  Future<Session> loginWithPassword(
    Uri serverUrl, {
    required String username,
    required String password,
  }) async {
    final dio = _dioFor(serverUrl);
    try {
      // The login session only serves to create a token for this device, which
      // outlives it. Neither the credentials nor the session are stored.
      dio.options.headers[_sessionTokenHeader] = await _logIn(
        dio,
        username,
        password,
      );
      final client = api.TandoorApi(
        dio: dio,
        interceptors: const [],
      ).getApiApi();
      final created = await guardRequest(
        () async => requireBody(
          (await client.apiAccessTokenCreate(
            accessToken: api.AccessToken(
              (b) => b
                ..scope = deviceTokenScope
                ..expires = DateTime.now().toUtc().add(deviceTokenLifetime),
            ),
          )).data,
        ),
      );
      await _endLoginSession(dio);
      // The full token is only returned right after creation.
      final token = created.token;
      if (token == null || token.isEmpty) {
        throw const ServerFailure(cause: 'Device token without a token');
      }
      return Session(
        serverUrl: serverUrl,
        token: token,
        deviceTokenId: requireId(created.id, 'AccessToken'),
      );
    } finally {
      dio.close();
    }
  }

  /// Logs in with django-allauth's API for apps and returns the token of the
  /// new login session. It isn't in Tandoor's schema
  /// (docs/TANDOOR_API.md#authentication).
  Future<String> _logIn(Dio dio, String username, String password) async {
    try {
      final response = await dio.post<Object?>(
        '/_allauth/app/v1/auth/login',
        data: {'username': username, 'password': password},
      );
      return switch (response.data) {
        {'meta': {'session_token': final String token}} when token.isNotEmpty =>
          token,
        _ => throw ServerFailure(statusCode: response.statusCode),
      };
    } on DioException catch (e) {
      // Never put the request (it holds the password) into the failure.
      if (e.response case Response(statusCode: 400, :final data)) {
        throw switch (data) {
          {'errors': final List<Object?> errors}
              when errors.any(
                (error) => switch (error) {
                  {'code': 'too_many_login_attempts'} => true,
                  _ => false,
                },
              ) =>
            const ThrottledFailure(),
          _ => const InvalidCredentialsFailure(),
        };
      }
      // A 401 asks for another step, such as confirming the email address.
      throw failureFromDioException(e);
    }
  }

  /// Ends the login session. If that fails, it expires by itself.
  Future<void> _endLoginSession(Dio dio) async {
    try {
      await dio.delete<Object?>(
        '/_allauth/app/v1/auth/session',
        options: Options(
          receiveTimeout: const Duration(seconds: 5),
          // 401 is how it says that nobody is logged in any more.
          validateStatus: (status) => status == 200 || status == 401,
        ),
      );
    } on DioException {
      // The device token works all the same.
    }
  }

  @override
  Future<Session> loginWithToken(Uri serverUrl, String token) async {
    final session = Session(serverUrl: serverUrl, token: token);
    await verify(session);
    return session;
  }

  @override
  Future<void> verify(Session session) async {
    await _withClient(session.serverUrl, session.token, (client) async {
      // Small, needs a valid token, and every user may read their own.
      await client.apiUserPreferenceList();
    });
    if (await _worksOnlyByCookie(session)) throw const UnauthorizedFailure();
  }

  /// Whether Tandoor refuses the token of [session] once the browser's cookies
  /// are left out: then someone is logged into Tandoor in this browser, and
  /// requests would act as them (docs/TANDOOR_API.md#authentication).
  ///
  /// Only a refusal by Tandoor itself counts. A login proxy in front of it may
  /// need its own cookie; then Tandoor's public settings can't be read without
  /// one either.
  Future<bool> _worksOnlyByCookie(Session session) async {
    final cookieless = _cookieless;
    if (cookieless == null || !cookieless.needed) return false;
    final base = '${session.serverUrl}'.replaceFirst(RegExp(r'/+$'), '');
    final answer = await cookieless.get(
      Uri.parse('$base/api/user-preference/'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer ${session.token}',
      },
    );
    if (answer == null || (answer.status != 401 && answer.status != 403)) {
      return false;
    }
    final settings = await cookieless.get(
      Uri.parse('$base/api/server-settings/current/'),
      headers: {'Accept': 'application/json'},
    );
    if (settings == null || settings.status != 200) return false;
    try {
      return switch (jsonDecode(settings.body)) {
        {'version': String _} => true,
        _ => false,
      };
    } on FormatException {
      return false;
    }
  }

  @override
  Future<void> revoke(Session session) async {
    final id = session.deviceTokenId;
    if (id == null) return;
    try {
      await _withClient(session.serverUrl, session.token, (client) async {
        await client.apiAccessTokenDestroy(id: id);
      });
    } on NotFoundFailure {
      // Already deleted, e.g. in Tandoor's settings.
    } on UnauthorizedFailure {
      // The token no longer works, which is what revoking is for.
    }
  }

  Future<T> _withClient<T>(
    Uri serverUrl,
    String token,
    Future<T> Function(api.ApiApi client) request,
  ) async {
    final dio = _dioFor(serverUrl, token: token);
    final client = api.TandoorApi(dio: dio, interceptors: const []).getApiApi();
    try {
      return await guardRequest(() => request(client));
    } finally {
      dio.close();
    }
  }
}
