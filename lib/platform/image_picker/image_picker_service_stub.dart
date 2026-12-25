import 'image_picker_service.dart';

/// Native placeholder until the native builds use `image_picker`: offers
/// nothing and picks nothing.
class PlatformImagePickerService implements ImagePickerService {
  @override
  bool get canUseCamera => false;

  @override
  bool get supportsDrop => false;

  @override
  Future<ImagePickResult?> pickFromCamera({void Function()? onReading}) async =>
      null;

  @override
  Future<ImagePickResult?> pickFile({void Function()? onReading}) async => null;

  @override
  Future<List<ImagePickResult>> pickFiles({
    void Function(int count)? onReading,
  }) async => const [];

  @override
  Stream<ImageDropEvent> get drops => const Stream.empty();

  @override
  void dispose() {}
}
