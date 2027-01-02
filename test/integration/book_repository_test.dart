@Tags(['integration'])
library;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/data/api/tandoor_dio.dart';
import 'package:yumdoor/data/repositories/tandoor_repositories.dart';
import 'package:yumdoor/domain/models/recipe_book.dart';
import 'package:yumdoor/domain/models/recipe_query.dart';
import 'package:yumdoor/domain/models/user_ref.dart';

import '../../tool/seed/data.dart';
import 'seeded_tandoor.dart';

// Recipe books against the seeded Tandoor: Anna's own book shared with Ben,
// Ben's shared with Anna, and Anna's dynamic book.
void main() {
  final tandoor = SeededTandoor.load();
  late TandoorRepositories anna;
  late TandoorRepositories ben;

  setUp(() {
    anna = TandoorRepositories(
      TandoorConnection(tandoor.baseUrl, tandoor.token('anna')),
    );
    ben = TandoorRepositories(
      TandoorConnection(tandoor.baseUrl, tandoor.token('ben')),
    );
  });
  tearDown(() {
    anna.close();
    ben.close();
  });

  final ownSeed = seedBooks.firstWhere(
    (b) => b.owner == 'anna' && b.sharedWith.contains('ben'),
  );
  final sharedSeed = seedBooks.firstWhere(
    (b) => b.owner == 'ben' && b.sharedWith.contains('anna'),
  );
  final dynamicSeed = seedBooks.firstWhere((b) => b.savedSearch != null);

  Future<RecipeBook> book(TandoorRepositories as, String name) async =>
      (await as.books.books()).books.singleWhere((b) => b.name == name);

  Future<int> recipeId(String name) async {
    final page = await anna.recipes.search(
      RecipeQuery(text: name),
      pageSize: 100,
    );
    return page.items.singleWhere((r) => r.name == name).id;
  }

  Future<UserRef> user(String username) async =>
      (await anna.users.users()).singleWhere((u) => u.username == username);

  /// Names of the recipes the search for [query] finds, as Anna.
  Future<Set<String>> names(RecipeQuery query) async {
    final page = await anna.recipes.search(query, pageSize: 100);
    expect(page.hasMore, isFalse);
    return {for (final recipe in page.items) recipe.name};
  }

  /// A book of Anna's, deleted again after the test.
  Future<RecipeBook> createBook(
    String name, {
    List<UserRef>? sharedWith,
  }) async {
    final created = await anna.books.create(
      name: name,
      sharedWith: sharedWith ?? const [],
    );
    addTearDown(() async {
      try {
        await anna.books.delete(created);
      } on NotFoundFailure {
        // Deleted by the test.
      }
    });
    return created;
  }

  test("lists Anna's books with owners and sharing", () async {
    final books = (await anna.books.books()).books;
    final annaUser = await user('anna');
    final benUser = await user('ben');

    final own = books.singleWhere((b) => b.name == ownSeed.name);
    expect(own.owner, annaUser);
    expect(own.own, isTrue);
    expect(own.sharedWith, [benUser]);
    expect(own.description, ownSeed.description);
    expect(own.isDynamic, isFalse);

    final shared = books.singleWhere((b) => b.name == sharedSeed.name);
    expect(shared.owner, benUser);
    expect(shared.own, isFalse);
    expect(shared.sharedWith, [annaUser]);

    final dynamicBook = books.singleWhere((b) => b.name == dynamicSeed.name);
    expect(dynamicBook.isDynamic, isTrue);
    expect(dynamicBook.savedSearch!.name, dynamicSeed.savedSearch);
    expect(dynamicBook.savedSearch!.own, isTrue);

    // In the owners' order.
    expect([
      for (final b in books) b.order,
    ], [for (final b in books) b.order]..sort());
  });

  test(
    'lists the recipes added to a book in the order they were added',
    () async {
      final created = await createBook('Reihenfolge');
      final names = ['Rindergulasch', 'Pfannkuchen'];
      final ids = [for (final name in names) await recipeId(name)];
      for (final id in ids) {
        await anna.books.add(created, id);
      }

      final page = await anna.books.addedRecipes(created.id, pageSize: 1);
      expect([for (final r in page.items) r.name], [names.first]);
      expect(page.totalCount, 2);
      expect(page.hasMore, isTrue);

      final next = await anna.books.addedRecipes(
        created.id,
        page: 2,
        pageSize: 1,
      );
      expect([for (final r in next.items) r.name], [names.last]);
      expect(next.hasMore, isFalse);
    },
  );

  test('creates, updates and deletes a book', () async {
    final benUser = await user('ben');
    final savedSearch = (await anna.savedFilters.savedFilters()).singleWhere(
      // Seeded, so other tests running meanwhile don't change it.
      (f) => f.name == 'Selten gekocht',
    );

    final created = await createBook(' Zum Testen ');
    expect(created.name, 'Zum Testen');
    expect(created.own, isTrue);
    expect(created.isDynamic, isFalse);

    final updated = await anna.books.update(
      created.copyWith(
        name: 'Zum Testen (geändert)',
        description: 'Beschreibung',
        sharedWith: [benUser],
        savedSearch: savedSearch,
      ),
    );
    expect(updated.name, 'Zum Testen (geändert)');
    expect(updated.description, 'Beschreibung');
    expect(updated.sharedWith, [benUser]);
    expect(updated.savedSearch?.id, savedSearch.id);
    // Attaching it left the saved search as it was.
    final after = (await anna.savedFilters.savedFilters()).singleWhere(
      (f) => f.id == savedSearch.id,
    );
    expect(after, savedSearch);
    expect(
      (await book(ben, 'Zum Testen (geändert)')).own,
      isFalse,
      reason: 'shared with Ben',
    );

    final plain = await anna.books.update(
      updated.copyWith(savedSearch: null, sharedWith: const []),
    );
    expect(plain.isDynamic, isFalse);
    expect(plain.sharedWith, isEmpty);

    await anna.books.delete(created);
    expect(
      (await anna.books.books()).books.where((b) => b.id == created.id),
      isEmpty,
    );
    // Deleting a book keeps its saved search.
    expect(
      (await anna.savedFilters.savedFilters()).map((f) => f.id),
      contains(savedSearch.id),
    );
  });

  test('creates a dynamic book', () async {
    final savedSearch = (await anna.savedFilters.savedFilters()).singleWhere(
      // Seeded, so other tests running meanwhile don't change it.
      (f) => f.name == 'Selten gekocht',
    );
    final created = await anna.books.create(
      name: 'Dynamisch (Test)',
      savedSearch: savedSearch,
    );
    addTearDown(() => anna.books.delete(created));

    expect(created.savedSearch?.id, savedSearch.id);
    expect(
      (await anna.savedFilters.savedFilters()).singleWhere(
        (f) => f.id == savedSearch.id,
      ),
      savedSearch,
    );
  });

  test('adds and removes entries', () async {
    final created = await createBook(
      'Einträge (Test)',
      sharedWith: [await user('ben')],
    );
    final pfannkuchen = await recipeId('Pfannkuchen');
    final curry = await recipeId('Hähnchen-Curry');

    await anna.books.add(created, pfannkuchen);
    // Twice is once.
    await anna.books.add(created, pfannkuchen);
    await anna.books.add(created, curry);
    expect(await names(RecipeQuery(bookIds: {created.id})), {
      'Pfannkuchen',
      'Hähnchen-Curry',
    });
    expect((await anna.books.recipeCount(created)).count, 2);

    // Ben, whom it is shared with, can neither add nor remove.
    await expectLater(
      ben.books.add(created, await recipeId('Rindergulasch')),
      throwsA(isA<NotFoundFailure>()),
    );
    await expectLater(
      ben.books.remove(created, curry),
      throwsA(isA<UnauthorizedFailure>()),
    );

    await anna.books.remove(created, curry);
    await anna.books.remove(created, curry);
    expect(await names(RecipeQuery(bookIds: {created.id})), {'Pfannkuchen'});
  });

  test('an open book lets others add and remove recipes', () async {
    final pfannkuchen = await recipeId('Pfannkuchen');
    final curry = await recipeId('Hähnchen-Curry');
    final gulasch = await recipeId('Rindergulasch');
    final created = await createBook(
      'Offen (Test)',
      sharedWith: [await user('ben')],
    );
    await anna.books.add(created, pfannkuchen);
    final keywords = (await anna.recipes.fetchRecipe(curry)).keywords;

    final open = await anna.books.setOpen(created, true);
    expect(open.isOpen, isTrue);
    final bens = await book(ben, 'Offen (Test)');
    expect(bens.canAdd, isTrue);
    await ben.books.add(bens, curry);
    await ben.books.add(bens, curry);
    await anna.books.add(open, gulasch);

    Future<Set<String>> found(TandoorRepositories as) async => {
      for (final r in (await as.books.foundRecipes(open.id)).items) r.name,
    };
    expect(await found(anna), {'Hähnchen-Curry', 'Rindergulasch'});
    expect(await found(ben), {'Hähnchen-Curry', 'Rindergulasch'});
    expect((await ben.books.recipeCount(bens)).count, 3);
    expect([
      for (final b in (await ben.books.booksContaining(curry)).books) b.id,
    ], contains(open.id));

    // The recipe has the keyword; lists and suggestions don't show it.
    expect(
      (await ben.recipes.fetchRecipe(curry)).keywords,
      hasLength(keywords.length + 1),
    );
    expect(await ben.keywords.autocomplete('Offen (Test)'), isEmpty);
    expect([
      for (final f in await anna.savedFilters.savedFilters()) f.name,
    ], isNot(contains(startsWith('📖'))));

    // What Anna added before, only she removes.
    await expectLater(
      ben.books.remove(bens, pfannkuchen),
      throwsA(isA<UnauthorizedFailure>()),
    );
    await ben.books.remove(bens, gulasch);
    expect(await found(anna), {'Hähnchen-Curry'});

    // Closed, it keeps its recipes, and Ben can't add any more.
    final closed = await anna.books.setOpen(open, false);
    expect(closed.isDynamic, isFalse);
    expect(await names(RecipeQuery(bookIds: {open.id})), {
      'Pfannkuchen',
      'Hähnchen-Curry',
    });
    expect((await anna.recipes.fetchRecipe(curry)).keywords, keywords);
    await expectLater(
      ben.books.add(bens, gulasch),
      throwsA(isA<NotFoundFailure>()),
    );

    // Closing finishes what an earlier try began: the keyword is gone.
    final again = await anna.books.setOpen(closed, true);
    await ben.books.add(await book(ben, 'Offen (Test)'), gulasch);
    await Dio(
      BaseOptions(
        headers: {'Authorization': 'Bearer ${tandoor.token('anna')}'},
      ),
    ).deleteUri<Object?>(
      tandoor.baseUrl.resolve('/api/keyword/${again.openKeywordId}/'),
    );
    expect((await anna.books.setOpen(again, false)).isDynamic, isFalse);
  });

  test(
    'someone a book is shared with can neither edit nor delete it',
    () async {
      final own = await book(ben, ownSeed.name);

      await expectLater(
        ben.books.update(own.copyWith(name: 'Bens')),
        throwsA(isA<UnauthorizedFailure>()),
      );
      await expectLater(
        ben.books.delete(own),
        throwsA(isA<UnauthorizedFailure>()),
      );
    },
  );

  test('lists the books a recipe was added to', () async {
    final inBoth = ownSeed.recipes.where(sharedSeed.recipes.contains).first;

    final books = (await anna.books.booksContaining(await recipeId(inBoth)))
        .books;

    expect(
      {for (final b in books) b.name},
      {
        for (final seed in seedBooks)
          if (seed.recipes.contains(inBoth)) seed.name,
      },
    );
    // Only entries: the dynamic book's saved search doesn't make it one.
    final found = (await anna.books.booksContaining(
      await recipeId('Pfannkuchen'),
    )).books.map((b) => b.name);
    expect(found, isNot(contains(dynamicSeed.name)));
  });

  test('counts a plain and a dynamic book', () async {
    final plain = await book(anna, ownSeed.name);
    expect((await anna.books.recipeCount(plain)).count, ownSeed.recipes.length);

    final dynamicBook = await book(anna, dynamicSeed.name);
    final filter = seedSavedFilters.singleWhere(
      (f) => f.name == dynamicSeed.savedSearch,
    );
    final found = {
      for (final recipe in seedRecipes)
        if (filter.keywords.every(recipe.keywords.contains)) recipe.name,
    };
    final expected = {...found, ...dynamicSeed.recipes};
    // The seed adds one recipe the saved search finds and one it doesn't.
    expect(found.intersection(dynamicSeed.recipes.toSet()), isNotEmpty);
    expect(dynamicSeed.recipes.toSet().difference(found), isNotEmpty);

    expect((await anna.books.recipeCount(dynamicBook)).count, expected.length);
  });

  test("lists what a dynamic book's saved search finds, by name", () async {
    final dynamicBook = await book(anna, dynamicSeed.name);
    final filter = seedSavedFilters.singleWhere(
      (f) => f.name == dynamicSeed.savedSearch,
    );
    final found = [
      for (final recipe in seedRecipes)
        if (filter.keywords.every(recipe.keywords.contains)) recipe.name,
    ];

    final page = await anna.books.foundRecipes(dynamicBook.id, pageSize: 100);

    expect(page.hasMore, isFalse);
    expect({for (final recipe in page.items) recipe.name}, found.toSet());
    final names = [for (final recipe in page.items) recipe.name.toLowerCase()];
    expect(names, [...names]..sort());
    // A plain book finds nothing.
    final plain = await book(anna, ownSeed.name);
    expect((await anna.books.foundRecipes(plain.id)).items, isEmpty);
  });
}
