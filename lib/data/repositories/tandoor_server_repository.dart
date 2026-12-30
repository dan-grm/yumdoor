import 'package:dio/dio.dart';

import '../../core/failures.dart';
import '../../domain/models/server_info.dart';
import '../../domain/repositories/server_repository.dart';
import '../api/api_failures.dart';
import '../api/tandoor_dio.dart';

class TandoorServerRepository implements ServerRepository {
  TandoorServerRepository({this._dioFor = createTandoorDio});

  final Dio Function(Uri serverUrl) _dioFor;

  @override
  Future<ServerInfo> fetchServerInfo(Uri serverUrl) async {
    final dio = _dioFor(serverUrl);
    try {
      return await guardRequest(() async {
        // Only the version, not the generated model: that one needs fields
        // older servers don't send, and those should be told apart from
        // something that isn't Tandoor.
        final response = await dio.get<Object?>(
          '/api/server-settings/current/',
        );
        return switch (response.data) {
          {'version': final String version} => ServerInfo(version: version),
          final body => throw ServerFailure(
            statusCode: response.statusCode,
            cause: body,
          ),
        };
      });
    } on NotFoundFailure {
      throw const IncompatibleServerFailure();
    } on ServerFailure catch (e) {
      // Something answered, but not with Tandoor's server settings: another
      // web app, or Tandoor's login page after a redirect.
      final status = e.statusCode;
      if (status != null && status >= 200 && status < 300) {
        throw const IncompatibleServerFailure();
      }
      rethrow;
    } finally {
      dio.close();
    }
  }
}
