@Tags(['integration'])
library;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/data/api/tandoor_dio.dart';
import 'package:yumdoor/data/repositories/tandoor_repositories.dart';
import 'package:yumdoor/domain/models/diet.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/models/keyword.dart';
import 'package:yumdoor/domain/models/recipe.dart';
import 'package:yumdoor/domain/models/recipe_draft.dart';
import 'package:yumdoor/domain/models/recipe_query.dart';
import 'package:yumdoor/domain/models/result_page.dart';
import 'package:yumdoor/domain/models/unit.dart';

import '../../tool/seed.dart' show TandoorClient;
import 'seeded_tandoor.dart';

void main() {
  final tandoor = SeededTandoor.load();
  late TandoorRepositories repositories;

  setUp(() {
    repositories = TandoorRepositories(
      TandoorConnection(tandoor.baseUrl, tandoor.token('anna')),
    );
  });
  tearDown(() => repositories.close());

  group('FoodRepository', () {
    test('completes a food name', () async {
      final foods = await repositories.foods.autocomplete('karot');

      final karotte = foods.singleWhere((f) => f.name == 'Karotte');
      expect(karotte.pluralName, 'Karotten');
      expect(karotte.parentId, isNotNull);
    });

    test('maps the household on-hand flag', () async {
      final foods = await repositories.foods.autocomplete('Zwiebel');

      expect(foods.singleWhere((f) => f.name == 'Zwiebel').onHand, isTrue);
    });

    test('returns at most limit foods', () async {
      expect(await repositories.foods.autocomplete('', limit: 3), hasLength(3));
    });

    test('lists all foods and keywords by name, page by page', () async {
      Future<List<String>> all(
        Future<ResultPage<String>> Function(int page) list,
      ) async {
        final names = <String>[];
        for (var page = 1; ; page++) {
          final found = await list(page);
          names.addAll(found.items);
          if (!found.hasMore) {
            // The count includes the keywords of open books, which aren't
            // listed; another test may have one right now.
            expect(names.length, lessThanOrEqualTo(found.totalCount));
            return names;
          }
        }
      }

      final foods = await all((page) async {
        final found = await repositories.foods.list(
          '',
          page: page,
          pageSize: 7,
        );
        return ResultPage(
          items: [for (final f in found.items) f.name],
          totalCount: found.totalCount,
          hasMore: found.hasMore,
        );
      });
      expect(foods.toSet(), hasLength(foods.length));
      expect(foods.length, greaterThan(7));

      final keywords = await all((page) async {
        final found = await repositories.keywords.list(
          '',
          page: page,
          pageSize: 7,
        );
        return ResultPage(
          items: [for (final k in found.items) k.name],
          totalCount: found.totalCount,
          hasMore: found.hasMore,
        );
      });
      expect(keywords.toSet(), hasLength(keywords.length));
    });

    test('fetches a food by id', () async {
      final karotte = (await repositories.foods.autocomplete('Karotte'))
          .singleWhere((f) => f.name == 'Karotte');

      expect(await repositories.foods.fetchFood(karotte.id), karotte);
    });
  });

  group('KeywordRepository', () {
    test('completes a keyword name', () async {
      final keywords = await repositories.keywords.autocomplete('supp');

      expect(keywords.map((k) => k.name), contains('Suppe'));
    });

    test('fetches a keyword by id', () async {
      final suppe = (await repositories.keywords.autocomplete('Suppe'))
          .singleWhere((k) => k.name == 'Suppe');

      expect(await repositories.keywords.fetchKeyword(suppe.id), suppe);
    });

    test('returns at most limit keywords', () async {
      expect(
        await repositories.keywords.autocomplete('', limit: 2),
        hasLength(2),
      );
    });
  });

  group('UnitRepository', () {
    test('completes a unit name', () async {
      final units = await repositories.units.autocomplete('E');

      expect(units.map((u) => u.name), contains('EL'));
      expect(units.map((u) => u.name), isNot(contains('g')));
    });

    test('returns at most limit units', () async {
      expect(await repositories.units.autocomplete('', limit: 3), hasLength(3));
    });
  });

  group('create', () {
    // Unique per run, so a run that was cut short doesn't get in the way.
    final tag = 'Yumdoor-Test ${DateTime.now().microsecondsSinceEpoch}';

    /// What a test created, as API paths to delete afterwards.
    final created = <String>{};
    late Dio dio;

    setUp(() {
      dio = createTandoorDio(tandoor.baseUrl, token: tandoor.token('anna'));
    });
    tearDown(() async {
      try {
        for (final path in created) {
          try {
            await dio.delete<void>(path);
          } on DioException catch (e) {
            // Keep cleaning up; report what was left behind.
            printOnFailure('Could not delete $path: $e');
          }
        }
      } finally {
        created.clear();
        dio.close();
      }
    });

    /// Creates `<prefix> Food`, `Unit` and `Keyword`, padded with [pad], and
    /// deletes them after the test.
    Future<(Food, Unit, Keyword)> createAll(
      String prefix, {
      String pad = '',
    }) async {
      final food = await repositories.foods.create('$pad$prefix Food$pad');
      created.add('/api/food/${food.id}/');
      final unit = await repositories.units.create('$pad$prefix Unit$pad');
      created.add('/api/unit/${unit.id}/');
      final keyword = await repositories.keywords.create(
        '$pad$prefix Keyword$pad',
      );
      created.add('/api/keyword/${keyword.id}/');
      return (food, unit, keyword);
    }

    test('creates a food, unit and keyword that autocomplete finds', () async {
      final (food, unit, keyword) = await createAll(tag, pad: ' ');

      expect(food.name, '$tag Food');
      expect(unit.name, '$tag Unit');
      expect(keyword.name, '$tag Keyword');
      expect(await repositories.foods.autocomplete('$tag Fo'), [food]);
      expect(await repositories.units.autocomplete('$tag Un'), [unit]);
      expect(await repositories.keywords.autocomplete('$tag Key'), [keyword]);
    });

    test('returns an existing name in another case', () async {
      final (food, unit, keyword) = await createAll(tag);

      // Should one be created after all, the tear-down deletes it too.
      final (foodAgain, unitAgain, keywordAgain) = await createAll(
        tag.toUpperCase(),
      );

      expect(foodAgain, food);
      expect(unitAgain, unit);
      expect(keywordAgain, keyword);
    });

    test('returns seeded ones by name in another case', () async {
      final karotte = (await repositories.foods.autocomplete('Karotte'))
          .singleWhere((f) => f.name == 'Karotte');
      final el = (await repositories.units.autocomplete('EL'))
          .singleWhere((u) => u.name == 'EL');
      final suppe = (await repositories.keywords.autocomplete('Suppe'))
          .singleWhere((k) => k.name == 'Suppe');

      /// Deletes [path] after the test unless it is the seeded [seededId].
      void deleteIfNew(String path, int id, int seededId) {
        if (id != seededId) created.add(path);
      }

      final food = await repositories.foods.create('karotte');
      deleteIfNew('/api/food/${food.id}/', food.id, karotte.id);
      // Foods also match the plural name.
      final plural = await repositories.foods.create('KAROTTEN');
      deleteIfNew('/api/food/${plural.id}/', plural.id, karotte.id);
      final unit = await repositories.units.create('el');
      deleteIfNew('/api/unit/${unit.id}/', unit.id, el.id);
      final keyword = await repositories.keywords.create('SUPPE');
      deleteIfNew('/api/keyword/${keyword.id}/', keyword.id, suppe.id);

      expect(food, karotte);
      expect(plural, karotte);
      expect(unit, el);
      expect(keyword, suppe);
    });
  });

  // Classifying foods as vegan or vegetarian and searching by it. With foods
  // and recipes of its own, as other test files run at the same time and
  // compare the seeded ones; in this file, as creating foods would disturb
  // paging through all of them.
  group('diets', () {
    late TandoorRepositories anna;
    late TandoorRepositories ben;
    late TandoorClient client;

    setUp(() {
      anna = TandoorRepositories(
        TandoorConnection(tandoor.baseUrl, tandoor.token('anna')),
      );
      ben = TandoorRepositories(
        TandoorConnection(tandoor.baseUrl, tandoor.token('ben')),
      );
      client = TandoorClient(tandoor.baseUrl, tandoor.token('anna'));
    });

    tearDown(() {
      anna.close();
      ben.close();
      client.close();
    });

    /// A food of the test's own, deleted afterwards.
    Future<Food> createFood(String name, {String? category}) async {
      final food = await anna.foods.create(
        'Test Diät $name',
        category: category,
      );
      addTearDown(() => client.delete('/api/food/${food.id}/'));
      return food;
    }

    /// A recipe of the test's own with one ingredient per food in [foods],
    /// deleted afterwards (before its foods).
    Future<Recipe> createRecipe(String name, List<Food> foods) async {
      final recipe = await anna.recipes.createRecipe(
        RecipeDraft(
          name: 'Test Diät $name',
          steps: [
            StepDraft(
              ingredients: [
                for (final food in foods)
                  IngredientDraft(food: NamedRef.food(food), amount: 1),
              ],
            ),
          ],
        ),
      );
      addTearDown(() => client.delete('/api/recipe/${recipe.id}/'));
      return recipe;
    }

    test('classifies a food for everyone and keeps its other data', () async {
      final created = await createFood('Milch', category: 'Test Diät');
      final before = await anna.foods.setOnHand(created.id, onHand: true);
      expect(before.category, isNotNull);
      // A property someone keeps in Tandoor.
      final type = await client.post('/api/property-type/', {
        'name': 'Test-Eigenschaft',
        'unit': 'g',
        'description': 'Nur für den Test',
      });
      await client.patch('/api/food/${before.id}/', {
        'properties': [
          {'property_amount': 12.5, 'property_type': type},
        ],
      });

      Future<List<Object?>> properties() async =>
          switch (await client.get('/api/food/${before.id}/')) {
            {'properties': final List<Object?> properties} => properties,
            final other => fail('$other'),
          };

      expect(
        await anna.foods.setDiet(before.id, Diet.vegetarian),
        before.copyWith(diet: Diet.vegetarian),
      );
      await ben.foods.setDiet(before.id, Diet.vegan);

      expect(
        await anna.foods.fetchFood(before.id),
        before.copyWith(diet: Diet.vegan),
      );
      final both = await properties();
      expect(both, hasLength(2));
      final other = both.cast<Map<String, dynamic>>().singleWhere(
        (p) => (p['property_type'] as Map)['name'] == 'Test-Eigenschaft',
      );
      expect(other['property_amount'], 12.5);
      expect((other['property_type'] as Map)['unit'], 'g');
      expect(
        (other['property_type'] as Map)['description'],
        'Nur für den Test',
      );

      expect((await anna.foods.setDiet(before.id, null)).diet, isNull);
      expect(await properties(), hasLength(1));
    });

    test('fails for a food that is gone', () async {
      await expectLater(
        anna.foods.setDiet(999999, Diet.vegan),
        throwsA(isA<NotFoundFailure>()),
      );
    });

    test('counts how often recipes use a food', () async {
      final twice = await createFood('Zweimal');
      final never = await createFood('Nie');
      await createRecipe('Nutzung', [twice, twice]);

      final uses = await anna.foods.usage();
      expect(uses[twice.id], 2);
      expect(uses.containsKey(never.id), isFalse);
    });

    test('finds recipes whose foods all suit', () async {
      final foods = [
        for (final name in ['A', 'B', 'C']) await createFood(name),
      ];
      final dish = await createRecipe('Gericht', foods);

      Future<(bool, bool)> found(Diet diet) async {
        final page = await anna.recipes.search(RecipeQuery(diet: diet));
        expect(page.hasMore, isFalse);
        return (
          page.items.any((r) => r.id == dish.id),
          page.unclear.contains(dish.id),
        );
      }

      const match = (true, false);
      const ruledOut = (false, false);
      const unclear = (false, true);

      expect(await found(Diet.vegan), unclear);
      for (final food in foods.skip(1)) {
        await anna.foods.setDiet(food.id, Diet.vegan);
      }
      expect(await found(Diet.vegan), unclear);

      final last = foods.first;
      await anna.foods.setDiet(last.id, Diet.vegan);
      expect(await found(Diet.vegan), match);
      expect(await found(Diet.vegetarian), match);
      final read = await anna.recipes.fetchRecipe(dish.id);
      expect(certainDiet(read.foods), Diet.vegan);

      await anna.foods.setDiet(last.id, Diet.vegetarian);
      expect(await found(Diet.vegan), ruledOut);
      expect(await found(Diet.vegetarian), match);

      await anna.foods.setDiet(last.id, Diet.neither);
      expect(await found(Diet.vegan), ruledOut);
      expect(await found(Diet.vegetarian), ruledOut);

      // With text and another filter.
      await anna.foods.setDiet(last.id, Diet.vegan);
      final both = await anna.recipes.search(
        RecipeQuery(text: dish.name, foodIds: {last.id}, diet: Diet.vegan),
      );
      expect([for (final r in both.items) r.id], [dish.id]);
    });

    test('saving a recipe keeps the classification of its foods', () async {
      final created = await createFood('Tofu');
      final food = await anna.foods.setDiet(created.id, Diet.vegan);
      await anna.recipes.search(const RecipeQuery(diet: Diet.vegan));
      final saved = await createRecipe('Neu', [food]);

      expect(saved.foods.single.diet, Diet.vegan);
      expect((await anna.foods.fetchFood(food.id)).diet, Diet.vegan);
      // A new recipe counts at once.
      final page = await anna.recipes.search(
        const RecipeQuery(diet: Diet.vegan),
      );
      expect([for (final r in page.items) r.id], contains(saved.id));
    });
  });
}
