import '../../core/failures.dart';
import 'image_upload.dart';

/// A file kept next to a picture: the photo it was cut from.
typedef PictureOriginal = ({int fileId, Uri url});

/// A picture of a recipe on the server: its title picture, which Tandoor
/// keeps with the recipe, or a further one from the file area
/// (docs/TANDOOR_API.md#recipe-pictures).
final class RecipePicture {
  const RecipePicture.title(this.url, {this.original})
    : key = null,
      fileId = null,
      position = 0;

  const RecipePicture.further({
    required String this.key,
    required int this.fileId,
    required this.position,
    required this.url,
    this.original,
  });

  /// Names a further picture; `null` for the title picture.
  final String? key;

  /// The file of a further picture.
  final int? fileId;

  /// Where a further picture comes, ascending from 1.
  final int position;
  final Uri url;

  /// The whole photo, if the picture is only a part of it or was made
  /// smaller by Tandoor.
  final PictureOriginal? original;

  bool get isTitle => key == null;

  RecipePicture withOriginal(PictureOriginal? original) => switch (key) {
    null => RecipePicture.title(url, original: original),
    final key => RecipePicture.further(
      key: key,
      fileId: fileId!,
      position: position,
      url: url,
      original: original,
    ),
  };

  /// The title picture is known by its file name, which is new for every
  /// upload; the rest of the address may differ between requests.
  bool isSame(RecipePicture other) => isTitle
      ? other.isTitle &&
            other.url.pathSegments.lastOrNull == url.pathSegments.lastOrNull
      : other.fileId == fileId;
}

/// All pictures of a recipe on the server.
final class RecipePictures {
  const RecipePictures({
    this.title,
    this.further = const [],
    this.leftOver = const [],
  });

  final RecipePicture? title;

  /// In the order they are shown, after [title].
  final List<RecipePicture> further;

  /// Files that belong to no picture any more, e.g. since the title picture
  /// was changed in Tandoor. Deleted with the next change.
  final List<int> leftOver;

  List<RecipePicture> get all => [?title, ...further];
}

/// A picture in the recipe editor. Changes are made on the server when the
/// recipe is saved.
final class DraftPicture {
  const DraftPicture({
    required this.id,
    this.stored,
    this.upload,
    this.original,
    this.importUrl,
    this.keptOriginal,
    this.failure,
    this.progress,
  });

  /// A picture as it is on the server.
  factory DraftPicture.stored(RecipePicture stored) => DraftPicture(
    id: 'stored-${stored.key ?? stored.url}',
    stored: stored,
    keptOriginal: stored.original,
  );

  /// Tells the pictures apart while editing.
  final String id;

  /// What it is on the server; `null` for a new one.
  final RecipePicture? stored;

  /// What it will be: a new photo, or a new part of the stored one. `null` to
  /// leave it as [stored].
  final ImageUpload? upload;

  /// The whole photo [upload] was cut from, to be stored with it.
  final ImageUpload? original;

  /// The whole photo that is on the server already.
  final PictureOriginal? keptOriginal;

  /// Where the server loads it from when saving: the picture of an imported
  /// recipe.
  final Uri? importUrl;

  /// Why the last save didn't store it.
  final Failure? failure;

  /// How much of it is sent, 0 to 1, while it is being stored.
  final double? progress;

  /// Whether it has to be sent to the server.
  bool get isChanged => stored == null || upload != null;

  /// Whether the app has or may load the picture itself. Not one from
  /// another site.
  bool get isVisible => upload != null || stored != null;

  DraftPicture cut(ImageUpload part, {ImageUpload? from}) => DraftPicture(
    id: id,
    stored: stored,
    upload: part,
    original: from ?? original,
    keptOriginal: from == null ? keptOriginal : null,
  );

  DraftPicture withState({Failure? failure, double? progress}) => DraftPicture(
    id: id,
    stored: stored,
    upload: upload,
    original: original,
    importUrl: importUrl,
    keptOriginal: keptOriginal,
    failure: failure,
    progress: progress,
  );
}
