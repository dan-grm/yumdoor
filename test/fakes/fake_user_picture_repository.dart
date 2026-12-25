import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/domain/models/image_upload.dart';
import 'package:yumdoor/domain/repositories/user_picture_repository.dart';

/// [UserPictureRepository] for tests. The current user is [me].
class FakeUserPictureRepository implements UserPictureRepository {
  FakeUserPictureRepository([Map<int, Uri> pictures = const {}, this.me = 1])
    : stored = {...pictures};

  final Map<int, Uri> stored;
  final int me;
  final uploads = <ImageUpload>[];

  /// Thrown by [setOwn] and [removeOwn].
  Failure? failure;

  @override
  Future<Map<int, Uri>> pictures() async => {...stored};

  @override
  Future<void> setOwn(
    ImageUpload image, {
    void Function(double progress)? onProgress,
  }) async {
    onProgress?.call(0.5);
    if (failure case final failure?) throw failure;
    uploads.add(image);
    stored[me] = Uri.parse('https://example.com/${uploads.length}.png');
  }

  @override
  Future<void> removeOwn() async {
    if (failure case final failure?) throw failure;
    stored.remove(me);
  }
}
