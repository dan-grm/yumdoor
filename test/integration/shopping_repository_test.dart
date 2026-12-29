@Tags(['integration'])
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/app/repository_providers.dart';
import 'package:yumdoor/data/api/tandoor_dio.dart';
import 'package:yumdoor/data/cache/cache_database.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/data/cache/pending_shopping_item_cache.dart';
import 'package:yumdoor/data/cache/shopping_check_cache.dart';
import 'package:yumdoor/data/repositories/tandoor_repositories.dart';
import 'package:yumdoor/domain/models/calendar_day.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/models/meal_plan.dart';
import 'package:yumdoor/domain/models/recipe.dart';
import 'package:yumdoor/domain/models/recipe_query.dart';
import 'package:yumdoor/domain/models/shopping.dart';
import 'package:yumdoor/domain/models/unit.dart';
import 'package:yumdoor/domain/services/food_note.dart';
import 'package:yumdoor/domain/services/shopping_items.dart';
import 'package:yumdoor/domain/services/shopping_edit.dart';
import 'package:yumdoor/domain/services/shopping_list_groups.dart';
import 'package:yumdoor/domain/repositories/shopping_repository.dart';
import 'package:yumdoor/features/shopping/pending_items.dart';
import 'package:yumdoor/features/shopping/shopping_providers.dart';

import '../../tool/seed/data.dart';
import '../fakes/fake_connectivity_service.dart';
import '../fakes/fake_pending_shopping_items.dart';
import '../fakes/fake_shopping_check_queue.dart';
import '../fakes/in_memory_local_store.dart';
import 'seeded_tandoor.dart';

// Other test files run at the same time and may change entries of meal plans
// on the shopping list, so the checks on what changed look only at the items
// added by hand.
const _groupText = (
  name: 'Einkaufsartikel',
  takenName: 'Einkaufsartikel (Yumdoor)',
  description: 'Dinge, die keine Lebensmittel sind.',
);

/// The food of an item without a note.
extension on ShoppingItems {
  Future<Food> foodFor(
    String name, {
    required ShoppingItemsGroupText groupText,
    String? category,
  }) async =>
      (await itemFor(name, groupText: groupText, category: category))!.food;
}

/// [addItem] creates the entry, but the answer to the next [lost] requests
/// gets lost.
class _LossyShopping implements ShoppingRepository {
  _LossyShopping(this._real);

  final ShoppingRepository _real;
  var lost = 0;

  @override
  Future<ShoppingEntry> addItem(
    int foodId,
    double amount, {
    int? unitId,
    String note = '',
  }) async {
    final entry = await _real.addItem(
      foodId,
      amount,
      unitId: unitId,
      note: note,
    );
    if (lost == 0) return entry;
    lost--;
    throw const OfflineFailure();
  }

  @override
  Future<ShoppingListSnapshot> fetch({DateTime? updatedAfter}) =>
      _real.fetch(updatedAfter: updatedAfter);

  @override
  Future<void> setChecked(Set<int> ids, {required bool checked}) =>
      _real.setChecked(ids, checked: checked);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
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

  /// The entry Anna sees for the item [food] added by hand.
  Future<ShoppingEntry> looseEntry(String food) async =>
      (await anna.shopping.fetch()).entries.singleWhere(
        (e) => e.source == null && e.food.name == food,
      );

  test("Anna sees the household's list, Ben's entries included", () async {
    final list = await anna.shopping.fetch();

    expect(list.truncated, isFalse);
    final loose = list.entries.where((e) => e.source == null);
    expect(
      [for (final e in loose) (e.food.name, e.amount, e.unit?.name)],
      unorderedEquals([
        for (final (food, amount, unit, _) in seedLooseShopping)
          (food, amount.toDouble(), unit),
      ]),
    );
    final oats = loose.singleWhere((e) => e.food.name == 'Haferflocken');
    expect(oats.createdBy.name, 'Ben');
    expect(oats.food.category?.name, 'Trockenwaren');
    expect(
      loose.singleWhere((e) => e.food.name == 'Küchenrolle').food.category,
      isNull,
    );
    expect(loose.singleWhere((e) => e.food.name == 'Milch').checked, isTrue);

    // Entries for Ben's meal plans, with their recipe and plan.
    final dal = list.entries.where(
      (e) => e.source?.recipeName == 'Linsen-Dal mit Karotten',
    );
    expect(dal, isNotEmpty);
    expect({for (final e in dal) e.createdBy.name}, {'Ben'});
    final source = dal.first.source!;
    expect(source.servings, 4);
    expect(source.mealPlan?.label, 'Linsen-Dal mit Karotten');
    expect(source.mealPlan?.onShoppingList, isTrue);
    // Ben sees the same items.
    expect(
      {
        for (final e in (await ben.shopping.fetch()).entries)
          if (e.source == null) e.id,
      },
      {for (final e in loose) e.id},
    );
  });

  test('checks entries off and on again in bulk', () async {
    final oats = await looseEntry('Haferflocken');
    final lemon = await looseEntry('Zitrone');
    final ids = {oats.id, lemon.id};
    expect(oats.checked || lemon.checked, isFalse);

    try {
      // Anna checks off an entry of Ben's, too.
      await anna.shopping.setChecked(ids, checked: true);
      final checked = (await ben.shopping.fetch()).entries.where(
        (e) => ids.contains(e.id),
      );
      expect([for (final e in checked) e.checked], [true, true]);
      expect([for (final e in checked) e.completedAt], everyElement(isNotNull));
    } finally {
      await anna.shopping.setChecked(ids, checked: false);
    }

    final unchecked = (await anna.shopping.fetch()).entries.where(
      (e) => ids.contains(e.id),
    );
    expect([for (final e in unchecked) e.checked], [false, false]);
    expect([for (final e in unchecked) e.completedAt], [null, null]);
  });

  test('updatedAfter returns only what changed since, by anyone', () async {
    final before = await anna.shopping.fetch();
    final oats = before.entries.singleWhere(
      (e) => e.source == null && e.food.name == 'Haferflocken',
    );
    try {
      // Ben checks off an entry Anna will see as changed.
      await ben.shopping.setChecked({oats.id}, checked: true);

      // Without syncedAt's margin: the server's time of the first read, so
      // the changes of the tests before are older.
      final changes = await anna.shopping.fetch(
        updatedAfter: before.syncedAt.add(const Duration(minutes: 1)),
      );

      expect(changes.entries.length, lessThan(before.entries.length));
      final loose = changes.entries.where((e) => e.source == null);
      expect([for (final e in loose) (e.id, e.checked)], [(oats.id, true)]);
      expect(changes.syncedAt.isAfter(before.syncedAt), isTrue);
    } finally {
      await ben.shopping.setChecked({oats.id}, checked: false);
    }
  });

  test('lists the supermarket with its category order', () async {
    final markets = await ben.shopping.supermarkets();
    final market = markets.singleWhere((m) => m.name == seedSupermarket);
    final list = await ben.shopping.fetch();
    final categories = {
      for (final e in list.entries)
        if (e.food.category case final category?) category.id: category.name,
    };

    // The categories in use come in the seeded order.
    expect(
      [for (final id in market.categoryIds) ?categories[id]],
      [
        for (final name in seedCategories)
          if (categories.containsValue(name)) name,
      ],
    );
    expect(market.categoryIds, hasLength(seedCategories.length));
  });

  test('sets and clears on hand for the household', () async {
    // Not in any recipe, so recipe searches running meanwhile don't notice.
    final paper = (await looseEntry('Küchenrolle')).food;

    try {
      final marked = await anna.foods.setOnHand(paper.id, onHand: true);
      expect(marked.onHand, isTrue);
      expect((await ben.foods.fetchFood(paper.id)).onHand, isTrue);

      final cleared = await ben.foods.setOnHand(paper.id, onHand: false);
      expect(cleared.onHand, isFalse);
      expect((await anna.foods.fetchFood(paper.id)).onHand, isFalse);
    } finally {
      await anna.foods.setOnHand(paper.id, onHand: false);
    }
  });

  test(
    '"usually at home" and the shopping list leave each other alone',
    () async {
      final entry = await looseEntry('Küchenrolle');
      final id = entry.food.id;
      Future<ShoppingEntry> seenByBen() async => (await ben.shopping.fetch())
          .entries
          .singleWhere((e) => e.id == entry.id);

      try {
        await anna.foods.setOnHand(id, onHand: true);
        final tagged = await seenByBen();
        expect(tagged.checked, isFalse);
        expect(tagged.amount, entry.amount);

        await anna.shopping.setChecked({entry.id}, checked: true);
        expect((await ben.foods.fetchFood(id)).onHand, isTrue);
        await anna.shopping.setChecked({entry.id}, checked: false);
        expect((await ben.foods.fetchFood(id)).onHand, isTrue);
      } finally {
        await anna.foods.setOnHand(id, onHand: false);
      }
    },
  );

  test('a checked entry can be edited and keeps its completion time', () async {
    final created = await anna.shopping.addItem(
      (await looseEntry('Küchenrolle')).food.id,
      1,
    );
    Future<ShoppingEntry> read() async => (await ben.shopping.fetch()).entries
        .singleWhere((e) => e.id == created.id);
    try {
      await anna.shopping.setChecked({created.id}, checked: true);
      final checked = await read();
      final edited = await anna.shopping.editEntries([
        ShoppingEntryEdit(
          entry: checked,
          foodId: checked.food.id,
          unit: null,
          amount: 3,
          note: 'groß',
        ),
      ]);

      expect(edited.single.checked, isTrue);
      final after = await read();
      expect(after.checked, isTrue);
      expect(after.completedAt, checked.completedAt);
      expect((after.amount, after.note), (3, 'groß'));
    } finally {
      await anna.shopping.deleteEntries([created]);
    }
  });

  /// The seeded salad, read fresh: 2 servings, Olivenöl on hand, Salz and
  /// Pfeffer ignored.
  Future<Recipe> salad() async {
    final page = await anna.recipes.search(
      const RecipeQuery(text: 'Tomaten-Mozzarella-Salat'),
    );
    final summary = page.items.singleWhere(
      (r) => r.name == 'Tomaten-Mozzarella-Salat',
    );
    return anna.recipes.fetchRecipe(summary.id, allowCached: false);
  }

  test('adds a recipe for a new meal plan and removes it again', () async {
    final recipe = await salad();
    final lunch = (await anna.mealTypes.list()).firstWhere(
      (t) => t.name == 'Mittagessen',
    );
    // Far from the seeded week, so the meal plan tests don't see it.
    final plan = await anna.mealPlans.create(
      NewMealPlan(
        recipeId: recipe.id,
        servings: 4,
        day: CalendarDay.today().addDays(200),
        mealType: lunch,
      ),
    );
    try {
      expect(plan.onShoppingList, isFalse);

      final added = await anna.shopping.addRecipe(
        recipe,
        4,
        mealPlanId: plan.id,
      );

      expect(added.onHandCount, 1);
      // Ben sees them, scaled from 2 to 4 servings.
      final entries = (await ben.shopping.fetch()).entries
          .where((e) => e.source?.mealPlan?.id == plan.id)
          .toList();
      expect(
        [for (final e in entries) (e.food.name, e.amount, e.unit?.name)],
        unorderedEquals([
          ('Tomate', 8.0, 'Stück'),
          ('Mozzarella', 2.0, 'Stück'),
          ('Basilikum', 1.0, 'Bund'),
        ]),
      );
      expect(added.neededCount, entries.length);
      final source = entries.first.source!;
      expect(source.recipeId, recipe.id);
      expect(source.servings, 4);
      expect(source.mealPlan?.onShoppingList, isTrue);
      expect({for (final e in entries) e.source?.listRecipeId}, hasLength(1));
      expect(await onShoppingList(anna, plan), isTrue);

      // Deleting a few keeps the plan on the list, deleting the rest not.
      await ben.shopping.deleteEntries(entries.take(2));
      expect(await onShoppingList(anna, plan), isTrue);
      await anna.shopping.deleteEntries(entries);

      expect(
        (await anna.shopping.fetch()).entries.where(
          (e) => e.source?.mealPlan?.id == plan.id,
        ),
        isEmpty,
      );
      expect(await onShoppingList(anna, plan), isFalse);
    } finally {
      await anna.mealPlans.delete(plan.id);
    }
  });

  test(
    'adding a week twice, skipping plans on the list, adds nothing twice',
    () async {
      final recipe = await salad();
      final lunch = (await anna.mealTypes.list()).firstWhere(
        (t) => t.name == 'Mittagessen',
      );
      // A week of its own, far from the seeded one.
      final first = CalendarDay.today().addDays(300);
      final last = first.addDays(6);
      final created = <MealPlan>[];
      for (final offset in [0, 2, 4]) {
        created.add(
          await anna.mealPlans.create(
            NewMealPlan(
              recipeId: recipe.id,
              servings: 2,
              day: first.addDays(offset),
              mealType: lunch,
            ),
          ),
        );
      }
      final ids = {for (final plan in created) plan.id};
      List<ShoppingEntry> ours(ShoppingListSnapshot list) => [
        for (final e in list.entries)
          if (ids.contains(e.source?.mealPlan?.id)) e,
      ];

      /// What the planner's "Einkauf für die Woche" does.
      Future<int> addWeek() async {
        var added = 0;
        for (final plan in (await anna.mealPlans.list(first, last)).plans) {
          if (plan.recipe == null || plan.onShoppingList) continue;
          final fresh = await anna.recipes.fetchRecipe(
            plan.recipe!.id,
            allowCached: false,
          );
          await anna.shopping.addRecipe(
            fresh,
            plan.servings,
            mealPlanId: plan.id,
          );
          added++;
        }
        return added;
      }

      try {
        expect(await addWeek(), 3);
        final once = ours(await anna.shopping.fetch());
        expect(once, hasLength(3 * 3));
        for (final plan in (await anna.mealPlans.list(first, last)).plans) {
          expect(plan.onShoppingList, isTrue);
        }

        expect(await addWeek(), 0);
        expect(ours(await anna.shopping.fetch()).map((e) => e.id).toSet(), {
          for (final e in once) e.id,
        });
      } finally {
        await anna.shopping.deleteEntries(ours(await anna.shopping.fetch()));
        for (final plan in created) {
          await anna.mealPlans.delete(plan.id);
        }
      }
    },
  );

  test('adds a recipe without a meal plan', () async {
    final recipe = await salad();
    // Entries of the salad without a plan come from this test only; other
    // test files may change other entries meanwhile.
    bool ours(ShoppingEntry e) =>
        e.source?.recipeId == recipe.id && e.source?.mealPlan == null;
    expect((await anna.shopping.fetch()).entries.where(ours), isEmpty);

    var entries = <ShoppingEntry>[];
    try {
      final added = await anna.shopping.addRecipe(recipe, 2);
      entries = (await anna.shopping.fetch()).entries.where(ours).toList();

      expect(added.neededCount, 3);
      expect(
        [for (final e in entries) (e.food.name, e.amount)],
        unorderedEquals([
          ('Tomate', 4.0),
          ('Mozzarella', 1.0),
          ('Basilikum', 0.5),
        ]),
      );
      expect(entries.first.source?.recipeName, 'Tomaten-Mozzarella-Salat');
    } finally {
      if (entries.isEmpty) {
        entries = (await anna.shopping.fetch()).entries.where(ours).toList();
      }
      await anna.shopping.deleteEntries(entries);
    }
  });

  test('adds an item by hand and deletes it', () async {
    final recipe = await salad();
    final mozzarella = recipe.steps
        .expand((s) => s.ingredients)
        .singleWhere((i) => i.food?.name == 'Mozzarella');

    final item = await ben.shopping.addItem(
      mozzarella.food!.id,
      3,
      unitId: mozzarella.unit!.id,
    );
    try {
      expect(item.source, isNull);
      expect(item.food.name, 'Mozzarella');
      expect(item.unit?.name, 'Stück');
      expect(item.amount, 3);
      expect(item.createdBy.name, 'Ben');
      expect(
        (await anna.shopping.fetch()).entries.map((e) => e.id),
        contains(item.id),
      );
      // Sending the ids leaves the food and unit as they were.
      final again = await anna.recipes.fetchRecipe(
        recipe.id,
        allowCached: false,
      );
      expect(again.steps, recipe.steps);
    } finally {
      await anna.shopping.deleteEntries([item]);
    }

    expect(
      (await anna.shopping.fetch()).entries.map((e) => e.id),
      isNot(contains(item.id)),
    );
    // Gone already: ignored.
    await anna.shopping.deleteEntries([item]);
  });

  // Here rather than in a file of its own: it adds items by hand, which the
  // tests above count.
  test("Anna's open list sees Ben's check-off and new item", () async {
    final recipe = await salad();
    final mozzarella = recipe.steps
        .expand((s) => s.ingredients)
        .singleWhere((i) => i.food?.name == 'Mozzarella');
    final first = await ben.shopping.addItem(mozzarella.food!.id, 1);
    final added = <ShoppingEntry>[first];
    final annasPhone = ProviderContainer(
      overrides: [
        shoppingRepositoryProvider.overrideWithValue(anna.shopping),
        userRepositoryProvider.overrideWithValue(anna.users),
        pendingShoppingItemsProvider.overrideWithValue(
          FakePendingShoppingItems(),
        ),
        shoppingCheckQueueProvider.overrideWithValue(FakeShoppingCheckQueue()),
      ],
    );
    try {
      ShoppingEntry? shown(int id) {
        for (final entry
            in annasPhone.read(shoppingListProvider).requireValue.entries) {
          if (entry.id == id) return entry;
        }
        return null;
      }

      annasPhone.listen(shoppingListProvider, (_, _) {});
      await annasPhone.read(shoppingListProvider.future);
      final list = annasPhone.read(shoppingListProvider.notifier);
      expect(shown(first.id)!.checked, isFalse);

      await ben.shopping.setChecked({first.id}, checked: true);
      added.add(await ben.shopping.addItem(mozzarella.food!.id, 2));
      await list.poll();

      expect(shown(first.id)!.checked, isTrue);
      expect(shown(first.id)!.completedAt, isNotNull);
      expect(shown(added.last.id)!.amount, 2);

      // Deleted: gone with the next full read, not with a poll.
      await ben.shopping.deleteEntries([added.last]);
      await list.poll();
      expect(shown(added.last.id), isNotNull);
      await list.refresh();
      expect(shown(added.last.id), isNull);
    } finally {
      annasPhone.dispose();
      await ben.shopping.deleteEntries(added);
    }
  });

  // Here for the same reason as the test above.
  test('check-offs made offline are sent once back online', () async {
    final recipe = await salad();
    final mozzarella = recipe.steps
        .expand((s) => s.ingredients)
        .singleWhere((i) => i.food?.name == 'Mozzarella');
    final kept = await ben.shopping.addItem(mozzarella.food!.id, 4);
    final deleted = await ben.shopping.addItem(mozzarella.food!.id, 5);
    final db = CacheDatabase(NativeDatabase.memory());
    final queue = ShoppingCheckCache(db, server: tandoor.baseUrl);
    final connectivity = FakeConnectivityService();
    final annasPhone = ProviderContainer(
      overrides: [
        shoppingRepositoryProvider.overrideWithValue(anna.shopping),
        userRepositoryProvider.overrideWithValue(anna.users),
        pendingShoppingItemsProvider.overrideWithValue(
          FakePendingShoppingItems(),
        ),
        shoppingCheckQueueProvider.overrideWithValue(queue),
        connectivityServiceProvider.overrideWithValue(connectivity),
      ],
    );
    try {
      annasPhone.listen(shoppingListProvider, (_, _) {});
      await annasPhone.read(shoppingListProvider.future);
      final list = annasPhone.read(shoppingListProvider.notifier);

      connectivity.isOnline = false;
      expect(
        await list.setChecked([kept.id, deleted.id], checked: true),
        isNull,
      );
      expect((await queue.read()).keys, unorderedEquals([kept.id, deleted.id]));
      Future<ShoppingEntry?> asBenSees(int id) async {
        for (final entry in (await ben.shopping.fetch()).entries) {
          if (entry.id == id) return entry;
        }
        return null;
      }

      expect((await asBenSees(kept.id))!.checked, isFalse);
      // Ben deletes one of them meanwhile.
      await ben.shopping.deleteEntries([deleted]);

      connectivity.isOnline = true;
      for (var i = 0; i < 50 && (await queue.read()).isNotEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }

      expect(await queue.read(), isEmpty);
      expect((await asBenSees(kept.id))!.checked, isTrue);
      expect(await asBenSees(deleted.id), isNull);
      expect(
        annasPhone.read(shoppingListProvider).requireValue.pendingIds,
        isEmpty,
      );
    } finally {
      annasPhone.dispose();
      await db.close();
      await ben.shopping.deleteEntries([kept, deleted]);
    }
  });

  // Here for the same reason as the tests above.
  test('items added offline are sent once back online, also after a lost '
      'answer', () async {
    final db = CacheDatabase(NativeDatabase.memory());
    final stored = PendingShoppingItemCache(db, server: tandoor.baseUrl);
    final connectivity = FakeConnectivityService(isOnline: false);
    final lossy = _LossyShopping(anna.shopping);
    final before = {
      for (final e in (await anna.shopping.fetch()).entries) e.id,
    };
    final annasPhone = ProviderContainer(
      overrides: [
        shoppingRepositoryProvider.overrideWithValue(lossy),
        foodRepositoryProvider.overrideWithValue(anna.foods),
        unitRepositoryProvider.overrideWithValue(anna.units),
        userRepositoryProvider.overrideWithValue(anna.users),
        localStoreProvider.overrideWithValue(
          InMemoryLocalStore()..write('settings.language', 'de'),
        ),
        pendingShoppingItemsProvider.overrideWithValue(stored),
        shoppingCheckQueueProvider.overrideWithValue(FakeShoppingCheckQueue()),
        connectivityServiceProvider.overrideWithValue(connectivity),
      ],
    );
    final newFood = 'Yumdoor Offline ${DateTime.now().microsecondsSinceEpoch}';
    Future<List<ShoppingEntry>> sent() async => [
      for (final e in (await ben.shopping.fetch()).entries)
        if (!before.contains(e.id) &&
            (e.food.name == newFood ||
                (e.food.name == 'Mozzarella' && e.note == 'Probe')))
          e,
    ];
    try {
      annasPhone
        ..listen(shoppingListProvider, (_, _) {})
        ..listen(pendingItemsProvider, (_, _) {});
      await annasPhone.read(shoppingListProvider.future);
      final items = annasPhone.read(pendingItemsProvider.notifier);
      expect(await items.add('3 Mozzarella, Probe'), isA<ItemKept>());
      expect(await items.add('2 $newFood'), isA<ItemKept>());
      items.setChecked(
        annasPhone.read(pendingItemsProvider).last.item.id,
        checked: true,
      );
      expect(await sent(), isEmpty);

      // The first entry is created, but the phone doesn't hear of it.
      lossy.lost = 1;
      connectivity.isOnline = true;
      for (var i = 0; i < 100 && lossy.lost > 0; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      await items.send();
      for (var i = 0; i < 100 && await items.hasPending(); i++) {
        await items.send();
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }

      expect(await stored.read(), isEmpty);
      final entries = await sent();
      expect(entries, hasLength(2));
      final noted = entries.singleWhere((e) => e.food.name == 'Mozzarella');
      expect((noted.amount, noted.note, noted.checked), (3.0, 'Probe', false));
      final created = entries.singleWhere((e) => e.food.name == newFood);
      expect((created.amount, created.checked), (2.0, true));
    } finally {
      annasPhone.dispose();
      await anna.shopping.deleteEntries(await sent());
      await db.close();
    }
  });

  test('adds, changes and removes the note of an item', () async {
    final foods = await anna.foods.autocomplete('Mozzarella');
    final food = foods.firstWhere((f) => f.name == 'Mozzarella');
    final items = ShoppingItems(anna.foods, groupNames: [_groupText.name]);
    final wanted = await items.itemFor(
      'Mozzarella, groß',
      groupText: _groupText,
    );
    expect((wanted!.food.id, wanted.note), (food.id, 'groß'));

    var item = await anna.shopping.addItem(food.id, 2, note: wanted.note);
    Future<void> setNote(TandoorRepositories by, String note) async {
      [item] = await by.shopping.editEntries([
        ShoppingEntryEdit(
          entry: item,
          foodId: food.id,
          unit: item.unit,
          amount: item.amount,
          note: note,
        ),
      ]);
      expect((item.food.id, item.note, item.source), (food.id, note, null));
      for (final reader in [anna, ben]) {
        final list = await reader.shopping.fetch();
        expect(list.entries.singleWhere((e) => e.id == item.id), item);
      }
    }

    try {
      expect((item.note, item.source), ('groß', null));
      // Ben can't rename what Anna created, but changes the note all the same.
      await setNote(ben, 'klein');
      await setNote(anna, 'x' * maxItemNoteLength);
      await setNote(ben, '');
      final after = await anna.foods.autocomplete('Mozzarella');
      expect(after.map((f) => f.name), foods.map((f) => f.name));
    } finally {
      await anna.shopping.deleteEntries([item]);
    }
  });

  test('an ingredient with a note keeps its plan, rescaled with it', () async {
    final recipe = await salad();
    final types = await anna.mealTypes.list();
    final plan = await anna.mealPlans.create(
      NewMealPlan(
        day: CalendarDay(2027, 2, 3),
        mealType: types.first,
        recipeId: recipe.id,
        servings: 2,
      ),
    );
    Future<List<ShoppingEntry>> entries() async => [
      for (final entry in (await ben.shopping.fetch()).entries)
        if (entry.source?.mealPlan?.id == plan.id) entry,
    ];
    try {
      await anna.shopping.addRecipe(recipe, 2, mealPlanId: plan.id);
      final before = await entries();
      // Ben's note: a recipe on the list Anna can't change; and one by Anna.
      for (final (by, entry, note) in [
        (ben, before[0], 'reif'),
        (anna, before[1], 'bio'),
      ]) {
        final [noted] = await by.shopping.editEntries([
          ShoppingEntryEdit(
            entry: entry,
            foodId: entry.food.id,
            unit: entry.unit,
            amount: entry.amount,
            note: note,
          ),
        ]);
        expect(noted.note, note);
        expect(noted.source?.recipeId, recipe.id);
        expect(noted.source?.mealPlan?.id, plan.id);
      }

      await anna.mealPlans.update(plan.id, MealPlanChanges(servings: 4));

      final after = await entries();
      expect(after, hasLength(before.length));
      for (final entry in after) {
        final old = before.singleWhere((e) => e.id == entry.id);
        expect(entry.amount, closeTo(old.amount * 2, 1e-3));
        expect(entry.source?.servings, 4);
      }
      expect({for (final entry in after) entry.note}, {'', 'reif', 'bio'});

      await anna.shopping.deleteEntries(after);
      expect(await entries(), isEmpty);
    } finally {
      await anna.mealPlans.delete(plan.id);
    }
  });

  // Here for the same reason as the tests above.
  test('edits food, unit and amount of an item', () async {
    final recipe = await salad();
    final mozzarella = recipe.steps
        .expand((s) => s.ingredients)
        .singleWhere((i) => i.food?.name == 'Mozzarella')
        .food!;
    final units = await anna.units.autocomplete('', limit: 200);
    final unit = units.first;
    var item = await ben.shopping.addItem(mozzarella.id, 2);
    final category = item.food.category;
    expect(category, isNotNull);
    expect(mozzarella.category, category);
    final dio = createTandoorDio(tandoor.baseUrl, token: tandoor.token('anna'));
    final name = 'Yumdoor Testkäse ${DateTime.now().microsecondsSinceEpoch}';

    Future<List<ShoppingEntry>> edit({
      int? foodId,
      Unit? unit,
      double? amount,
    }) => anna.shopping.editEntries([
      ShoppingEntryEdit(
        entry: item,
        foodId: foodId ?? item.food.id,
        unit: unit,
        amount: amount ?? item.amount,
      ),
    ]);
    Future<ShoppingEntry> listed() async => (await ben.shopping.fetch()).entries
        .singleWhere((e) => e.id == item.id);

    int? created;
    try {
      // A new food in the category of the old one, by name.
      final food = await anna.foods.create(name, category: category!.name);
      created = food.id;
      expect(food.category, category);

      [item] = await edit(foodId: food.id, unit: unit, amount: 1.25);
      expect(item.food.name, name);
      expect(item.food.category, category);
      expect(item.unit, unit);
      expect(item.amount, 1.25);
      expect(item.checked, isFalse);
      expect(await listed(), item);

      // Without a unit and amount; the food stays.
      [item] = await edit(amount: 0);
      expect(item.unit, isNull);
      expect(item.amount, 0);
      expect(item.food.id, food.id);
      expect(await listed(), item);

      [item] = await edit(foodId: mozzarella.id);
      expect(item.food.name, 'Mozzarella');
      // Foods and units keep their names, so the recipe is as it was.
      // Other test files create units of their own at the same time.
      Iterable<Unit> seeded(List<Unit> units) =>
          units.where((unit) => !unit.name.startsWith('Yumdoor-Test'));
      expect(
        seeded(await anna.units.autocomplete('', limit: 200)),
        seeded(units),
      );
      final again = await anna.recipes.fetchRecipe(
        recipe.id,
        allowCached: false,
      );
      expect(again.steps, recipe.steps);

      // Ben ticks it off; Anna's list doesn't know yet. It stays checked.
      await ben.shopping.setChecked({item.id}, checked: true);
      expect(await edit(amount: 5), isEmpty);
      final now = await listed();
      expect(now.checked, isTrue);
      expect(now.amount, 0);
    } finally {
      await ben.shopping.deleteEntries([item]);
      if (created != null) await dio.delete<void>('/api/food/$created/');
      dio.close();
    }
  });

  test("sets, changes and clears a food's category; creates one", () async {
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final food = await anna.foods.create('Yumdoor Kategorietest $stamp');
    final dio = createTandoorDio(tandoor.baseUrl, token: tandoor.token('anna'));
    ShoppingEntry? item;
    SupermarketCategory? created;

    Future<SupermarketCategory?> listed() async => (await anna.shopping.fetch())
        .entries
        .singleWhere((e) => e.id == item!.id)
        .food
        .category;

    try {
      await anna.foods.setOnHand(food.id, onHand: true);
      item = await ben.shopping.addItem(food.id, 1);
      expect(item.food.category, isNull);
      final categories = await anna.shopping.categories();
      expect([
        for (final c in categories) c.name,
      ], containsAll(['Trockenwaren', 'Obst & Gemüse']));
      expect(categories, [...categories]..sort(compareCategories));
      final [first, second, ...] = categories;

      await anna.shopping.setFoodCategory(food.id, first);
      expect(await listed(), first);
      await anna.shopping.setFoodCategory(food.id, second);
      expect(await listed(), second);
      await anna.shopping.setFoodCategory(food.id, null);
      expect(await listed(), isNull);
      // Only the category changed: the food keeps its name and on-hand flag,
      // and the categories theirs.
      final again = await anna.foods.fetchFood(food.id);
      expect(again.name, food.name);
      expect(again.onHand, isTrue);
      expect(await anna.shopping.categories(), categories);

      // Got or created by name, ignoring case.
      created = await anna.shopping.createCategory(
        ' Yumdoor Testregal $stamp ',
      );
      expect(created.name, 'Yumdoor Testregal $stamp');
      expect(
        await anna.shopping.createCategory('yumdoor testregal $stamp'),
        created,
      );
      expect(await anna.shopping.categories(), contains(created));
      await ben.shopping.setFoodCategory(food.id, created);
      expect(await listed(), created);
    } finally {
      if (item != null) await ben.shopping.deleteEntries([item]);
      await dio.delete<void>('/api/food/${food.id}/');
      if (created != null) {
        await dio.delete<void>('/api/supermarket-category/${created.id}/');
      }
      dio.close();
    }
  });

  // Here for the same reason as the tests above: they add items by hand.
  group('shopping items group', () {
    // The seed creates no group: one these tests create goes again, so the
    // seeded space stays as the seed made it.
    int? groupBefore;
    setUpAll(() async {
      final repositories = TandoorRepositories(
        TandoorConnection(tandoor.baseUrl, tandoor.token('anna')),
      );
      groupBefore = (await ShoppingItems(
        repositories.foods,
        groupNames: [_groupText.name],
      ).findGroup())?.id;
      repositories.close();
    });
    tearDownAll(() async {
      if (groupBefore != null) return;
      final repositories = TandoorRepositories(
        TandoorConnection(tandoor.baseUrl, tandoor.token('anna')),
      );
      final dio = createTandoorDio(
        tandoor.baseUrl,
        token: tandoor.token('anna'),
      );
      try {
        final group = await ShoppingItems(
          repositories.foods,
          groupNames: [_groupText.name],
        ).findGroup();
        if (group != null) await dio.delete<void>('/api/food/${group.id}/');
      } finally {
        dio.close();
        repositories.close();
      }
    });

    test('a non-food item goes into the shopping items group, once', () async {
      final name = 'Yumdoor Oropax ${DateTime.now().microsecondsSinceEpoch}';
      final dio = createTandoorDio(
        tandoor.baseUrl,
        token: tandoor.token('anna'),
      );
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
  });
}

/// Whether [plan] is on the shopping list, as the meal plan list says.
Future<bool> onShoppingList(TandoorRepositories as, MealPlan plan) async {
  final plans = await as.mealPlans.list(plan.fromDay, plan.toDay);
  return plans.plans.singleWhere((p) => p.id == plan.id).onShoppingList;
}
