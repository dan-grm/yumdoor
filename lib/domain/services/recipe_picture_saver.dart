import '../../core/failures.dart';
import '../models/image_upload.dart';
import '../models/recipe_picture.dart';
import '../repositories/recipe_picture_repository.dart';
import '../repositories/recipe_repository.dart';

/// How saving the pictures went.
typedef SavedPictures = ({
  /// What is on the server now.
  RecipePictures stored,

  /// The editor's pictures: those stored now, and as before those that
  /// weren't, with their `failure`.
  List<DraftPicture> pictures,

  /// Why something other than storing a picture failed: deleting or
  /// reordering. Saving again completes it.
  Failure? failure,
});

/// Whether [wanted] is just what is [stored].
bool samePictures(RecipePictures stored, List<DraftPicture> wanted) {
  final all = stored.all;
  if (all.length != wanted.length) return false;
  for (final (index, picture) in wanted.indexed) {
    if (picture.isChanged || !picture.stored!.isSame(all[index])) return false;
  }
  return true;
}

/// Makes the pictures of a recipe on the server what the editor shows.
///
/// Each picture is stored on its own; one that fails doesn't stop the others,
/// and saving again continues where it stopped. Nothing is deleted or
/// replaced before what should stay of it is stored elsewhere.
class RecipePictureSaver {
  const RecipePictureSaver(this._recipes, this._pictures);

  final RecipeRepository _recipes;
  final RecipePictureRepository _pictures;

  /// Tandoor makes larger title pictures smaller
  /// (docs/TANDOOR_API.md#recipe-images), so the photo is kept as well.
  static const titleLimit = 500 * 1000;

  /// [onRescued] is awaited before the title picture on the server is
  /// replaced, with its photo among the pictures: from then on only the app
  /// has it until it is stored again.
  Future<SavedPictures> save(
    int recipeId, {
    required RecipePictures stored,
    required List<DraftPicture> wanted,
    void Function(List<DraftPicture> pictures)? onChange,
    Future<void> Function(List<DraftPicture> pictures)? onRescued,
  }) async {
    final run = _Run(
      _recipes,
      _pictures,
      recipeId,
      stored,
      [for (final picture in wanted) picture.withState()],
      onChange ?? (_) {},
      onRescued,
    );
    await run.save();
    return (
      stored: RecipePictures(
        title: run.title,
        further: run.further,
        leftOver: run.leftOver,
      ),
      pictures: run.pictures,
      failure: run.failure,
    );
  }
}

class _Run {
  _Run(
    this.recipes,
    this.repository,
    this.recipeId,
    RecipePictures stored,
    this.pictures,
    this.onChange,
    this.onRescued,
  ) : title = stored.title,
      oldTitleId = pictures
          .where((picture) => picture.stored?.isTitle ?? false)
          .firstOrNull
          ?.id,
      further = [...stored.further],
      leftOver = [...stored.leftOver];

  final RecipeRepository recipes;
  final RecipePictureRepository repository;
  final int recipeId;
  final List<DraftPicture> pictures;
  final void Function(List<DraftPicture>) onChange;
  final Future<void> Function(List<DraftPicture>)? onRescued;

  /// The editor's id of what is the title picture so far, if it stays.
  final String? oldTitleId;

  // What is on the server.
  RecipePicture? title;
  final List<RecipePicture> further;
  final List<int> leftOver;

  Failure? failure;

  /// Whether [title] is no longer what it was at the start.
  var _titleReplaced = false;

  void _set(int index, DraftPicture picture) {
    pictures[index] = picture;
    onChange([...pictures]);
  }

  UploadProgress _progress(int index) =>
      (progress) => _set(index, pictures[index].withState(progress: progress));

  Future<void> save() async {
    final first = pictures.firstOrNull;
    final newTitle =
        first != null &&
        (first.isChanged || !first.stored!.isTitle || title == null);
    final importsFurther = pictures.skip(1).any(_imports);
    if ((newTitle || importsFurther) && !await _rescueTitle()) return;

    for (var i = 1; i < pictures.length; i++) {
      if (pictures[i].isChanged) await _store(i, _storeFurther);
    }
    if (pictures.isEmpty) {
      if (title != null) {
        await _tidy(() async {
          await recipes.removeImage(recipeId);
          _dropTitle();
        });
      }
    } else if (pictures.first case final first
        when first.isChanged || !first.stored!.isTitle) {
      await _store(0, _storeTitle);
    }
    await _tidy(_deleteUnused);
    await _tidy(_reorder);
  }

  static bool _imports(DraftPicture picture) =>
      picture.importUrl != null && picture.upload == null;

  /// Before the title picture is replaced: gets its photo if it stays as
  /// another picture (or is overwritten on the way, see [_imported]).
  Future<bool> _rescueTitle() async {
    for (final (index, picture) in pictures.indexed) {
      if (!(picture.stored?.isTitle ?? false)) continue;
      if (index == 0 && !pictures.skip(1).any(_imports)) continue;
      try {
        final upload =
            picture.upload ?? await repository.download(picture.stored!.url);
        _set(
          index,
          DraftPicture(
            id: picture.id,
            upload: upload,
            original: picture.original,
            keptOriginal: picture.keptOriginal,
          ),
        );
        await onRescued?.call([...pictures]);
      } on Object catch (error) {
        _set(index, picture.withState(failure: _asFailure(error)));
        return false;
      }
    }
    return true;
  }

  Future<void> _store(
    int index,
    Future<RecipePicture> Function(int index) store,
  ) async {
    _set(index, pictures[index].withState(progress: 0));
    try {
      final stored = await store(index);
      _set(
        index,
        DraftPicture(
          id: pictures[index].id,
          stored: stored,
          keptOriginal: stored.original,
        ),
      );
    } on Object catch (error) {
      final picture = pictures[index];
      _set(
        index,
        DraftPicture(
          id: picture.id,
          // Still the title picture, which must not be lost.
          stored: index > 0 && picture.id == oldTitleId && !_titleReplaced
              ? title
              : picture.stored,
          upload: picture.upload,
          original: picture.original,
          importUrl: picture.importUrl,
          keptOriginal: picture.keptOriginal,
          failure: _asFailure(error),
        ),
      );
    }
  }

  Future<RecipePicture> _storeFurther(int index) async {
    final picture = pictures[index];
    final upload = picture.upload ?? await _imported(picture.importUrl!);
    final added = await repository.add(
      recipeId,
      upload,
      position: index,
      onProgress: _progress(index),
    );
    // Known from here on, so it is deleted if its original can't be stored.
    further.add(added);
    final done = await _withOriginal(added, picture, picture.original);
    further[further.indexOf(added)] = done;
    return done;
  }

  /// The photo at [url] on another site. Only the server may load it, and
  /// only as title picture (docs/TANDOOR_API.md#recipe-images).
  Future<ImageUpload> _imported(Uri url) async {
    try {
      final stored = await recipes.importImage(recipeId, url);
      _dropTitle();
      title = RecipePicture.title(stored);
      return await repository.download(stored);
    } on Object {
      // Tandoor removes the title picture if it can't load the new one.
      _dropTitle();
      rethrow;
    }
  }

  Future<RecipePicture> _storeTitle(int _) async {
    // The old title picture isn't stored elsewhere yet: replacing it would
    // lose it.
    for (final picture in pictures.skip(1)) {
      if (picture.failure case final failure? when picture.id == oldTitleId) {
        throw failure;
      }
    }
    final picture = pictures.first;
    final ImageUpload? upload;
    final Uri url;
    if (_imports(picture)) {
      upload = null;
      try {
        url = await recipes.importImage(recipeId, picture.importUrl!);
      } on Object {
        _dropTitle();
        rethrow;
      }
    } else {
      upload = picture.upload ?? await repository.download(picture.stored!.url);
      url = await recipes.uploadImage(
        recipeId,
        upload,
        onProgress: _progress(0),
      );
    }
    _dropTitle();
    final stored = title = RecipePicture.title(url);
    final shrunk =
        upload != null && upload.bytes.length > RecipePictureSaver.titleLimit;
    return title = await _withOriginal(
      stored,
      picture,
      picture.original ??
          (picture.keptOriginal == null && shrunk ? upload : null),
    );
  }

  Future<RecipePicture> _withOriginal(
    RecipePicture stored,
    DraftPicture picture,
    ImageUpload? original,
  ) async {
    if (original != null) {
      try {
        return stored.withOriginal(
          await repository.addOriginal(recipeId, stored, original),
        );
      } on ServerFailure catch (failure) {
        // The file area is switched off or full, or closed to guests: the
        // picture itself is stored, and trying again wouldn't help.
        if (failure.statusCode != 400) rethrow;
        return stored;
      } on UnauthorizedFailure {
        return stored;
      }
    }
    if (picture.keptOriginal case final kept?) {
      await repository.moveOriginal(recipeId, kept, stored);
      _forgetOriginal(kept);
      return stored.withOriginal(kept);
    }
    return stored;
  }

  /// [original] belongs to another picture now.
  void _forgetOriginal(PictureOriginal original) {
    leftOver.remove(original.fileId);
    for (final (index, picture) in further.indexed) {
      if (picture.original?.fileId == original.fileId) {
        further[index] = picture.withOriginal(null);
      }
    }
    if (title?.original?.fileId == original.fileId) {
      title = title!.withOriginal(null);
    }
  }

  /// The title picture is gone or replaced; its original may still be needed.
  void _dropTitle() {
    if (title?.original case final original?) leftOver.add(original.fileId);
    title = null;
    _titleReplaced = true;
  }

  Future<void> _tidy(Future<void> Function() task) async {
    try {
      await task();
    } on Object catch (error) {
      failure ??= _asFailure(error);
    }
  }

  /// Deletes the files no picture uses any more, also not one that couldn't
  /// be stored this time.
  Future<void> _deleteUnused() async {
    final usedFiles = {
      for (final picture in pictures) ...[
        ?picture.stored?.fileId,
        ?picture.keptOriginal?.fileId,
      ],
    };
    // A picture is deleted before its original, so that no part is left
    // without its photo if this stops halfway.
    for (final picture in [...further]) {
      if (usedFiles.contains(picture.fileId)) continue;
      await repository.deleteFiles([picture.fileId!]);
      further.remove(picture);
      if (picture.original case final original?) leftOver.add(original.fileId);
    }
    for (final id in [...leftOver]) {
      if (usedFiles.contains(id)) continue;
      await repository.deleteFiles([id]);
      leftOver.remove(id);
    }
    // One replaced by its new part keeps the original, which moved; one cut
    // from another photo doesn't.
    for (final (index, picture) in further.indexed) {
      if (picture.original case final original?
          when !usedFiles.contains(original.fileId)) {
        await repository.deleteFiles([original.fileId]);
        further[index] = picture.withOriginal(null);
      }
    }
    if (title?.original case final original?
        // Not if the old one is still there because the new one failed.
        when pictures.isNotEmpty &&
            pictures.first.failure == null &&
            !usedFiles.contains(original.fileId)) {
      await repository.deleteFiles([original.fileId]);
      title = title!.withOriginal(null);
    }
  }

  Future<void> _reorder() async {
    for (final (index, picture) in pictures.indexed) {
      final stored = picture.stored;
      if (index == 0 || stored == null || stored.isTitle) continue;
      if (stored.position == index) continue;
      final moved = await repository.move(recipeId, stored, index);
      further[further.indexWhere(stored.isSame)] = moved;
      _set(
        index,
        DraftPicture(
          id: picture.id,
          stored: moved,
          upload: picture.upload,
          original: picture.original,
          keptOriginal: picture.keptOriginal,
          failure: picture.failure,
        ),
      );
    }
    further.sort((a, b) => a.position.compareTo(b.position));
  }
}

Failure _asFailure(Object error) =>
    error is Failure ? error : ServerFailure(cause: error);
