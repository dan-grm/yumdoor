import 'dart:typed_data';
import 'dart:ui';

import 'package:yumdoor/platform/image_processor/image_processor.dart';

/// [ImageProcessor] for tests: answers with [result], or the same bytes.
class FakeImageProcessor implements ImageProcessor {
  final calls = <({Uint8List bytes, Rect? crop, int maxSide})>[];
  ProcessedImage? result;

  /// As if the platform couldn't read the image.
  bool fails = false;

  @override
  Future<ProcessedImage?> process(
    Uint8List bytes, {
    Rect? crop,
    int maxSide = maxPhotoSide,
    int maxBytes = maxPhotoBytes,
  }) async {
    calls.add((bytes: bytes, crop: crop, maxSide: maxSide));
    if (fails) return null;
    return result ?? (bytes: bytes, mimeType: 'image/png');
  }
}
