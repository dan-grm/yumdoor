import '../../core/failures.dart';
import '../models/image_upload.dart';

/// The profile pictures of the users of the space. Methods throw a [Failure].
abstract interface class UserPictureRepository {
  /// Where the pictures are, by user id. Users without one are left out.
  /// Empty if the current user may not see them (Tandoor's guests).
  Future<Map<int, Uri>> pictures();

  /// Makes [image] the current user's picture. [onProgress] is told how much
  /// is sent, from 0 to 1. If it fails, the old one stays.
  Future<void> setOwn(
    ImageUpload image, {
    void Function(double progress)? onProgress,
  });

  /// Removes the current user's picture.
  Future<void> removeOwn();
}
