@Tags(['integration'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/data/api/tandoor_dio.dart';
import 'package:yumdoor/data/repositories/tandoor_repositories.dart';
import 'package:yumdoor/domain/models/image_upload.dart';
import 'package:yumdoor/domain/models/recipe_draft.dart';
import 'package:yumdoor/domain/models/recipe_picture.dart';
import 'package:yumdoor/domain/services/recipe_picture_saver.dart';

import '../fixtures/images.dart';
import 'seeded_tandoor.dart';

// Several pictures per recipe, in the file area of the seeded Tandoor.
void main() {
  final tandoor = SeededTandoor.load();
  late TandoorRepositories anna;
  late RecipePictureSaver saver;
  late int recipe;

  setUp(() async {
    anna = TandoorRepositories(
      TandoorConnection(tandoor.baseUrl, tandoor.token('anna')),
    );
    saver = RecipePictureSaver(anna.recipes, anna.recipePictures);
    final tag = DateTime.now().microsecondsSinceEpoch;
    recipe = (await anna.recipes.createRecipe(RecipeDraft(name: '$tag Bild')))
        .id;
  });

  tearDown(() async {
    await anna.recipePictures.deleteAll(recipe);
    await anna.recipes.deleteRecipe(recipe);
    anna.close();
  });

  ImageUpload photo(int width) => ImageUpload(
    bytes: testPng(width: width, height: 10),
    fileName: 'foto.png',
    mimeType: 'image/png',
  );

  Future<RecipePictures> load() async => anna.recipePictures.pictures(
    recipe,
    title: (await anna.recipes.fetchRecipe(recipe)).image,
  );

  Future<SavedPictures> save(
    RecipePictures stored,
    List<DraftPicture> wanted,
  ) => saver.save(recipe, stored: stored, wanted: wanted);

  /// The width of the picture at [url], which tells the photos apart.
  Future<int> width(Uri url) async {
    final bytes = (await anna.recipePictures.download(url)).bytes;
    return bytes.buffer.asByteData(bytes.offsetInBytes).getUint32(16);
  }

  test('adds, crops, reorders and removes pictures', () async {
    var result = await save(await load(), [
      DraftPicture(id: 'a', upload: photo(11)),
      DraftPicture(id: 'b', upload: photo(12)),
      DraftPicture(id: 'c', upload: photo(13)).cut(photo(3), from: photo(13)),
    ]);
    expect(result.failure, isNull);
    expect(samePictures(result.stored, result.pictures), isTrue);

    // Read back as another device would.
    var stored = await load();
    expect(stored.leftOver, isEmpty);
    expect(await Future.wait(stored.all.map((p) => width(p.url))), [11, 12, 3]);
    expect(await width(stored.all[2].original!.url), 13);

    // The last one becomes the title picture, the title picture the last.
    final [a, b, c] = [for (final p in stored.all) DraftPicture.stored(p)];
    result = await save(stored, [c, b, a]);
    expect(result.failure, isNull);
    stored = await load();
    expect(await Future.wait(stored.all.map((p) => width(p.url))), [3, 12, 11]);
    expect(await width(stored.title!.original!.url), 13);
    expect(stored.leftOver, isEmpty);

    // Without the title picture the next one moves up.
    result = await save(stored, [
      for (final p in stored.all.skip(1)) DraftPicture.stored(p),
    ]);
    expect(result.failure, isNull);
    stored = await load();
    expect(await Future.wait(stored.all.map((p) => width(p.url))), [12, 11]);
    expect(stored.leftOver, isEmpty);

    result = await save(stored, const []);
    expect(result.failure, isNull);
    stored = await load();
    expect(stored.all, isEmpty);
    expect(stored.leftOver, isEmpty);
  });

  test('a photo no server can load keeps the title picture', () async {
    await save(await load(), [DraftPicture(id: 'a', upload: photo(11))]);
    final stored = await load();
    final result = await save(stored, [
      DraftPicture.stored(stored.title!),
      DraftPicture(
        id: 'b',
        importUrl: Uri.parse('https://yumdoor.invalid/foto.jpg'),
      ),
    ]);
    expect(result.pictures[1].failure, isNotNull);
    final now = await load();
    expect(await width(now.title!.url), 11);
    expect(now.further, isEmpty);
  });

  test("another recipe's pictures are not mixed up", () async {
    // 12 and 123: the search on the server is by "contains".
    await save(await load(), [
      DraftPicture(id: 'a', upload: photo(11)),
      DraftPicture(id: 'b', upload: photo(12)),
    ]);
    final other = await anna.recipePictures.pictures(recipe ~/ 10, title: null);
    expect(other.all, isEmpty);
    expect(other.leftOver, isEmpty);
  });
}
