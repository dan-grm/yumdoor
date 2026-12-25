import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/domain/models/image_upload.dart';
import 'package:yumdoor/domain/models/recipe_picture.dart';
import 'package:yumdoor/domain/repositories/recipe_picture_repository.dart';

import 'fake_image_picker_service.dart' show pngBytes;

/// [RecipePictureRepository] for tests, with the files of all recipes in
/// memory. File 5 is at `https://example.com/files/5.png`.
class FakeRecipePictureRepository implements RecipePictureRepository {
  /// Further pictures by recipe, as [pictures] returns them.
  final further = <int, List<RecipePicture>>{};

  /// The originals of title pictures by the picture's URL.
  final titleOriginals = <Uri, PictureOriginal>{};
  final leftOver = <int, List<int>>{};

  /// What was sent, by file id.
  final files = <int, ImageUpload>{};

  final deleted = <int>[];
  final deletedRecipes = <int>[];

  /// What was called, in order.
  final calls = <String>[];

  /// Thrown by every method.
  Failure? failure;

  /// Thrown by the methods called so (as in [calls]).
  final failures = <String, Failure>{};

  /// Holds back [add] until it completes.
  Future<void>? addGate;

  var _nextId = 100;

  static Uri fileUrl(int id) => Uri.parse('https://example.com/files/$id.png');

  void _call(String name) {
    calls.add(name);
    if (failure ?? failures[name.split(' ').first] case final failure?) {
      throw failure;
    }
  }

  /// Puts a picture on the server.
  RecipePicture put(int recipeId, {bool withOriginal = false}) {
    final id = _nextId++;
    final list = further[recipeId] ??= [];
    final picture = RecipePicture.further(
      key: 'key$id',
      fileId: id,
      position: list.length + 1,
      url: fileUrl(id),
      original: withOriginal
          ? (fileId: _nextId, url: fileUrl(_nextId++))
          : null,
    );
    list.add(picture);
    return picture;
  }

  @override
  Future<RecipePictures> pictures(int recipeId, {required Uri? title}) async {
    _call('pictures $recipeId');
    return RecipePictures(
      title: title == null
          ? null
          : RecipePicture.title(title, original: titleOriginals[title]),
      further: [...further[recipeId] ?? const []]
        ..sort((a, b) => a.position.compareTo(b.position)),
      leftOver: [...leftOver[recipeId] ?? const []],
    );
  }

  @override
  Future<RecipePicture> add(
    int recipeId,
    ImageUpload image, {
    required int position,
    UploadProgress? onProgress,
  }) async {
    onProgress?.call(0.5);
    await addGate;
    _call('add ${image.fileName} $position');
    final id = _nextId++;
    files[id] = image;
    final picture = RecipePicture.further(
      key: 'key$id',
      fileId: id,
      position: position,
      url: fileUrl(id),
    );
    (further[recipeId] ??= []).add(picture);
    return picture;
  }

  void _replace(int recipeId, RecipePicture picture) {
    final list = further[recipeId]!;
    list[list.indexWhere(picture.isSame)] = picture;
  }

  @override
  Future<RecipePicture> move(
    int recipeId,
    RecipePicture picture,
    int position,
  ) async {
    _call('move ${picture.fileId} $position');
    final moved = RecipePicture.further(
      key: picture.key!,
      fileId: picture.fileId!,
      position: position,
      url: picture.url,
      original: picture.original,
    );
    _replace(recipeId, moved);
    return moved;
  }

  @override
  Future<PictureOriginal> addOriginal(
    int recipeId,
    RecipePicture picture,
    ImageUpload original,
  ) async {
    _call('addOriginal ${original.fileName}');
    final id = _nextId++;
    files[id] = original;
    final stored = (fileId: id, url: fileUrl(id));
    await moveOriginal(recipeId, stored, picture, log: false);
    return stored;
  }

  @override
  Future<void> moveOriginal(
    int recipeId,
    PictureOriginal original,
    RecipePicture picture, {
    bool log = true,
  }) async {
    if (log) _call('moveOriginal ${original.fileId}');
    titleOriginals.removeWhere((_, o) => o.fileId == original.fileId);
    for (final other in [...further[recipeId] ?? const <RecipePicture>[]]) {
      if (other.original?.fileId == original.fileId) {
        _replace(recipeId, other.withOriginal(null));
      }
    }
    if (picture.isTitle) {
      titleOriginals[picture.url] = original;
    } else {
      _replace(recipeId, picture.withOriginal(original));
    }
  }

  @override
  Future<void> deleteFiles(Iterable<int> fileIds) async {
    for (final id in fileIds) {
      _call('delete $id');
      deleted.add(id);
      titleOriginals.removeWhere((_, o) => o.fileId == id);
      for (final list in further.values) {
        list.removeWhere((p) => p.fileId == id);
        for (final picture in [...list]) {
          if (picture.original?.fileId == id) {
            list[list.indexOf(picture)] = picture.withOriginal(null);
          }
        }
      }
      for (final list in leftOver.values) {
        list.remove(id);
      }
    }
  }

  @override
  Future<void> deleteAll(int recipeId) async {
    _call('deleteAll $recipeId');
    deletedRecipes.add(recipeId);
    further.remove(recipeId);
  }

  @override
  Future<ImageUpload> download(Uri url) async {
    _call('download $url');
    return ImageUpload(
      bytes: pngBytes,
      fileName: url.pathSegments.last,
      mimeType: 'image/png',
    );
  }
}
