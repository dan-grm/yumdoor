import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/domain/models/image_upload.dart';
import 'package:yumdoor/domain/models/recipe_picture.dart';
import 'package:yumdoor/domain/services/recipe_picture_saver.dart';

import '../../fakes/fake_recipe_picture_repository.dart';
import '../../fakes/fake_recipe_repository.dart';
import '../../fixtures/recipes.dart';

final _title = Uri.parse('https://example.com/media/recipes/old_7.jpg');

ImageUpload _photo(String name, {int size = 10}) =>
    ImageUpload(bytes: Uint8List(size), fileName: name, mimeType: 'image/png');

DraftPicture _new(String name, {int size = 10}) => DraftPicture(
  id: name,
  upload: _photo(name, size: size),
);

void main() {
  late FakeRecipeRepository recipes;
  late FakeRecipePictureRepository server;
  late RecipePictureSaver saver;

  setUp(() {
    recipes = FakeRecipeRepository([ofenkarotten.copyWith(image: _title)]);
    server = FakeRecipePictureRepository();
    saver = RecipePictureSaver(recipes, server);
  });

  Future<RecipePictures> load() =>
      server.pictures(7, title: recipes.recipes[7]!.image);

  Future<(RecipePictures, List<DraftPicture>)> open() async {
    final stored = await load();
    server.calls.clear();
    return (stored, [for (final p in stored.all) DraftPicture.stored(p)]);
  }

  /// What the saver says is stored must be what is.
  Future<void> expectConsistent(SavedPictures result) async {
    final now = await load();
    expect(result.stored.all.map((p) => p.url), now.all.map((p) => p.url));
    expect(
      result.stored.all.map((p) => p.original?.fileId),
      now.all.map((p) => p.original?.fileId),
    );
  }

  test('nothing changed: nothing is sent', () async {
    server.put(7);
    final (stored, pictures) = await open();
    expect(samePictures(stored, pictures), isTrue);
    final result = await saver.save(7, stored: stored, wanted: pictures);
    expect(server.calls, isEmpty);
    expect(recipes.imageChanges, isEmpty);
    expect(samePictures(result.stored, result.pictures), isTrue);
  });

  test('new pictures go behind the title picture, with progress', () async {
    final (stored, pictures) = await open();
    final progress = <double?>[];
    final result = await saver.save(
      7,
      stored: stored,
      wanted: [...pictures, _new('a.png'), _new('b.png')],
      onChange: (now) => progress.add(now[1].progress),
    );
    expect(server.calls, ['add a.png 1', 'add b.png 2']);
    expect(progress, contains(0.5));
    expect(result.pictures.every((p) => !p.isChanged), isTrue);
    expect(result.failure, isNull);
    await expectConsistent(result);
  });

  test('another title picture: the old one stays as a further one', () async {
    final further = server.put(7);
    final (stored, pictures) = await open();
    final result = await saver.save(
      7,
      stored: stored,
      wanted: [pictures[1], pictures[0]],
    );
    expect(server.calls, [
      'download $_title',
      'add old_7.jpg 1',
      'download ${further.url}',
      'delete ${further.fileId}',
    ]);
    expect(recipes.imageChanges, hasLength(1));
    expect(result.stored.all, hasLength(2));
    await expectConsistent(result);
  });

  test('the old title picture is not replaced if it cannot be kept', () async {
    server.put(7);
    final (stored, pictures) = await open();
    final wanted = [pictures[1], pictures[0]];
    server.failures['add'] = const ServerFailure(statusCode: 400);
    var result = await saver.save(7, stored: stored, wanted: wanted);
    expect(recipes.imageChanges, isEmpty);
    expect(recipes.recipes[7]!.image, _title);
    expect(server.deleted, isEmpty);
    expect(result.pictures.map((p) => p.failure), everyElement(isNotNull));

    // The same again, twice: it still isn't lost.
    result = await saver.save(
      7,
      stored: result.stored,
      wanted: result.pictures,
    );
    expect(recipes.recipes[7]!.image, _title);
    server.failures.clear();
    result = await saver.save(
      7,
      stored: result.stored,
      wanted: result.pictures,
    );
    expect(samePictures(result.stored, result.pictures), isTrue);
    expect(result.stored.all, hasLength(2));
    await expectConsistent(result);
  });

  test('cropping keeps the whole photo, and cropping again too', () async {
    server.put(7);
    final (stored, pictures) = await open();
    var result = await saver.save(
      7,
      stored: stored,
      wanted: [
        for (final p in pictures)
          p.cut(_photo('part.png'), from: _photo('whole.png')),
      ],
    );
    expect(result.stored.all.map((p) => p.original), everyElement(isNotNull));
    await expectConsistent(result);
    final originals = [for (final p in result.stored.all) p.original!.fileId];

    server.calls.clear();
    result = await saver.save(
      7,
      stored: result.stored,
      wanted: [for (final p in result.pictures) p.cut(_photo('other.png'))],
    );
    expect(server.calls.where((c) => c.startsWith('addOriginal')), isEmpty);
    expect(result.stored.all.map((p) => p.original!.fileId), originals);
    expect(server.deleted, isNot(contains(isIn(originals))));
    await expectConsistent(result);
  });

  test('originals follow when title and further picture swap', () async {
    final further = server.put(7, withOriginal: true);
    server.titleOriginals[_title] = (
      fileId: 5,
      url: FakeRecipePictureRepository.fileUrl(5),
    );
    final (stored, pictures) = await open();
    final result = await saver.save(
      7,
      stored: stored,
      wanted: [pictures[1], pictures[0]],
    );
    expect(result.stored.title!.original, further.original);
    expect(result.stored.further.single.original!.fileId, 5);
    expect(server.deleted, [further.fileId]);
    await expectConsistent(result);
  });

  test('a photo Tandoor would shrink is kept as well', () async {
    final (stored, _) = await open();
    final result = await saver.save(
      7,
      stored: stored,
      wanted: [_new('large.png', size: 600 * 1000)],
    );
    expect(server.calls, ['addOriginal large.png']);
    expect(result.stored.title!.original, isNotNull);
  });

  test('no file area: the title picture is saved without its photo', () async {
    final (stored, _) = await open();
    server.failures['addOriginal'] = const ServerFailure(statusCode: 400);
    final result = await saver.save(
      7,
      stored: stored,
      wanted: [_new('a.png').cut(_photo('part.png'), from: _photo('a.png'))],
    );
    expect(result.pictures.single.failure, isNull);
    expect(result.stored.title!.original, isNull);
    await expectConsistent(result);
  });

  test('removing deletes the picture with its photo', () async {
    final further = server.put(7, withOriginal: true);
    final (stored, pictures) = await open();
    final result = await saver.save(
      7,
      stored: stored,
      wanted: [pictures.first],
    );
    expect(server.deleted, [further.fileId, further.original!.fileId]);
    await expectConsistent(result);
  });

  test('removing the title picture: the next takes its place', () async {
    server.put(7);
    final (stored, pictures) = await open();
    final result = await saver.save(7, stored: stored, wanted: [pictures[1]]);
    expect(recipes.imageChanges.single.image, isNotNull);
    expect(result.stored.further, isEmpty);
    await expectConsistent(result);
  });

  test('removing all', () async {
    server.put(7);
    final (stored, _) = await open();
    final result = await saver.save(7, stored: stored, wanted: const []);
    expect(recipes.imageChanges.single.image, isNull);
    expect(result.stored.all, isEmpty);
    await expectConsistent(result);
  });

  test('reordering only renames', () async {
    final a = server.put(7);
    final b = server.put(7);
    final (stored, pictures) = await open();
    final result = await saver.save(
      7,
      stored: stored,
      wanted: [pictures[0], pictures[2], pictures[1]],
    );
    expect(server.calls, ['move ${b.fileId} 1', 'move ${a.fileId} 2']);
    expect(samePictures(result.stored, result.pictures), isTrue);
    await expectConsistent(result);
  });

  test('one that fails does not stop the others', () async {
    final (stored, pictures) = await open();
    recipes.imageFailure = const ServerFailure(statusCode: 413);
    final result = await saver.save(
      7,
      stored: stored,
      wanted: [_new('title.png'), _new('a.png')],
    );
    expect(result.pictures[0].failure, isNotNull);
    expect(result.pictures[1].failure, isNull);
    // Nothing of the old title picture was asked for, but it is still there.
    expect(result.stored.title!.url, _title);
    expect(pictures, hasLength(1));

    recipes.imageFailure = null;
    final again = await saver.save(
      7,
      stored: result.stored,
      wanted: result.pictures,
    );
    expect(samePictures(again.stored, again.pictures), isTrue);
    expect(server.calls.where((c) => c.startsWith('add ')), hasLength(1));
    await expectConsistent(again);
  });

  test('a failed deletion is reported and done the next time', () async {
    server.put(7);
    final (stored, pictures) = await open();
    server.failures['delete'] = const OfflineFailure();
    final result = await saver.save(
      7,
      stored: stored,
      wanted: [pictures.first],
    );
    expect(result.failure, const TypeMatcher<OfflineFailure>());
    expect(samePictures(result.stored, result.pictures), isFalse);
    server.failures.clear();
    final again = await saver.save(
      7,
      stored: result.stored,
      wanted: result.pictures,
    );
    expect(again.failure, isNull);
    await expectConsistent(again);
  });

  group('from another site', () {
    DraftPicture import(String name) => DraftPicture(
      id: name,
      importUrl: Uri.parse('https://example.org/$name'),
    );

    test('the server loads them through the title picture', () async {
      recipes.recipes[7] = ofenkarotten;
      final (stored, _) = await open();
      final result = await saver.save(
        7,
        stored: stored,
        wanted: [import('a.jpg'), import('b.jpg'), import('c.jpg')],
      );
      expect(result.stored.all, hasLength(3));
      expect(recipes.importedImages[7], Uri.parse('https://example.org/a.jpg'));
      expect(result.failure, isNull);
      await expectConsistent(result);
    });

    test('a chosen title picture is put back afterwards', () async {
      final (stored, pictures) = await open();
      var rescued = false;
      final result = await saver.save(
        7,
        stored: stored,
        wanted: [pictures.first, import('a.jpg')],
        onRescued: (now) async {
          // Before the server replaces it.
          expect(recipes.importedImages, isEmpty);
          expect(now.first.upload, isNotNull);
          rescued = true;
        },
      );
      expect(rescued, isTrue);
      expect(server.calls.first, 'download $_title');
      expect(recipes.imageChanges.single.image!.fileName, 'old_7.jpg');
      expect(result.stored.all, hasLength(2));
      await expectConsistent(result);
    });

    test('one that cannot be loaded does not stop the others', () async {
      final (stored, pictures) = await open();
      recipes.importFailure = const ServerFailure();
      final result = await saver.save(
        7,
        stored: stored,
        wanted: [pictures.first, import('a.jpg'), _new('b.png')],
      );
      expect(result.pictures[1].failure, isNotNull);
      expect(result.pictures[1].importUrl, isNotNull);
      expect(result.stored.all, hasLength(2));
      expect(recipes.recipes[7]!.image, isNotNull);
      await expectConsistent(result);
    });
  });

  test('files that belong to nothing are cleared up', () async {
    server.leftOver[7] = [5];
    final (stored, pictures) = await open();
    await saver.save(7, stored: stored, wanted: [...pictures, _new('a.png')]);
    expect(server.deleted, [5]);
  });
}
