import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/platform/image_picker/image_picker_service.dart';
import 'package:yumdoor/platform/image_processor/image_processor.dart';

import 'dart:typed_data';

void main() {
  test('the longest side is limited, the shape kept', () {
    final wide = processedGeometry(4000, 1000, maxSide: 2000);
    expect((wide.width, wide.height), (2000, 500));
    final tall = processedGeometry(30, 60, maxSide: 2000);
    expect((tall.width, tall.height), (30, 60));
  });

  test('a crop stays within the image', () {
    final cropped = processedGeometry(
      100,
      100,
      crop: const Rect.fromLTRB(0.5, -1, 2, 0.5),
      maxSide: 512,
    );
    expect(cropped.source, const Rect.fromLTRB(50, 0, 100, 50));
    // Never empty.
    final tiny = processedGeometry(
      100,
      100,
      crop: const Rect.fromLTWH(1, 1, 0, 0),
      maxSide: 512,
    );
    expect((tiny.width, tiny.height), (1, 1));
  });

  test('recognizes HEIC photos', () {
    Uint8List file(String brand) => Uint8List.fromList([
      0, 0, 0, 24, //
      ...'ftyp$brand'.codeUnits,
    ]);
    expect(isHeic(file('heic')), isTrue);
    expect(isHeic(file('mif1')), isTrue);
    expect(isHeic(file('isom')), isFalse);
    expect(isHeic(Uint8List(3)), isFalse);
  });
}
