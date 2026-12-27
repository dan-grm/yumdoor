@Tags(['integration'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/data/api/tandoor_dio.dart';
import 'package:yumdoor/data/repositories/tandoor_repositories.dart';
import 'package:yumdoor/domain/models/diet.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/models/recipe.dart';
import 'package:yumdoor/domain/models/recipe_draft.dart';
import 'package:yumdoor/domain/models/recipe_query.dart';

import '../../tool/seed.dart' show TandoorClient;
import '../../tool/seed/data.dart';
import 'seeded_tandoor.dart';

// Classifying foods as vegan or vegetarian and searching by it, against the
// seeded Tandoor.
void main() {
  final tandoor = SeededTandoor.load();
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

  Future<List<Food>> allFoods() async =>
      (await anna.foods.list('', page: 1, pageSize: 200)).items;

  tearDown(() async {
    for (final food in await allFoods()) {
      if (food.diet != null) await anna.foods.setDiet(food.id, null);
    }
    anna.close();
    ben.close();
    client.close();
  });

  Future<Recipe> recipe(String name) async {
    final page = await anna.recipes.search(
      RecipeQuery(text: name),
      pageSize: 100,
    );
    return anna.recipes.fetchRecipe(
      page.items.singleWhere((r) => r.name == name).id,
    );
  }

  final seeded = seedRecipes.first.name;

  test('classifies a food for everyone and keeps its other data', () async {
    final before = (await allFoods()).firstWhere(
      (f) => f.onHand && f.category != null,
    );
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
    addTearDown(() async {
      await client.patch('/api/food/${before.id}/', {'properties': <Object>[]});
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
    expect((other['property_type'] as Map)['description'], 'Nur für den Test');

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
    final uses = await anna.foods.usage();

    final foods = (await recipe(seeded)).foods;
    expect(uses.keys, containsAll([for (final f in foods) f.id]));
    final salt = (await allFoods()).singleWhere((f) => f.name == 'Salz');
    expect(
      uses[salt.id],
      greaterThanOrEqualTo(
        seedRecipes
            .where(
              (r) => r.steps.any(
                (s) => s.ingredients.any((i) => i.food == 'Salz'),
              ),
            )
            .length,
      ),
    );
  });

  test('finds recipes whose foods all suit', () async {
    Future<(bool, bool)> found(Diet diet, Recipe recipe) async {
      final page = await anna.recipes.search(RecipeQuery(diet: diet));
      expect(page.hasMore, isFalse);
      return (
        page.items.any((r) => r.id == recipe.id),
        page.unclear.contains(recipe.id),
      );
    }

    const match = (true, false);
    const ruledOut = (false, false);
    const unclear = (false, true);

    final dish = await recipe(seeded);
    expect(dish.foods.length, greaterThan(2));
    expect(await found(Diet.vegan, dish), unclear);

    for (final food in dish.foods.skip(1)) {
      await anna.foods.setDiet(food.id, Diet.vegan);
    }
    expect(await found(Diet.vegan, dish), unclear);

    final last = dish.foods.first;
    await anna.foods.setDiet(last.id, Diet.vegan);
    expect(await found(Diet.vegan, dish), match);
    expect(await found(Diet.vegetarian, dish), match);
    expect(certainDiet((await recipe(seeded)).foods), Diet.vegan);

    await anna.foods.setDiet(last.id, Diet.vegetarian);
    expect(await found(Diet.vegan, dish), ruledOut);
    expect(await found(Diet.vegetarian, dish), match);

    await anna.foods.setDiet(last.id, Diet.neither);
    expect(await found(Diet.vegan, dish), ruledOut);
    expect(await found(Diet.vegetarian, dish), ruledOut);

    // With text and another filter.
    await anna.foods.setDiet(last.id, Diet.vegan);
    final both = await anna.recipes.search(
      RecipeQuery(text: seeded, foodIds: {last.id}, diet: Diet.vegan),
    );
    expect([for (final r in both.items) r.id], contains(dish.id));
  });

  test('saving a recipe keeps the classification of its foods', () async {
    final foods = (await allFoods()).take(2).toList();
    final food = await anna.foods.setDiet(foods.first.id, Diet.vegan);
    final saved = await anna.recipes.createRecipe(
      RecipeDraft(
        name: 'Test Ernährung',
        steps: [
          StepDraft(
            ingredients: [
              IngredientDraft(food: NamedRef.food(food), amount: 1),
            ],
          ),
        ],
      ),
    );
    addTearDown(() => client.delete('/api/recipe/${saved.id}/'));

    expect(saved.foods.single.diet, Diet.vegan);
    expect((await anna.foods.fetchFood(food.id)).diet, Diet.vegan);
    // A new recipe counts at once.
    final page = await anna.recipes.search(const RecipeQuery(diet: Diet.vegan));
    expect([for (final r in page.items) r.id], contains(saved.id));
  });
}
