@Tags(['integration'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/data/api/tandoor_dio.dart';
import 'package:yumdoor/data/repositories/tandoor_repositories.dart';
import 'package:yumdoor/domain/services/shopping_items.dart';

import 'seeded_tandoor.dart';

const _groupText = (
  name: 'Einkaufsartikel',
  takenName: 'Einkaufsartikel (Yumdoor)',
  description: 'Dinge, die keine Lebensmittel sind.',
);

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

  test('a non-food item goes into the shopping items group, once', () async {
    final name = 'Yumdoor Oropax ${DateTime.now().microsecondsSinceEpoch}';
    final dio = createTandoorDio(tandoor.baseUrl, token: tandoor.token('anna'));
    final items = ShoppingItems(anna.foods, groupNames: [_groupText.name]);
    final entryIds = <int>[];
    int? foodId;
    try {
      final food = await items.foodFor(name, groupText: _groupText);
      foodId = food.id;
      final entry = await anna.shopping.addItem(food.id, 1);
      entryIds.add(entry.id);

      // A normal user created the group and moved the food into it.
      final group = await items.findGroup();
      expect(group, isNotNull);
      expect(ShoppingItems.isGroup(group!), isTrue);
      expect(group.parentId, isNull);
      final stored = await anna.foods.fetchFood(food.id);
      expect(stored.parentId, group.id);
      expect(stored.name, name);

      // Ben's device finds the same group and the same food.
      final bens = ShoppingItems(ben.foods, groupNames: [_groupText.name]);
      final again = await bens.foodFor(
        name.toLowerCase(),
        groupText: _groupText,
      );
      expect(again.id, food.id);
      entryIds.add((await ben.shopping.addItem(again.id, 1)).id);
      expect(
        [
          for (final f in await anna.foods.autocomplete(name, limit: 25))
            if (f.name.toLowerCase() == name.toLowerCase()) f.id,
        ],
        [food.id],
      );
      expect((await bens.group(_groupText)).id, group.id);

      // Left out as an ingredient, still suggested on the list.
      expect(
        await IngredientFoods(anna.foods, items).autocomplete(name),
        isEmpty,
      );
      expect(await anna.foods.autocomplete(name), hasLength(1));
      expect(await items.kindOf(food.id), ShoppingFoodKind.shoppingItem);
    } finally {
      await anna.shopping.deleteEntries(
        (await anna.shopping.fetch()).entries.where(
          (e) => entryIds.contains(e.id),
        ),
      );
      if (foodId != null) await dio.delete<void>('/api/food/$foodId/');
      dio.close();
    }
  });

  test(
    'tells foods in recipes from unused ones and moves only those',
    () async {
      final dio = createTandoorDio(
        tandoor.baseUrl,
        token: tandoor.token('anna'),
      );
      final items = ShoppingItems(anna.foods, groupNames: [_groupText.name]);
      final name =
          'Yumdoor Sprühenteiser ${DateTime.now().microsecondsSinceEpoch}';
      int? foodId;
      try {
        final karotte = (await anna.foods.autocomplete('Karotte'))
            .singleWhere((f) => f.name == 'Karotte');
        expect(await items.kindOf(karotte.id), ShoppingFoodKind.inRecipes);
        // Its parent is in no recipe itself, but its child is.
        expect(await anna.foods.isInRecipes(karotte.parentId!), isTrue);
        expect(
          await items.moveToGroup(karotte.id, groupText: _groupText),
          ShoppingFoodKind.inRecipes,
        );
        expect(
          (await anna.foods.fetchFood(karotte.id)).parentId,
          karotte.parentId,
        );

        // A food made the old way, at the top: moved into the group.
        final food = await anna.foods.create(name);
        foodId = food.id;
        expect(food.parentId, isNull);
        expect(await items.kindOf(food.id), ShoppingFoodKind.unused);
        await items.moveToGroup(food.id, groupText: _groupText);
        final group = await items.group(_groupText);
        expect((await anna.foods.fetchFood(food.id)).parentId, group.id);

        // Picked for a recipe, it is an ingredient again.
        final ingredient = await IngredientFoods(
          anna.foods,
          items,
        ).create(name);
        expect(ingredient.id, food.id);
        expect((await anna.foods.fetchFood(food.id)).parentId, isNull);
      } finally {
        if (foodId != null) await dio.delete<void>('/api/food/$foodId/');
        dio.close();
      }
    },
  );
}
