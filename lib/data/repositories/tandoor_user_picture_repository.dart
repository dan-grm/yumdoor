import '../../core/failures.dart';
import '../../domain/models/image_upload.dart';
import '../../domain/repositories/user_picture_repository.dart';
import '../api/api_failures.dart';
import 'current_user.dart';
import 'user_files.dart';

/// Keeps each user's picture in the file area, under the same name; Tandoor
/// records who uploaded it (docs/TANDOOR_API.md#user-files).
class TandoorUserPictureRepository implements UserPictureRepository {
  TandoorUserPictureRepository(this._files, this._currentUser);

  final UserFiles _files;
  final CurrentUser _currentUser;

  static const fileName = 'yumdoor-avatar';

  Future<List<StoredFile>> _all() async => [
    for (final file in await _files.startingWith(fileName))
      if (file.name == fileName) file,
  ];

  @override
  Future<Map<int, Uri>> pictures() async {
    try {
      return {
        // The newest of a user wins.
        for (final StoredFile(:createdBy, :url) in await _all())
          ?createdBy: ?url,
      };
    } on UnauthorizedFailure {
      return const {};
    }
  }

  @override
  Future<void> setOwn(
    ImageUpload image, {
    void Function(double progress)? onProgress,
  }) async {
    final file = await _files.upload(fileName, image, onProgress: onProgress);
    try {
      await _deleteOwn(before: file.id);
    } on Failure {
      // The new one is shown all the same.
    }
  }

  @override
  Future<void> removeOwn() => _deleteOwn();

  Future<void> _deleteOwn({int? before}) async {
    final me = await guardRequest(_currentUser.id);
    for (final file in await _all()) {
      if (file.createdBy == me && (before == null || file.id < before)) {
        await _files.delete(file.id);
      }
    }
  }
}
