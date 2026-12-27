import 'dart:async';

import '../../core/cancellation.dart';
import '../../core/failures.dart';
import '../models/diet.dart';
import '../models/food.dart';
import '../models/result_page.dart';
import '../repositories/food_repository.dart';
import 'food_note.dart';

/// What marks the shopping items group: it is in the group food's
/// description, which may say more around it. Fixed, so every device and
/// language finds the same group (docs/TANDOOR_API.md#shopping-items).
const shoppingItemsMarker = '[yumdoor:shopping-items]';

/// How deep [ShoppingItems.isShoppingItem] looks up the food tree for the
/// group.
const _maxDepth = 16;

/// How many more foods [IngredientFoods.autocomplete] asks for than it
/// returns, so leaving out shopping items still fills the list.
const _extraSuggestions = 5;

/// The name and description of the shopping items group if it has to be
/// created, in the app's language: [name], or [takenName] if a food has that
/// name already. The description gets the [shoppingItemsMarker].
typedef ShoppingItemsGroupText = ({
  String name,
  String takenName,
  String description,
});

/// The food and the note of an item on the shopping list, with a note that
/// fits ([maxItemNoteLength]).
typedef ShoppingItemFood = ({Food food, String note});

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

  /// Whether a shopping item is in a recipe after all, by id, for the ones
  /// [withoutShoppingItems] checked.
  final _shoppingItemInRecipes = <int, Future<bool>>{};

  /// Whether [food] is the shopping items group or below it. Looks up its
  /// parents (once per session each); if one can't be read, it counts as no
  /// shopping item, and is looked up again next time.
  Future<bool> isShoppingItem(Food food) async {
    if (isGroup(food)) return true;
    try {
      return await _isInGroup(food.parentId, _maxDepth);
    } on Failure {
      return false;
    }
  }

  /// Throws the [Failure] of any parent read; a failed lookup isn't kept.
  Future<bool> _isInGroup(int? parentId, int depth) {
    if (parentId == null || depth == 0) return Future.value(false);
    if (_group?.id == parentId) return Future.value(true);
    if (_inGroup[parentId] case final known?) return known;
    final lookup = () async {
      final parent = await _foods.fetchFood(parentId);
      return isGroup(parent) || await _isInGroup(parent.parentId, depth - 1);
    }();
    _inGroup[parentId] = lookup;
    unawaited(
      lookup.then(
        (_) {},
        onError: (Object _) {
          if (identical(_inGroup[parentId], lookup)) _inGroup.remove(parentId);
        },
      ),
    );
    return lookup;
  }

  /// After [foodId] moved to [inGroup] or out: what was cached for the foods
  /// below it may be wrong now.
  void _moved(int foodId, {required bool inGroup}) {
    _inGroup
      ..clear()
      ..[foodId] = Future.value(inGroup);
    _shoppingItemInRecipes.clear();
  }

  /// [foods] without the shopping items group and its children, in order.
  /// A shopping item that a recipe has by now (typed into a recipe as a
  /// line, which Tandoor matches by name) stays: it is an ingredient, too.
  Future<List<Food>> withoutShoppingItems(Iterable<Food> foods) async {
    final list = foods.toList();
    Future<bool> hide(Food food) async {
      if (isGroup(food)) return true;
      if (!await isShoppingItem(food)) return false;
      final lookup = _shoppingItemInRecipes[food.id] ??= _foods.isInRecipes(
        food.id,
      );
      try {
        return !await lookup;
      } on Failure {
        if (identical(_shoppingItemInRecipes[food.id], lookup)) {
          _shoppingItemInRecipes.remove(food.id);
        }
        return true;
      }
    }

    final hidden = await Future.wait(list.map(hide));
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
  /// group, it gets the other name of [text].
  Future<Food> group(ShoppingItemsGroupText text) {
    if (_group case final group?) return Future.value(group);
    return _ensuring ??= _ensure(text).whenComplete(() => _ensuring = null);
  }

  Future<Food> _ensure(ShoppingItemsGroupText text) async {
    if (await findGroup() case final found?) return found;
    final description = '${text.description}\n\n$shoppingItemsMarker';
    for (final name in [text.name, text.takenName]) {
      final food = await _foods.create(name, description: description);
      if (isGroup(food) && food.parentId == null) return _group = food;
    }
    throw ServerFailure(
      cause: StateError('No name left for the shopping items group'),
    );
  }

  /// What [text], a name with an optional note ("Zucchini, groß"), is on the
  /// shopping list: the food "Zucchini" with the note "groß", so a note never
  /// makes a food of its own. That is a food or shopping item of the name
  /// (ignoring case) if the space has one, else a new shopping item.
  ///
  /// An ingredient may have a comma in its name ("Kreuzkümmel, gemahlen") and
  /// is taken as it is. A shopping item isn't: it is left from when the note
  /// was kept in the name.
  ///
  /// [known] are foods that needn't be looked up by name, such as the one the
  /// item has now. Returns `null`, creating nothing, if the note is too long.
  Future<ShoppingItemFood?> itemFor(
    String text, {
    required ShoppingItemsGroupText groupText,
    String? category,
    List<Food> known = const [],
  }) async {
    Future<Food?> named(String name) async =>
        known.where((food) => _isNamed(food, name)).firstOrNull ??
        await _existing(name);

    final splits = noteSplits(text);
    final base = splits.removeLast();
    for (final split in splits) {
      if (split.note.runes.length > maxItemNoteLength) continue;
      final food = await named(split.name);
      if (food != null && !await _isShoppingItem(food.id)) {
        return (food: food, note: split.note);
      }
    }
    if (base.note.runes.length > maxItemNoteLength) return null;
    return (
      food:
          await named(base.name) ??
          await _create(base.name, groupText: groupText, category: category),
      note: base.note,
    );
  }

  /// [foods] to suggest for the shopping list: in place of a shopping item
  /// left from when notes were kept in the name ("Zucchini, groß"), the food
  /// it is about, if there is one. Each food comes once.
  Future<List<Food>> withoutNotes(Iterable<Food> foods) async {
    final list = foods.toList();
    Future<Food> resolve(Food food) async {
      final (:name, :note) = splitFoodNote(food.name);
      if (note.isEmpty || !await isShoppingItem(food)) return food;
      try {
        return list.where((other) => _isNamed(other, name)).firstOrNull ??
            await _existing(name) ??
            food;
      } on Failure {
        return food;
      }
    }

    final ids = <int>{};
    return [
      for (final food in await Future.wait(list.map(resolve)))
        if (ids.add(food.id)) food,
    ];
  }

  static bool _isNamed(Food food, String name) {
    final wanted = name.trim().toLowerCase();
    return food.name.toLowerCase() == wanted ||
        food.pluralName?.toLowerCase() == wanted;
  }

  /// The food or shopping item called [name] (ignoring case), if the space
  /// has one. Tandoor searches names, not plurals.
  Future<Food?> _existing(String name) async => (await _foods.autocomplete(
    name,
    limit: 25,
  )).where((food) => _isNamed(food, name)).firstOrNull;

  /// Creates a food called [name] in the shopping items group (created with
  /// [groupText] if needed), in the supermarket category called [category] if
  /// given. Or finds it by its plural, which [_existing] doesn't.
  ///
  /// A new food is created at the top first and then moved into the group,
  /// as Tandoor can't create it there. If that fails, it stays at the top.
  /// Tandoor doesn't say whether it created the food, and its name search
  /// may miss one (fuzzy, accents, more matches than asked for), so a food
  /// some recipe has stays where it is.
  Future<Food> _create(
    String name, {
    required ShoppingItemsGroupText groupText,
    String? category,
  }) async {
    final wanted = name.trim().toLowerCase();
    final food = await _foods.create(name, category: category);
    // Another name: Tandoor found a food by its plural, which isn't new.
    if (food.name.toLowerCase() != wanted || food.parentId != null) {
      return food;
    }
    if (isGroup(food)) return food;
    try {
      if (await _foods.isInRecipes(food.id)) return food;
      final group = await _moveIntoGroup(food.id, groupText);
      return food.copyWith(parentId: group.id);
    } on Failure {
      // The item still goes on the list, as a food at the top.
      return food;
    }
  }

  /// Moves [foodId] into the group and returns the group. A group deleted
  /// in Tandoor since it was found is looked up or created anew.
  Future<Food> _moveIntoGroup(
    int foodId,
    ShoppingItemsGroupText groupText,
  ) async {
    var group = await this.group(groupText);
    if (group.id == foodId) return group;
    try {
      await _foods.move(foodId, parentId: group.id);
    } on NotFoundFailure {
      if (_group?.id != group.id) rethrow;
      // The food may be the one that is gone; then the group stays.
      if (await _exists(group.id)) rethrow;
      _group = null;
      final again = await this.group(groupText);
      if (again.id == group.id || again.id == foodId) rethrow;
      await _foods.move(foodId, parentId: again.id);
      group = again;
    }
    _moved(foodId, inGroup: true);
    return group;
  }

  Future<bool> _exists(int foodId) async {
    try {
      await _foods.fetchFood(foodId);
      return true;
    } on NotFoundFailure {
      return false;
    }
  }

  /// Like [isShoppingItem], but strict: a parent that can't be read fails,
  /// rather than making a shopping item look like none.
  Future<bool> _isShoppingItem(int foodId) async {
    final food = await _foods.fetchFood(foodId);
    return isGroup(food) || await _isInGroup(food.parentId, _maxDepth);
  }

  /// What the food [foodId] is: a shopping item, in recipes, or neither.
  Future<ShoppingFoodKind> kindOf(int foodId) async {
    if (await _isShoppingItem(foodId)) return ShoppingFoodKind.shoppingItem;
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
    await _moveIntoGroup(foodId, groupText);
    return kind;
  }

  /// [food] as an ingredient: a food of the shopping items group picked for
  /// a recipe is moved to the top of the food tree, so it shows up as an
  /// ingredient again. Others are returned as they are.
  /// If moving fails, the food is returned as it is: it can go into the
  /// recipe all the same.
  Future<Food> asIngredient(Food food) async {
    if (isGroup(food) || !await isShoppingItem(food)) return food;
    try {
      await _foods.move(food.id, parentId: null);
    } on Failure {
      return food;
    }
    _moved(food.id, inGroup: false);
    return food.copyWith(parentId: null);
  }
}

/// The foods of a space as ingredients: [autocomplete] and [list] leave
/// out the shopping items group and its children, and a food [create] finds in the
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
  }) async {
    // A few more, as some may be left out.
    final found = await _foods.autocomplete(
      query,
      limit: limit + _extraSuggestions,
      cancel: cancel,
    );
    if (cancel?.isCancelled ?? false) throw const CancelledFailure();
    return (await _items.withoutShoppingItems(found)).take(limit).toList();
  }

  /// A page can have fewer foods than asked for, or none, as shopping items
  /// are left out.
  @override
  Future<ResultPage<Food>> list(
    String query, {
    required int page,
    int pageSize = 50,
    CancelSignal? cancel,
  }) async {
    final found = await _foods.list(
      query,
      page: page,
      pageSize: pageSize,
      cancel: cancel,
    );
    if (cancel?.isCancelled ?? false) throw const CancelledFailure();
    return found.copyWith(
      items: await _items.withoutShoppingItems(found.items),
    );
  }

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

  @override
  Future<Map<int, int>> usage() => _foods.usage();

  @override
  Future<Food> setDiet(int foodId, Diet? diet) => _foods.setDiet(foodId, diet);
}
