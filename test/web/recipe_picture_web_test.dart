@TestOn('browser')
library;

import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandoor_api/tandoor_api.dart' as api;
import 'package:yumdoor/data/api/image_downloader.dart';
import 'package:yumdoor/data/repositories/tandoor_recipe_picture_repository.dart';
import 'package:yumdoor/data/repositories/user_files.dart';
import 'package:yumdoor/domain/models/image_upload.dart';

import '../fakes/fake_http_adapter.dart';

void main() {
  // Numbers behave differently once compiled to JavaScript.
  test('a further picture gets its key', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.com'))
      ..httpClientAdapter = FakeHttpAdapter(
        (_) => jsonResponse({
          'id': 5,
          'preview': 'https://example.com/media/files/a.png',
        }, status: 201),
      );
    final pictures = TandoorRecipePictureRepository(
      UserFiles(
        api.TandoorApi(dio: dio, interceptors: const []).getApiApi(),
        dio,
      ),
      ImageDownloader(),
    );

    final added = await pictures.add(
      7,
      ImageUpload(
        bytes: Uint8List(3),
        fileName: 'a.png',
        mimeType: 'image/png',
      ),
      position: 1,
    );

    expect(added.key, matches(RegExp(r'^[0-9a-f]{8}$')));
  });
}
