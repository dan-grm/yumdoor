import 'dart:typed_data';
import 'dart:ui';

import 'image_processor_stub.dart'
    if (dart.library.js_interop) 'image_processor_web.dart';

/// Prepares photos for uploading: crops and shrinks them. The result is a new
/// file without the photo's metadata, such as where it was taken, and turned
/// the way the camera was held.
abstract interface class ImageProcessor {
  /// The image processor for the current platform.
  factory ImageProcessor() = PlatformImageProcessor;

  /// [bytes] cut to [crop], at most [maxSide] pixels wide and high and, if
  /// the platform can, at most [maxBytes] large. Never enlarged.
  ///
  /// [crop] is in fractions of the image as shown (0 to 1). Of an animation,
  /// only the first picture is kept. `null` if the platform can't read the
  /// image.
  Future<ProcessedImage?> process(
    Uint8List bytes, {
    Rect? crop,
    int maxSide = maxPhotoSide,
    int maxBytes = maxPhotoBytes,
  });
}

typedef ProcessedImage = ({Uint8List bytes, String mimeType});

/// The longest side of an uploaded photo: enough to crop it later and still
/// fill a screen.
const maxPhotoSide = 2048;

/// The size photos are compressed to. nginx, a common proxy in front of
/// Tandoor, refuses more than 1 MB unless told otherwise
/// (docs/TANDOOR_API.md#recipe-images).
const maxPhotoBytes = 900 * 1000;

/// The part of an image of [width] × [height] in [crop], in whole pixels, and
/// its size when no side is longer than [maxSide].
({Rect source, int width, int height}) processedGeometry(
  int width,
  int height, {
  Rect? crop,
  required int maxSide,
}) {
  final area = (crop ?? const Rect.fromLTWH(0, 0, 1, 1)).intersect(
    const Rect.fromLTWH(0, 0, 1, 1),
  );
  final left = (area.left * width).round().clamp(0, width - 1);
  final top = (area.top * height).round().clamp(0, height - 1);
  final right = (area.right * width).round().clamp(left + 1, width);
  final bottom = (area.bottom * height).round().clamp(top + 1, height);
  final source = Rect.fromLTRB(
    left.toDouble(),
    top.toDouble(),
    right.toDouble(),
    bottom.toDouble(),
  );
  final scale = source.longestSide > maxSide
      ? maxSide / source.longestSide
      : 1.0;
  int scaled(double side) => (side * scale).round().clamp(1, maxSide);
  return (
    source: source,
    width: scaled(source.width),
    height: scaled(source.height),
  );
}
