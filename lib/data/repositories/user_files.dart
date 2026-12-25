import 'package:dio/dio.dart';
import 'package:tandoor_api/tandoor_api.dart' as api;

import '../../core/failures.dart';
import '../../domain/models/image_upload.dart';
import '../api/api_failures.dart';
import '../mappers/mapping.dart';

/// A file in Tandoor's file area.
typedef StoredFile = ({int id, String name, Uri? url, int? createdBy});

/// The space's file area (`/api/user-file/`), where Yumdoor keeps pictures
/// Tandoor has no field for. They are found by name
/// (docs/TANDOOR_API.md#user-files).
class UserFiles {
  UserFiles(this._api, this._dio);

  final api.ApiApi _api;
  final Dio _dio;

  static const _pageSize = 100;

  /// As for a recipe's photo: sending takes longer than other requests.
  static const _uploadTimeout = Duration(minutes: 2);

  /// The files whose name starts with [prefix], oldest first.
  Future<List<StoredFile>> startingWith(String prefix) =>
      guardRequest(() async {
        final files = <StoredFile>[];
        for (var page = 1; ; page++) {
          final body = requireBody(
            (await _api.apiUserFileList(
              query: prefix,
              page: page,
              pageSize: _pageSize,
            )).data,
          );
          files.addAll([
            for (final file in body.results)
              // The search finds it anywhere in the name.
              if (file.name.startsWith(prefix))
                (
                  id: requireId(file.id, 'UserFile'),
                  name: file.name,
                  url: optionalUri(file.preview),
                  createdBy: file.createdBy?.id,
                ),
          ]);
          if (body.next == null) break;
        }
        return files..sort((a, b) => a.id.compareTo(b.id));
      });

  /// Stores [image] as [name]. An upload that ends without an answer fails
  /// with [UploadInterruptedFailure], as for recipe photos.
  Future<StoredFile> upload(
    String name,
    ImageUpload image, {
    void Function(double progress)? onProgress,
  }) async {
    final Response<Object?> response;
    try {
      response = await _dio.post<Object?>(
        '/api/user-file/',
        data: FormData.fromMap({
          'name': name,
          'file': MultipartFile.fromBytes(
            image.bytes,
            filename: image.fileName,
            contentType: DioMediaType.parse(image.mimeType),
          ),
        }),
        options: Options(receiveTimeout: _uploadTimeout),
        onSendProgress: onProgress == null
            ? null
            : (sent, total) => onProgress(total <= 0 ? 0 : sent / total),
      );
    } on DioException catch (e) {
      if (e.response == null &&
          (e.type == DioExceptionType.connectionError ||
              e.type == DioExceptionType.unknown)) {
        throw const UploadInterruptedFailure();
      }
      throw failureFromDioException(e);
    }
    return switch (response.data) {
      {'id': final int id, 'preview': final String? preview} => (
        id: id,
        name: name,
        url: optionalUri(preview),
        createdBy: null,
      ),
      final body => throw ServerFailure(cause: body),
    };
  }

  Future<void> rename(int id, String name) => guardRequest(
    () => _dio.patch<Object?>(
      '/api/user-file/$id/',
      data: FormData.fromMap({'name': name}),
    ),
  );

  /// Deletes a file; one that is gone already counts.
  Future<void> delete(int id) async {
    try {
      await guardRequest(() => _api.apiUserFileDestroy(id: id));
    } on NotFoundFailure {
      // As good as done.
    }
  }
}
