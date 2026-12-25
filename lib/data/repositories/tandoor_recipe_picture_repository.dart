import 'dart:math';

import 'package:dio/dio.dart';

import '../../core/failures.dart';
import '../../domain/models/image_upload.dart';
import '../../domain/models/recipe_picture.dart';
import '../../domain/repositories/recipe_picture_repository.dart';
import '../api/api_failures.dart';
import '../api/image_downloader.dart';
import 'user_files.dart';

/// Keeps further pictures and originals in the file area, found by their
/// names (docs/TANDOOR_API.md#recipe-pictures):
///
/// - `yumdoor-recipe-<recipe>-<key>-<position>`: a further picture
/// - `yumdoor-recipe-<recipe>-<key>-original`: the photo it was cut from
/// - `yumdoor-recipe-<recipe>-title-<file>`: the photo of the title picture,
///   as long as that is still the file it was made for
class TandoorRecipePictureRepository implements RecipePictureRepository {
  TandoorRecipePictureRepository(this._files, this._downloader);

  final UserFiles _files;
  final ImageDownloader _downloader;
  final _random = Random();

  /// As large as an original may be.
  static const _maxDownload = 25 * 1024 * 1024;

  static final _further = RegExp(r'^([0-9a-f]{8})-(\d+|original)$');
  static final _title = RegExp(r'^title-(.+)$');

  static String _prefix(int recipeId) => 'yumdoor-recipe-$recipeId-';

  static String _fileName(Uri url) => url.pathSegments.lastOrNull ?? '';

  @override
  Future<RecipePictures> pictures(int recipeId, {required Uri? title}) async {
    final prefix = _prefix(recipeId);
    final further = <RecipePicture>[];
    final originals = <String, PictureOriginal>{};
    PictureOriginal? titleOriginal;
    final leftOver = <int>[];
    for (final file in await _files.startingWith(prefix)) {
      final url = file.url;
      if (url == null) continue;
      final rest = file.name.substring(prefix.length);
      final original = (fileId: file.id, url: url);
      if (_title.firstMatch(rest) case final match?) {
        if (title != null && match[1] == _fileName(title)) {
          if (titleOriginal != null) leftOver.add(titleOriginal.fileId);
          titleOriginal = original;
        } else {
          leftOver.add(file.id);
        }
      } else if (_further.firstMatch(rest) case final match?) {
        final key = match[1]!;
        if (int.tryParse(match[2]!) case final position?) {
          further.add(
            RecipePicture.further(
              key: key,
              fileId: file.id,
              position: position,
              url: url,
            ),
          );
        } else {
          if (originals[key] case final older?) leftOver.add(older.fileId);
          originals[key] = original;
        }
      }
    }
    // Files are oldest first, which decides between equal positions.
    further.sort((a, b) {
      final byPosition = a.position.compareTo(b.position);
      return byPosition != 0 ? byPosition : a.fileId!.compareTo(b.fileId!);
    });
    final withOriginals = [
      for (final picture in further)
        picture.withOriginal(originals.remove(picture.key)),
    ];
    leftOver.addAll([for (final original in originals.values) original.fileId]);
    return RecipePictures(
      title: title == null
          ? null
          : RecipePicture.title(title, original: titleOriginal),
      further: withOriginals,
      leftOver: leftOver,
    );
  }

  @override
  Future<RecipePicture> add(
    int recipeId,
    ImageUpload image, {
    required int position,
    UploadProgress? onProgress,
  }) async {
    // Compiled to JavaScript, `1 << 32` is 0.
    final key = _random.nextInt(0x100000000).toRadixString(16).padLeft(8, '0');
    final file = await _files.upload(
      '${_prefix(recipeId)}$key-$position',
      image,
      onProgress: onProgress,
    );
    return RecipePicture.further(
      key: key,
      fileId: file.id,
      position: position,
      url: file.url ?? (throw const ServerFailure(cause: 'No preview')),
    );
  }

  @override
  Future<RecipePicture> move(
    int recipeId,
    RecipePicture picture,
    int position,
  ) async {
    await _files.rename(
      picture.fileId!,
      '${_prefix(recipeId)}${picture.key}-$position',
    );
    return RecipePicture.further(
      key: picture.key!,
      fileId: picture.fileId!,
      position: position,
      url: picture.url,
      original: picture.original,
    );
  }

  static String _originalName(int recipeId, RecipePicture picture) =>
      _prefix(recipeId) +
      switch (picture.key) {
        null => 'title-${_fileName(picture.url)}',
        final key => '$key-original',
      };

  @override
  Future<PictureOriginal> addOriginal(
    int recipeId,
    RecipePicture picture,
    ImageUpload original,
  ) async {
    final file = await _files.upload(
      _originalName(recipeId, picture),
      original,
    );
    return (
      fileId: file.id,
      url: file.url ?? (throw const ServerFailure(cause: 'No preview')),
    );
  }

  @override
  Future<void> moveOriginal(
    int recipeId,
    PictureOriginal original,
    RecipePicture picture,
  ) => _files.rename(original.fileId, _originalName(recipeId, picture));

  @override
  Future<void> deleteFiles(Iterable<int> fileIds) async {
    for (final id in fileIds) {
      await _files.delete(id);
    }
  }

  @override
  Future<void> deleteAll(int recipeId) async => deleteFiles([
    for (final file in await _files.startingWith(_prefix(recipeId))) file.id,
  ]);

  static const _types = {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
    'gif': 'image/gif',
  };

  @override
  Future<ImageUpload> download(Uri url) async {
    try {
      final bytes = await _downloader.download(url, maxBytes: _maxDownload);
      if (bytes == null) throw const ServerFailure(cause: 'No image');
      final name = _fileName(url);
      final type = _types[name.split('.').last.toLowerCase()];
      return ImageUpload(
        bytes: bytes,
        // Tandoor goes by the ending.
        fileName: type == null ? 'image.jpg' : name,
        mimeType: type ?? 'image/jpeg',
      );
    } on DioException catch (e) {
      throw failureFromDioException(e);
    }
  }
}
