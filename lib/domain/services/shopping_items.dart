import 'dart:async';

import '../../core/cancellation.dart';
import '../../core/failures.dart';
import '../models/food.dart';
import '../models/result_page.dart';
import '../repositories/food_repository.dart';

/// What marks the shopping items group: it is in the group food's
/// description, which may say more around it. Fixed, so every device and
/// language finds the same group (docs/TANDOOR_API.md#shopping-items).
const shoppingItemsMarker = '[yumdoor:shopping-items]';

/// How deep [ShoppingItems.isShoppingItem] looks up the food tree for the
/// group.
const _maxDepth = 16;

/// The name and description of the shopping items group if it has to be
/// created, in the app's language. The description gets the
/// [shoppingItemsMarker].
typedef ShoppingItemsGroupText = ({String name, String description});

/// What a food on the shopping list is to Yumdoor.
enum ShoppingFoodKind {
  /// In the shopping items group, or the group itself.
  shoppingItem,

  /// An ingredient of a recipe the user can see (or one of its children is).
  inRecipes,

  /// Neither: it can be moved into the shopping items group.
  unused,
}

/// Things on the shopping list that aren't food ("Oropax").
///
/// Tandoor keeps an entry's name only in its food, so such an item needs a
/// food, too. Yumdoor puts those foods under one parent food, the shopping
/// items group, recognized by the [shoppingItemsMarker] in its description
/// (not by its name, which is in the language of the device that created
/// it). The group and its children are left out wherever Yumdoor offers
/// ingredients ([withoutShoppingItems]).
///
/// Keeps what it learns about the food tree for its lifetime: create one per
/// session.
class ShoppingItems {
  ShoppingItems(this._foods, {this.groupNames = const []});

  final FoodRepository _foods;

  /// Names the group likely has (the app's languages); looking them up comes
  /// before reading every food at the top of the tree.
  final List<String> groupNames;

  /// The group, once found or created.
  Food? _group;

  /// A running [group] call, which later calls join, so one device doesn't
  /// create the group twice.
  Future<Food>? _ensuring;

  /// Whether a food is the group or in it, by id, for the parents looked up.
  final _inGroup = <int, Future<bool>>{};

  /// Whether [food] is the shopping items group.
  static bool isGroup(Food food) =>
      food.description.contains(shoppingItemsMarker);

  /// Whether [food] is the shopping items group or below it. Looks up its
  /// parents (once per session each); a parent that can't be read counts as
  /// no group.
  Future<bool> isShoppingItem(Food food) async {
    if (isGroup(food)) return true;
    return _isInGroup(food.parentId, _maxDepth);
  }

  Future<bool> _isInGroup(int? parentId, int depth) async {
    if (parentId == null || depth == 0) return false;
    final group = _group;
    if (group != null && group.id == parentId) return true;
    final known = _inGroup[parentId];
    if (known != null) return known;
    final lookup = () async {
      final parent = await _foods.fetchFood(parentId);
      return isGroup(parent) || await _isInGroup(parent.parentId, depth - 1);
    }();
    _inGroup[parentId] = lookup;
    try {
      return await lookup;
    } on Failure {
      // Asked again next time; meanwhile it isn't hidden.
      if (identical(_inGroup[parentId], lookup)) _inGroup.remove(parentId);
      return false;
    }
  }

  /// [foods] without the shopping items group and its children, in order.
  Future<List<Food>> withoutShoppingItems(Iterable<Food> foods) async {
    final list = foods.toList();
    final hidden = await Future.wait(list.map(isShoppingItem));
    return [
      for (var i = 0; i < list.length; i++)
        if (!hidden[i]) list[i],
    ];
  }

  /// Reads the shopping items group from the server; `null` if the space has
  /// none. If there are several (two devices created one at the same time,
  /// in different languages), the oldest.
  Future<Food?> findGroup() async {
    Food? oldest(Iterable<Food> foods) {
      Food? found;
      for (final food in foods) {
        if (food.parentId != null || !isGroup(food)) continue;
        if (found == null || food.id < found.id) found = food;
      }
      return found;
    }

    final byName = <Food>[];
    for (final name in {...groupNames}) {
      byName.addAll(await _foods.autocomplete(name, limit: 10));
    }
    if (oldest(byName) case final found?) return _group = found;
    // Renamed in Tandoor: every food at the top of the tree.
    final roots = <Food>[];
    for (var page = 1; ; page++) {
      final result = await _foods.roots(page: page);
      roots.addAll(result.items);
      if (!result.hasMore) break;
    }
    final found = oldest(roots);
    if (found != null) _group = found;
    return found;
  }

  /// The shopping items group, created with [text] if the space has none.
  ///
  /// Reads the server again before creating it, even if an earlier read
  /// found none: another device may have created it meanwhile. Tandoor gets
  /// or creates foods by name, so two devices in the same language end up
  /// with the same group. If the name is taken by a food that isn't the
  /// group, the name gets " (Yumdoor)".
  Future<Food> group(ShoppingItemsGroupText text) {
    if (_group case final group?) return Future.value(group);
    return _ensuring ??= _ensure(text).whenComplete(() => _ensuring = null);
  }

  Future<Food> _ensure(ShoppingItemsGroupText text) async {
    if (await findGroup() case final found?) return found;
    final description = '${text.description}\n\n$shoppingItemsMarker';
    for (final name in [text.name, '${text.name} (Yumdoor)']) {
      final food = await _foods.create(name, description: description);
      if (isGroup(food) && food.parentId == null) return _group = food;
    }
    throw ServerFailure(
      cause: StateError('No name left for the shopping items group'),
    );
  }

  /// The food for an item called [name] on the shopping list, as "Artikel
  /// hinzufügen" and "Umbenennen" need it: a food or shopping item of that
  /// name (ignoring case) if the space has one, else a new food in the
  /// shopping items group (created with [groupText] if needed), in the
  /// supermarket category called [category] if given.
  ///
  /// A new food is created at the top first and then moved into the group,
  /// as Tandoor can't create it there. If that fails, it stays at the top.
  Future<Food> foodFor(
    String name, {
    required ShoppingItemsGroupText groupText,
    String? category,
  }) async {
    final wanted = name.trim().toLowerCase();
    bool named(Food food) =>
        food.name.toLowerCase() == wanted ||
        food.pluralName?.toLowerCase() == wanted;
    // Tandoor searches names, not plurals; creating finds those.
    final existing = (await _foods.autocomplete(name, limit: 25)).where(named);
    if (existing.firstOrNull case final food?) return food;
    final food = await _foods.create(name, category: category);
    // Another name: Tandoor found a food by its plural, which isn't new.
    if (food.name.toLowerCase() != wanted || food.parentId != null) {
      return food;
    }
    if (isGroup(food)) return food;
    final group = await this.group(groupText);
    if (group.id == food.id) return food;
    await _foods.move(food.id, parentId: group.id);
    _inGroup[food.id] = Future.value(true);
    return food.copyWith(parentId: group.id);
  }

  /// What the food [foodId] is: a shopping item, in recipes, or neither.
  Future<ShoppingFoodKind> kindOf(int foodId) async {
    final food = await _foods.fetchFood(foodId);
    if (await isShoppingItem(food)) return ShoppingFoodKind.shoppingItem;
    if (await _foods.isInRecipes(foodId)) return ShoppingFoodKind.inRecipes;
    return ShoppingFoodKind.unused;
  }

  /// Moves the food [foodId] into the shopping items group (created with
  /// [groupText] if needed), so it no longer shows up as an ingredient.
  /// Returns what it was: only an [ShoppingFoodKind.unused] food is moved,
  /// one in recipes stays an ingredient.
  Future<ShoppingFoodKind> moveToGroup(
    int foodId, {
    required ShoppingItemsGroupText groupText,
  }) async {
    final kind = await kindOf(foodId);
    if (kind != ShoppingFoodKind.unused) return kind;
    final group = await this.group(groupText);
    try {
      await _foods.move(foodId, parentId: group.id);
    } on NotFoundFailure {
      // The group may have been deleted in Tandoor: find or create it anew.
      if (_group?.id != group.id) rethrow;
      _group = null;
      final again = await this.group(groupText);
      if (again.id == group.id) rethrow;
      await _foods.move(foodId, parentId: again.id);
    }
    _inGroup[foodId] = Future.value(true);
    return kind;
  }

  /// [food] as an ingredient: a food of the shopping items group picked for
  /// a recipe is moved to the top of the food tree, so it shows up as an
  /// ingredient again. Others are returned as they are.
  Future<Food> asIngredient(Food food) async {
    if (isGroup(food) || !await isShoppingItem(food)) return food;
    await _foods.move(food.id, parentId: null);
    _inGroup[food.id] = Future.value(false);
    return food.copyWith(parentId: null);
  }
}

/// The foods of a space as ingredients: [autocomplete] leaves out the
/// shopping items group and its children, and a food [create] finds in the
/// group is moved out of it ([ShoppingItems.asIngredient]), as it now goes
/// into a recipe. For the recipe editor and the search; the shopping list
/// uses the [FoodRepository] itself.
class IngredientFoods implements FoodRepository {
  IngredientFoods(this._foods, this._items);

  final FoodRepository _foods;
  final ShoppingItems _items;

  @override
  Future<List<Food>> autocomplete(
    String query, {
    int limit = 10,
    CancelSignal? cancel,
  }) async => _items.withoutShoppingItems(
    await _foods.autocomplete(query, limit: limit, cancel: cancel),
  );

  @override
  Future<Food> fetchFood(int id) => _foods.fetchFood(id);

  @override
  Future<Food> create(
    String name, {
    String? description,
    String? category,
  }) async => _items.asIngredient(
    await _foods.create(name, description: description, category: category),
  );

  @override
  Future<ResultPage<Food>> roots({required int page, int pageSize = 200}) =>
      _foods.roots(page: page, pageSize: pageSize);

  @override
  Future<void> move(int foodId, {required int? parentId}) =>
      _foods.move(foodId, parentId: parentId);

  @override
  Future<bool> isInRecipes(int foodId) => _foods.isInRecipes(foodId);

  @override
  Future<Food> setOnHand(int foodId, {required bool onHand}) =>
      _foods.setOnHand(foodId, onHand: onHand);
}
