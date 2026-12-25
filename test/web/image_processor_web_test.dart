@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:web/web.dart' as web;
import 'package:yumdoor/platform/image_picker/image_picker_service.dart';
import 'package:yumdoor/platform/image_processor/image_processor.dart';

/// A photo of [width] × [height]: red on the left, blue on the right, with
/// [noise] so it compresses badly.
Future<Uint8List> _photo(
  int width,
  int height, {
  bool noise = false,
  String type = 'image/jpeg',
}) async {
  final canvas = web.document.createElement('canvas') as web.HTMLCanvasElement
    ..width = width
    ..height = height;
  final context = canvas.getContext('2d')! as web.CanvasRenderingContext2D
    ..fillStyle = 'red'.toJS
    ..fillRect(0, 0, width / 2, height)
    ..fillStyle = 'blue'.toJS
    ..fillRect(width / 2, 0, width / 2, height);
  if (noise) {
    final random = Random(1);
    final data = context.createImageData(width.toJS, height);
    final pixels = data.data.toDart;
    for (var i = 0; i < pixels.length; i++) {
      pixels[i] = i % 4 == 3 ? 255 : random.nextInt(256);
    }
    context.putImageData(data, 0, 0);
  }
  final done = Completer<web.Blob?>();
  canvas.toBlob(((web.Blob? blob) => done.complete(blob)).toJS, type, 1.0.toJS);
  final buffer = await (await done.future)!.arrayBuffer().toDart;
  return buffer.toDart.asUint8List();
}

/// [jpeg] with an EXIF block saying it was taken upright (turned by 90°).
Uint8List _turned(Uint8List jpeg) => Uint8List.fromList([
  ...jpeg.sublist(0, 2),
  0xFF, 0xE1, 0, 34, ...'Exif'.codeUnits, 0, 0, //
  0x4D, 0x4D, 0, 42, 0, 0, 0, 8, 0, 1, //
  0x01, 0x12, 0, 3, 0, 0, 0, 1, 0, 6, 0, 0, 0, 0, 0, 0,
  ...jpeg.sublist(2),
]);

Future<(int, int, Color)> _read(Uint8List bytes) async {
  final codec = await instantiateImageCodec(bytes);
  final image = (await codec.getNextFrame()).image;
  final data = (await image.toByteData())!;
  final at = (image.height ~/ 2 * image.width + image.width ~/ 10) * 4;
  return (
    image.width,
    image.height,
    Color.fromARGB(
      255,
      data.getUint8(at),
      data.getUint8(at + 1),
      data.getUint8(at + 2),
    ),
  );
}

void main() {
  final processor = ImageProcessor();

  test('shrinks a large photo to a size proxies accept', () async {
    final photo = await _photo(3000, 2000, noise: true);
    expect(photo.length, greaterThan(maxPhotoBytes * 4));

    final result = (await processor.process(photo))!;

    expect(result.mimeType, 'image/jpeg');
    expect(sniffImageType(result.bytes), 'image/jpeg');
    final (width, height, _) = await _read(result.bytes);
    expect((width, height), (2048, 1365));
    expect(result.bytes.length, lessThan(photo.length ~/ 3));
  });

  test('crops, and never enlarges', () async {
    final photo = await _photo(400, 200);
    final result = (await processor.process(
      photo,
      crop: const Rect.fromLTRB(0.5, 0, 1, 1),
    ))!;
    final (width, height, color) = await _read(result.bytes);
    expect((width, height), (200, 200));
    expect(color.b, greaterThan(0.9));
    expect(color.r, lessThan(0.1));
  });

  test('turns the photo as it was taken and drops the metadata', () async {
    final photo = _turned(await _photo(400, 200));
    final result = (await processor.process(photo))!;
    final (width, height, _) = await _read(result.bytes);
    expect((width, height), (200, 400));
    expect(String.fromCharCodes(result.bytes), isNot(contains('Exif')));
  });

  test('says when the browser cannot read it', () async {
    expect(
      await processor.process(Uint8List.fromList(List.filled(50, 7))),
      isNull,
    );
  });

  test('the picker hands over shrunk photos', () async {
    final photo = await _photo(2500, 500, type: 'image/png');
    final picker = ImagePickerService();
    addTearDown(picker.dispose);
    final pick = picker.pickFile();
    final transfer = web.DataTransfer()
      ..items.add(web.File([photo.toJS].toJS, 'Kuchen.png'));
    final input =
        web.document.querySelector('input[type=file]')! as web.HTMLInputElement;
    input
      ..files = transfer.files
      ..dispatchEvent(web.Event('change'));

    final result = await pick as PickedImage;
    expect(result.fileName, 'Kuchen.jpg');
    final (width, height, _) = await _read(result.bytes);
    expect((width, height), (2048, 410));
  });
}
