import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/data/cache/cache_database.dart';
import 'package:yumdoor/data/cache/draft_cache.dart';
import 'package:yumdoor/data/cache/recipe_cache.dart';
import 'package:yumdoor/domain/models/image_upload.dart';
import 'package:yumdoor/domain/models/recipe_draft.dart';
import 'package:yumdoor/domain/models/recipe_picture.dart';
import 'package:yumdoor/domain/models/stored_draft.dart';

import '../../../fixtures/recipes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late CacheDatabase db;
  late DraftCache drafts;
  final savedAt = DateTime(2026, 11, 16, 18, 30);

  final image = ImageUpload(
    bytes: Uint8List.fromList([1, 2, 3]),
    fileName: 'a.png',
    mimeType: 'image/png',
  );
  final whole = ImageUpload(
    bytes: Uint8List.fromList([4, 5]),
    fileName: 'b.jpg',
    mimeType: 'image/jpeg',
  );

  setUp(() {
    db = CacheDatabase(NativeDatabase.memory());
    drafts = DraftCache(db);
  });

  tearDown(() => db.close());

  StoredDraft draftNamed(String name) => StoredDraft(
    draft: RecipeDraft.fromRecipe(ofenkarotten).copyWith(name: name),
    savedAt: savedAt,
  );

  test('stores a draft with every tab and reads it back', () async {
    final draft = RecipeDraft.fromRecipe(ofenkarotten)
        .copyWith(name: 'Ofengemüse', workingTime: const Duration(minutes: 20))
        .addStep()
        .addIngredient(
          const IngredientDraft(
            food: NamedRef(name: 'Feta'),
            unit: NamedRef(id: 9, name: 'g'),
            amount: 150,
          ),
        );

    await drafts.save(7, StoredDraft(draft: draft, savedAt: savedAt));
    final loaded = await drafts.load(7);

    expect(loaded!.draft, draft);
    expect(loaded.savedAt, savedAt);
    expect(loaded.pictures, isNull);
  });

  test('keeps the pictures with their photos', () async {
    final title = RecipePicture.title(
      Uri.parse('https://example.com/a.jpg'),
      original: (fileId: 4, url: Uri.parse('https://example.com/4.jpg')),
    );
    final further = RecipePicture.further(
      key: '0a1b2c3d',
      fileId: 5,
      position: 1,
      url: Uri.parse('https://example.com/5.jpg'),
    );
    await drafts.save(
      7,
      StoredDraft(
        draft: const RecipeDraft(name: 'A'),
        pictures: [
          DraftPicture.stored(further).cut(image, from: whole),
          DraftPicture.stored(title),
          DraftPicture(
            id: 'x',
            importUrl: Uri.parse('https://example.org/b.jpg'),
          ),
        ],
        savedAt: savedAt,
      ),
    );
    await drafts.save(
      8,
      StoredDraft(
        draft: const RecipeDraft(name: 'B'),
        pictures: const [],
        savedAt: savedAt,
      ),
    );

    final [a, b, c] = (await drafts.load(7))!.pictures!;
    expect(a.stored!.isSame(further), isTrue);
    expect(a.stored!.key, further.key);
    expect(a.stored!.position, 1);
    expect(a.upload!.bytes, image.bytes);
    expect(a.upload!.fileName, 'a.png');
    expect(a.upload!.mimeType, 'image/png');
    expect(a.original!.bytes, whole.bytes);
    expect(b.stored!.isSame(title), isTrue);
    expect(b.keptOriginal, title.original);
    expect(b.stored!.original, title.original);
    expect(b.upload, isNull);
    expect(c.importUrl, Uri.parse('https://example.org/b.jpg'));
    expect((await drafts.load(8))!.pictures, isEmpty);

    await drafts.delete(7);
    expect(await db.select(db.editorDraftPictures).get(), isEmpty);
  });

  test('one draft per recipe, and one for a new recipe', () async {
    await drafts.save(7, draftNamed('Sieben'));
    await drafts.save(null, draftNamed('Neu'));
    await drafts.save(7, draftNamed('Sieben, später'));

    expect((await drafts.load(7))!.draft.name, 'Sieben, später');
    expect((await drafts.load(null))!.draft.name, 'Neu');
    expect(await drafts.load(8), isNull);
  });

  test('deletes one draft', () async {
    await drafts.save(7, draftNamed('Sieben'));
    await drafts.save(null, draftNamed('Neu'));

    await drafts.delete(7);

    expect(await drafts.load(7), isNull);
    expect(await drafts.load(null), isNotNull);
  });

  test('clear deletes every draft', () async {
    await drafts.save(7, draftNamed('Sieben'));
    await drafts.save(null, draftNamed('Neu'));

    await drafts.clear();

    expect(await drafts.load(7), isNull);
    expect(await drafts.load(null), isNull);
  });

  test('clearing the offline cache leaves them to their own clear', () async {
    await drafts.save(7, draftNamed('Sieben'));

    await RecipeCache(db).clear();

    expect(await drafts.load(7), isNotNull);
  });

  test('keeps the stored pictures unless they changed', () async {
    final withPicture = StoredDraft(
      draft: const RecipeDraft(name: 'A'),
      pictures: [DraftPicture(id: 'a', upload: image)],
      savedAt: savedAt,
    );
    // Also if there is no draft yet.
    await drafts.save(7, withPicture, picturesChanged: false);

    await drafts.save(7, draftNamed('B'), picturesChanged: false);
    final kept = (await drafts.load(7))!;
    expect(kept.draft.name, 'B');
    expect(kept.pictures!.single.upload!.bytes, image.bytes);

    await drafts.save(7, draftNamed('C'));
    expect((await drafts.load(7))!.pictures, isNull);
    expect(await db.select(db.editorDraftPictures).get(), isEmpty);
  });

  test('keeps the base time exactly', () async {
    final base = DateTime.utc(2026, 11, 16, 9, 15, 30, 123, 456);
    await drafts.save(
      7,
      StoredDraft(
        draft: const RecipeDraft(name: 'A'),
        savedAt: savedAt,
        baseUpdatedAt: base,
      ),
    );

    expect((await drafts.load(7))!.baseUpdatedAt, base);
  });

  test('drops a draft that no longer decodes', () async {
    await drafts.save(7, draftNamed('Sieben'));
    await db.customStatement(
      "UPDATE editor_draft SET json = '{\"name\": 7}' WHERE recipe_id = 7",
    );

    expect(await drafts.load(7), isNull);
    final rows = await db.select(db.editorDrafts).get();
    expect(rows, isEmpty);
  });

  group('a new schema version', () {
    late File file;

    setUp(() async {
      final dir = Directory.systemTemp.createTempSync('yumdoor_draft_test');
      addTearDown(() => dir.deleteSync(recursive: true));
      file = File('${dir.path}/cache.sqlite');
      final current = CacheDatabase(NativeDatabase(file));
      await DraftCache(current).save(7, draftNamed('Sieben'));
      await RecipeCache(current).put(ofenkarotten);
      await current.close();
    });

    test('keeps the drafts, but not the cached recipes', () async {
      final next = _VersionedCacheDatabase(
        NativeDatabase(file),
        db.schemaVersion + 1,
      );
      addTearDown(next.close);

      expect((await DraftCache(next).load(7))!.draft.name, 'Sieben');
      expect(await RecipeCache(next).all(), isEmpty);
    });

    test('keeps the drafts through a rollback and back', () async {
      final old = _VersionedCacheDatabase(NativeDatabase(file), 2);
      await old.customSelect('SELECT 1').get();
      await old.close();
      final current = CacheDatabase(NativeDatabase(file));
      addTearDown(current.close);

      expect((await DraftCache(current).load(7))!.draft.name, 'Sieben');
    });

    test('keeps the single photo of a draft from version 8', () async {
      final old = _VersionedCacheDatabase(NativeDatabase(file), 8);
      // As that version left it.
      await old.customStatement(
        'ALTER TABLE editor_draft DROP COLUMN has_pictures',
      );
      await old.customStatement('DROP TABLE editor_draft_picture');
      await old.customStatement(
        "UPDATE editor_draft SET image_bytes = x'010203', "
        "image_file_name = 'a.png', image_mime_type = 'image/png'",
      );
      for (final (id, json, remove) in [
        (8, '{"name": "Weg"}', 1),
        (9, '{"name": "Import", "imageUrl": "https://e.org/a.jpg"}', 0),
      ]) {
        await old.customStatement(
          'INSERT INTO editor_draft (recipe_id, json, saved_at, remove_image) '
          'VALUES (?, ?, 0, ?)',
          [id, json, remove],
        );
      }
      await old.close();
      final current = CacheDatabase(NativeDatabase(file));
      addTearDown(current.close);
      final drafts = DraftCache(current);

      final draft = (await drafts.load(7))!;
      expect(draft.draft.name, 'Sieben');
      expect(draft.pictures!.single.upload!.bytes, [1, 2, 3]);
      expect((await drafts.load(8))!.pictures, isEmpty);
      expect(
        (await drafts.load(9))!.pictures!.single.importUrl,
        Uri.parse('https://e.org/a.jpg'),
      );
      await drafts.save(8, draftNamed('Acht'));
      expect((await drafts.load(8))!.pictures, isNull);
    });

    test('the first version with drafts creates their table', () async {
      // As the app before drafts left it.
      final old = _VersionedCacheDatabase(NativeDatabase(file), 2);
      await old.customStatement('DROP TABLE editor_draft');
      await old.close();
      final current = CacheDatabase(NativeDatabase(file));
      addTearDown(current.close);

      expect(await DraftCache(current).load(7), isNull);
      await DraftCache(current).save(7, draftNamed('Sieben'));
      expect(await DraftCache(current).load(7), isNotNull);
    });
  });
}

/// The cache database as another app version would open it.
class _VersionedCacheDatabase extends CacheDatabase {
  _VersionedCacheDatabase(super.executor, this.version);

  final int version;

  @override
  int get schemaVersion => version;
}
