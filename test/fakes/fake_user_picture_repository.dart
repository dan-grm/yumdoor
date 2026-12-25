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

  /// Whether the user is a guest, who has no access to the pictures.
  bool guest = false;

  /// Holds back [setOwn] until it completes.
  Future<void>? gate;

  /// Thrown by [setOwn] and [removeOwn].
  Failure? failure;

  @override
  Future<Map<int, Uri>?> pictures() async => guest ? null : {...stored};

  @override
  Future<void> setOwn(
    ImageUpload image, {
    void Function(double progress)? onProgress,
  }) async {
    onProgress?.call(0.5);
    await gate;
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
