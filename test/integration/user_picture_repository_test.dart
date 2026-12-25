@Tags(['integration'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/data/api/tandoor_dio.dart';
import 'package:yumdoor/data/repositories/tandoor_repositories.dart';
import 'package:yumdoor/domain/models/image_upload.dart';

import '../fixtures/images.dart';
import 'seeded_tandoor.dart';

// Profile pictures in the file area of the seeded Tandoor.
void main() {
  final tandoor = SeededTandoor.load();

  TandoorRepositories session(String user) {
    final repositories = TandoorRepositories(
      TandoorConnection(tandoor.baseUrl, tandoor.token(user)),
    );
    addTearDown(repositories.close);
    return repositories;
  }

  test('others see a picture, only its user changes it', () async {
    final anna = session('anna');
    final ben = session('ben');
    final annaId = await anna.users.currentUserId();
    final benId = await ben.users.currentUserId();
    addTearDown(session('anna').userPictures.removeOwn);
    addTearDown(session('ben').userPictures.removeOwn);
    final image = ImageUpload(
      bytes: testPng(),
      fileName: 'avatar.png',
      mimeType: 'image/png',
    );

    final progress = <double>[];
    await anna.userPictures.setOwn(image, onProgress: progress.add);
    expect(progress.last, 1);
    await ben.userPictures.setOwn(image);
    final first = (await ben.userPictures.pictures())!;
    expect(first.keys, containsAll([annaId, benId]));

    await anna.userPictures.setOwn(image);
    final second = (await ben.userPictures.pictures())!;
    expect(second[annaId], isNot(first[annaId]));
    expect(second[benId], first[benId]);

    await anna.userPictures.removeOwn();
    final third = (await ben.userPictures.pictures())!;
    expect(third.keys, isNot(contains(annaId)));
    expect(third.keys, contains(benId));
  });
}
