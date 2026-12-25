import '../../core/failures.dart';
import '../models/image_upload.dart';
import '../models/recipe_picture.dart';

typedef UploadProgress = void Function(double progress);

/// The pictures of recipes besides the title picture, and the photos that
/// pictures were cut from. The title picture itself is the recipe's
/// (`RecipeRepository.uploadImage`). Methods throw a [Failure].
abstract interface class RecipePictureRepository {
  /// The pictures of the recipe [recipeId], whose title picture is at
  /// [title].
  Future<RecipePictures> pictures(int recipeId, {required Uri? title});

  /// Stores [image] as a further picture at [position].
  Future<RecipePicture> add(
    int recipeId,
    ImageUpload image, {
    required int position,
    UploadProgress? onProgress,
  });

  /// Moves a further picture to [position].
  Future<RecipePicture> move(int recipeId, RecipePicture picture, int position);

  /// Stores [original] as the whole photo of [picture].
  Future<PictureOriginal> addOriginal(
    int recipeId,
    RecipePicture picture,
    ImageUpload original,
  );

  /// Makes the stored [original] that of [picture].
  Future<void> moveOriginal(
    int recipeId,
    PictureOriginal original,
    RecipePicture picture,
  );

  /// Deletes files; those that are gone already count.
  Future<void> deleteFiles(Iterable<int> fileIds);

  /// Deletes all further pictures and originals of a deleted recipe.
  Future<void> deleteAll(int recipeId);

  /// The picture at [url] on the server.
  Future<ImageUpload> download(Uri url);
}
