import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:web/web.dart' as web;

import 'image_processor.dart';

/// Draws the photo to a canvas and saves that as JPEG. An `<img>` rather than
/// `createImageBitmap`, as Safari reads HEIC photos only with it; browsers
/// turn it as the camera was held.
class PlatformImageProcessor implements ImageProcessor {
  /// The JPEG qualities tried until the file is small enough.
  static const _qualities = [0.9, 0.8, 0.7, 0.55, 0.4];

  @override
  Future<ProcessedImage?> process(
    Uint8List bytes, {
    Rect? crop,
    int maxSide = maxPhotoSide,
    int maxBytes = maxPhotoBytes,
  }) async {
    final url = web.URL.createObjectURL(web.Blob([bytes.toJS].toJS));
    try {
      final image = web.document.createElement('img') as web.HTMLImageElement
        ..src = url;
      try {
        await image.decode().toDart;
      } catch (_) {
        // Not an image, or one this browser can't read.
        return null;
      }
      if (image.naturalWidth == 0 || image.naturalHeight == 0) return null;
      final (:source, :width, :height) = processedGeometry(
        image.naturalWidth,
        image.naturalHeight,
        crop: crop,
        maxSide: maxSide,
      );
      final canvas =
          web.document.createElement('canvas') as web.HTMLCanvasElement
            ..width = width
            ..height = height;
      final context = canvas.getContext('2d') as web.CanvasRenderingContext2D?;
      if (context == null) return null;
      context
        // JPEG has no transparency; without this it becomes black.
        ..fillStyle = 'white'.toJS
        ..fillRect(0, 0, width, height)
        ..imageSmoothingQuality = 'high'
        ..drawImage(
          image,
          source.left,
          source.top,
          source.width,
          source.height,
          0,
          0,
          width,
          height,
        );
      web.Blob? blob;
      for (final quality in _qualities) {
        blob = await _jpeg(canvas, quality);
        if (blob == null) return null;
        if (blob.size <= maxBytes) break;
      }
      // Safari keeps the memory of a canvas otherwise.
      canvas
        ..width = 0
        ..height = 0;
      final buffer = await blob!.arrayBuffer().toDart;
      return (bytes: buffer.toDart.asUint8List(), mimeType: 'image/jpeg');
    } finally {
      web.URL.revokeObjectURL(url);
    }
  }

  static Future<web.Blob?> _jpeg(web.HTMLCanvasElement canvas, double quality) {
    final done = Completer<web.Blob?>();
    canvas.toBlob(
      ((web.Blob? blob) => done.complete(blob)).toJS,
      'image/jpeg',
      quality.toJS,
    );
    return done.future;
  }
}
