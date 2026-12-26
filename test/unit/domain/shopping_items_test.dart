import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/core/cancellation.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/services/shopping_items.dart';

import '../../fakes/fake_food_keyword_repositories.dart';

/// The food of an item without a note.
extension on ShoppingItems {
  Future<Food> foodFor(
    String name, {
    required ShoppingItemsGroupText groupText,
    String? category,
  }) async =>
      (await itemFor(name, groupText: groupText, category: category))!.food;
}

void main() {
  const text = (
    name: 'Einkaufsartikel',
    takenName: 'Einkaufsartikel (Yumdoor)',
    description: 'Keine Lebensmittel.',
  );
  const marker = shoppingItemsMarker;
  const theGroup = Food(
    id: 50,
    name: 'Einkaufsartikel',
    description: 'Keine Lebensmittel.\n\n$marker',
  );
  const karotte = Food(id: 1, name: 'Karotte', pluralName: 'Karotten');
  const oropax = Food(id: 51, name: 'Oropax', parentId: 50);

  late FakeFoodRepository foods;

  ShoppingItems items() => ShoppingItems(
    foods,
    groupNames: const ['Einkaufsartikel', 'Shopping items'],
  );

  Iterable<Food> groups() => foods.foods.where(ShoppingItems.isGroup);

  setUp(() => foods = FakeFoodRepository(const [karotte]));

  group('itemFor', () {
    Future<(String, String)?> itemFor(
      String line, {
      List<Food> known = const [],
    }) async {
      final item = await items().itemFor(line, groupText: text, known: known);
      return item == null ? null : (item.food.name, item.note);
    }

    test('uses the food before the comma, with the rest as note', () async {
      expect(await itemFor('karotte, groß, bio'), ('Karotte', 'groß, bio'));
      expect(await itemFor('Karotte'), ('Karotte', ''));
      expect(foods.created, isEmpty);
    });

    test('creates only the name before the comma', () async {
      expect(await itemFor('Oropax, weich'), ('Oropax', 'weich'));
      expect(foods.created, ['Oropax', 'Einkaufsartikel']);
    });

    test('ignores a shopping item with the note in its name', () async {
      foods.foods.addAll([
        theGroup,
        const Food(id: 60, name: 'Karotte, groß', parentId: 50),
      ]);
      expect(await itemFor('Karotte, groß'), ('Karotte', 'groß'));
    });

    test('keeps an ingredient that has a comma in its name', () async {
      foods.foods.addAll(const [
        Food(id: 60, name: 'Kreuzkümmel, gemahlen'),
        Food(id: 61, name: 'Karotte, gerieben'),
      ]);
      expect(await itemFor('Kreuzkümmel, gemahlen, fein'), (
        'Kreuzkümmel, gemahlen',
        'fein',
      ));
      expect(await itemFor('Karotte, gerieben'), ('Karotte, gerieben', ''));
      expect(foods.created, isEmpty);
    });

    test('a note that is too long creates nothing', () async {
      expect(await itemFor('Oropax, ${'ä' * 33}'), isNull);
      expect(foods.created, isEmpty);
      expect(await itemFor('Karotte, ${'ä' * 32}'), ('Karotte', 'ä' * 32));
    });

    test('known foods are not looked up', () async {
      foods.foods.clear();
      expect(await itemFor('Karotten, groß', known: const [karotte]), (
        'Karotte',
        'groß',
      ));
      expect(foods.queries, ['Karotten, groß']);
    });
  });

  test('withoutNotes suggests the food in place of an old item', () async {
    const old = Food(id: 60, name: 'Karotte, groß', parentId: 50);
    const alone = Food(id: 61, name: 'Oropax, weich', parentId: 50);
    const ingredient = Food(id: 62, name: 'Kreuzkümmel, gemahlen');
    foods.foods.addAll([theGroup, old, alone, ingredient]);

    expect(await items().withoutNotes([old, karotte, alone, ingredient]), [
      karotte,
      alone,
      ingredient,
    ]);
    expect(await items().withoutNotes([old]), [karotte]);
  });

  group('itemFor without a note', () {
    test('an existing food, in any case, is used as it is', () async {
      final food = await items().foodFor('KAROTTE', groupText: text);

      expect(food, karotte);
      expect(foods.created, isEmpty);
      expect(groups(), isEmpty);
    });

    test('an existing shopping item is used as it is', () async {
      foods.foods.addAll([theGroup, oropax]);

      final food = await items().foodFor('oropax', groupText: text);

      expect(food, oropax);
      expect(foods.created, isEmpty);
      expect(foods.moves, isEmpty);
    });

    test('the plural of a food finds that food, which stays', () async {
      final food = await items().foodFor('Karotten', groupText: text);

      expect(food, karotte);
      expect(foods.moves, isEmpty);
      expect(groups(), isEmpty);
    });

    test('a new name becomes a food in the group, created once', () async {
      final shopping = items();

      final food = await shopping.foodFor(
        'Oropax',
        groupText: text,
        category: 'Drogerie',
      );

      final created = groups().single;
      expect(created.name, 'Einkaufsartikel');
      expect(created.description, contains(marker));
      expect(created.description, startsWith('Keine Lebensmittel.'));
      expect(food.parentId, created.id);
      expect(
        foods.foods.firstWhere((f) => f.name == 'Oropax').parentId,
        created.id,
      );
      expect(foods.categories['Oropax'], 'Drogerie');

      // Again, also from another device: the same food.
      final again = await items().foodFor('oropax', groupText: text);
      expect(again.id, food.id);
      expect(foods.foods.where((f) => f.name == 'Oropax'), hasLength(1));
      expect(groups(), hasLength(1));
    });

    test(
      'a food in recipes the name search missed stays where it is',
      () async {
        foods = _NoSearch(const [Food(id: 9, name: 'Ei')])..inRecipes.add(9);

        final food = await items().foodFor('ei', groupText: text);

        expect(food.id, 9);
        expect(foods.moves, isEmpty);
      },
    );

    test('if moving fails, the new food is used at the top', () async {
      foods = _FailingMove(const [karotte]);

      final food = await items().foodFor('Oropax', groupText: text);

      expect(food.name, 'Oropax');
      expect(food.parentId, isNull);
    });

    test('a group deleted in Tandoor meanwhile is created anew', () async {
      foods.foods.add(theGroup);
      final shopping = items();
      await shopping.group(text);
      foods.foods.remove(theGroup);

      final food = await shopping.foodFor('Oropax', groupText: text);

      final created = groups().single;
      expect(created.id, isNot(theGroup.id));
      expect(food.parentId, created.id);
    });

    test('an existing group is used', () async {
      foods.foods.add(theGroup);

      final food = await items().foodFor('Sprühenteiser', groupText: text);

      expect(food.parentId, theGroup.id);
      expect(groups(), [theGroup]);
    });
  });

  group('the group', () {
    test('is found by its marker, not by its name', () async {
      foods.foods.addAll([
        const Food(id: 40, name: 'Einkaufsartikel'),
        const Food(id: 60, name: 'Haushalt', description: 'Notiz $marker'),
      ]);

      final found = await items().findGroup();

      expect(found?.id, 60);
      // Not found under its own name: every food at the top was read.
      expect(foods.rootReads, 1);
    });

    test('found by name, the top of the tree is not read', () async {
      foods.foods.add(theGroup);

      expect(await items().findGroup(), theGroup);
      expect(foods.rootReads, 0);
    });

    test('a group under another food is none', () async {
      foods.foods.add(
        const Food(
          id: 60,
          name: 'Einkaufsartikel',
          parentId: 1,
          description: marker,
        ),
      );

      expect(await items().findGroup(), isNull);
    });

    test('of several, the oldest', () async {
      foods.foods.addAll([
        const Food(id: 70, name: 'Shopping items', description: marker),
        theGroup,
      ]);

      expect((await items().findGroup())?.id, theGroup.id);
    });

    test(
      'a missing group is created once for calls at the same time',
      () async {
        final shopping = items();

        final both = await Future.wait([
          shopping.group(text),
          shopping.group(text),
        ]);

        expect(both[0].id, both[1].id);
        expect(foods.created, ['Einkaufsartikel']);
        expect(groups(), hasLength(1));
      },
    );

    test('two devices racing end up with one group', () async {
      final both = await Future.wait([
        items().group(text),
        items().group(text),
      ]);

      expect(both[0].id, both[1].id);
      expect(groups(), hasLength(1));
    });

    test('is read again before it is created', () async {
      final device = items();
      expect(await device.findGroup(), isNull);
      // Meanwhile another device, in English, creates it.
      await items().group((
        name: 'Shopping items',
        takenName: 'Shopping items (Yumdoor)',
        description: 'Not food.',
      ));

      final found = await device.group(text);

      expect(found.name, 'Shopping items');
      expect(groups(), hasLength(1));
      expect(foods.created, ['Shopping items']);
    });

    test('a name taken by another food gets a suffix', () async {
      foods.foods.add(const Food(id: 40, name: 'Einkaufsartikel'));

      final created = await items().group(text);

      expect(created.name, 'Einkaufsartikel (Yumdoor)');
      expect(ShoppingItems.isGroup(created), isTrue);
      expect(foods.foods.firstWhere((f) => f.id == 40).description, isEmpty);
    });
  });

  group('hiding', () {
    const deeper = Food(id: 52, name: 'Schaumstoff', parentId: 51);
    const gemuese = Food(id: 10, name: 'Gemüse');
    const lauch = Food(id: 11, name: 'Lauch', parentId: 10);

    setUp(() => foods.foods.addAll([theGroup, oropax, deeper, gemuese, lauch]));

    test('notices a food moved in or out with what is below it', () async {
      const lower = Food(id: 12, name: 'Lauchringe', parentId: 11);
      foods.foods.add(lower);
      final shopping = items();
      expect(await shopping.withoutShoppingItems([lower]), [lower]);

      await shopping.moveToGroup(gemuese.id, groupText: text);
      expect(await shopping.withoutShoppingItems([lower]), isEmpty);

      final moved = foods.foods.firstWhere((f) => f.id == gemuese.id);
      await shopping.asIngredient(moved);
      expect(await shopping.withoutShoppingItems([lower]), [lower]);
    });

    test('a shopping item a recipe has is shown', () async {
      foods.inRecipes.add(oropax.id);

      expect(await items().withoutShoppingItems([oropax, deeper]), [oropax]);
    });

    test('a parent read that fails further up is tried again', () async {
      final flaky = _FailingFetch([...foods.foods], failing: {theGroup.id});
      foods = flaky;
      final shopping = items();

      expect(await shopping.withoutShoppingItems([deeper]), [deeper]);
      flaky.failing.clear();
      expect(await shopping.withoutShoppingItems([deeper]), isEmpty);
    });

    test('a parent that fails for several foods hides none of them', () async {
      final shown = await items().withoutShoppingItems([
        const Food(id: 97, name: 'Waise 1', parentId: 98),
        const Food(id: 99, name: 'Waise 2', parentId: 98),
      ]);

      expect(shown, hasLength(2));
    });

    test('leaves out the group and what is below it', () async {
      final shown = await items().withoutShoppingItems([
        karotte,
        theGroup,
        oropax,
        deeper,
        gemuese,
        lauch,
      ]);

      expect(shown, [karotte, gemuese, lauch]);
    });

    test('a parent that cannot be read is no group', () async {
      final shown = await items().withoutShoppingItems([
        const Food(id: 99, name: 'Waise', parentId: 98),
      ]);

      expect(shown.single.id, 99);
    });

    test('IngredientFoods suggests no shopping items', () async {
      final ingredients = IngredientFoods(foods, items());

      expect(await ingredients.autocomplete('o'), [karotte]);
      expect((await ingredients.list('o', page: 1)).items, [karotte]);
    });

    test('IngredientFoods takes a shopping item put in a recipe out of the '
        'group', () async {
      final ingredients = IngredientFoods(foods, items());

      final food = await ingredients.create('Oropax');

      expect(food.parentId, isNull);
      expect(foods.moves, [(foodId: 51, parentId: null)]);
      expect(await ingredients.autocomplete('Oropax'), hasLength(1));
    });

    test('IngredientFoods creates new foods at the top', () async {
      final food = await IngredientFoods(foods, items()).create('Lauchzwiebel');

      expect(food.parentId, isNull);
      expect(foods.moves, isEmpty);
    });
  });

  group('moving into the group', () {
    const sprueh = Food(id: 30, name: 'Sprühenteiser');

    setUp(() => foods.foods.add(sprueh));

    test('kindOf tells shopping items, ingredients and unused foods', () async {
      foods.foods.addAll([theGroup, oropax]);
      foods.inRecipes.add(karotte.id);
      final shopping = items();

      expect(await shopping.kindOf(oropax.id), ShoppingFoodKind.shoppingItem);
      expect(await shopping.kindOf(theGroup.id), ShoppingFoodKind.shoppingItem);
      expect(await shopping.kindOf(karotte.id), ShoppingFoodKind.inRecipes);
      expect(await shopping.kindOf(sprueh.id), ShoppingFoodKind.unused);
    });

    test('moves an unused food, creating the group', () async {
      final shopping = items();

      final kind = await shopping.moveToGroup(sprueh.id, groupText: text);

      expect(kind, ShoppingFoodKind.unused);
      final created = groups().single;
      expect(foods.moves, [(foodId: sprueh.id, parentId: created.id)]);
      expect(await shopping.kindOf(sprueh.id), ShoppingFoodKind.shoppingItem);
      expect(
        await shopping.withoutShoppingItems(await foods.autocomplete('Sprüh')),
        isEmpty,
      );
    });

    test('a food in recipes stays', () async {
      foods.inRecipes.add(karotte.id);

      final kind = await items().moveToGroup(karotte.id, groupText: text);

      expect(kind, ShoppingFoodKind.inRecipes);
      expect(foods.moves, isEmpty);
      expect(groups(), isEmpty);
    });

    test('a group deleted in Tandoor meanwhile is created anew', () async {
      foods.foods.add(theGroup);
      final shopping = items();
      await shopping.group(text);
      foods.foods.remove(theGroup);

      await shopping.moveToGroup(sprueh.id, groupText: text);

      final created = groups().single;
      expect(created.id, isNot(theGroup.id));
      expect(
        foods.foods.firstWhere((f) => f.id == sprueh.id).parentId,
        created.id,
      );
    });
  });
}

/// Finds nothing by name, like a search with more matches than asked for.
class _NoSearch extends FakeFoodRepository {
  _NoSearch(super.foods);

  @override
  Future<List<Food>> autocomplete(
    String query, {
    int limit = 10,
    CancelSignal? cancel,
  }) async => const [];
}

/// Can't move foods.
class _FailingMove extends FakeFoodRepository {
  _FailingMove(super.foods);

  @override
  Future<void> move(int foodId, {required int? parentId}) async =>
      throw const ServerFailure();
}

/// Fails to read the foods [failing].
class _FailingFetch extends FakeFoodRepository {
  _FailingFetch(super.foods, {required Set<int> failing})
    : failing = {...failing};

  final Set<int> failing;

  @override
  Future<Food> fetchFood(int id) async {
    if (failing.contains(id)) throw const OfflineFailure();
    return super.fetchFood(id);
  }
}
