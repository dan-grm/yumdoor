import 'dart:typed_data';
import 'dart:ui';

import 'image_processor.dart';

/// Everywhere but on the web: Flutter's own decoder. It writes only PNG, so
/// the result can be larger than asked for.
class PlatformImageProcessor implements ImageProcessor {
  @override
  Future<ProcessedImage?> process(
    Uint8List bytes, {
    Rect? crop,
    int maxSide = maxPhotoSide,
    int maxBytes = maxPhotoBytes,
  }) async {
    final Image image;
    try {
      final codec = await instantiateImageCodec(bytes);
      image = (await codec.getNextFrame()).image;
      codec.dispose();
    } on Object {
      return null;
    }
    final (:source, :width, :height) = processedGeometry(
      image.width,
      image.height,
      crop: crop,
      maxSide: maxSide,
    );
    final recorder = PictureRecorder();
    Canvas(recorder).drawImageRect(
      image,
      source,
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      Paint()..filterQuality = FilterQuality.medium,
    );
    final picture = recorder.endRecording();
    final result = await picture.toImage(width, height);
    final data = await result.toByteData(format: ImageByteFormat.png);
    image.dispose();
    picture.dispose();
    result.dispose();
    return data == null
        ? null
        : (bytes: data.buffer.asUint8List(), mimeType: 'image/png');
  }
}
