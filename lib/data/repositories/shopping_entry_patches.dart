import 'package:dio/dio.dart';

/// PATCHes of shopping list entries that keep the on-hand flags of foods.
///
/// `checked` goes along, as every entry PATCH needs it, and still such a PATCH
/// clears the on-hand flag of the food an open entry had when the user's
/// `shopping_add_onhand` is on (docs/TANDOOR_API.md#on-hand-foods). So flags
/// that were set ([noteFood]) are set again ([restoreOnHand]).
class ShoppingEntryPatches {
  ShoppingEntryPatches(this._dio);

  final Dio _dio;
  final _read = <int>{};
  final _onHand = <int>{};

  /// Remembers whether anyone in the household has the food [id] on hand.
  /// Call it before the first PATCH of an entry that has the food or gets it.
  Future<void> noteFood(int id) async {
    if (!_read.add(id)) return;
    final response = await _dio.get<Object?>('/api/food/$id/');
    if (response.data case {'food_onhand': true}) _onHand.add(id);
  }

  /// Changes the entry [id], which is [checked] or open and stays that way, and
  /// returns it as Tandoor sends it.
  Future<Object?> patch(
    int id,
    Map<String, Object?> changes, {
    bool checked = false,
  }) async => (await _dio.patch<Object?>(
    '/api/shopping-list-entry/$id/',
    // Without it, a checked entry would be open again.
    data: {...changes, 'checked': checked},
  )).data;

  /// Sets the flags again. Best effort: the change is what was asked for.
  Future<void> restoreOnHand() async {
    for (final id in _onHand) {
      try {
        await _dio.patch<Object?>(
          '/api/food/$id/',
          data: {'food_onhand': true},
        );
      } on Object {
        // The food is no longer marked as on hand.
      }
    }
  }
}

/// Creates a `ShoppingListRecipe` without entries and returns its id.
///
/// [note] is its name: Tandoor has no note on an entry, so Yumdoor keeps it
/// there (docs/TANDOOR_API.md#shopping-list).
Future<int> createListRecipe(
  Dio dio, {
  String note = '',
  int? recipeId,
  int? mealPlanId,
  double servings = 1,
}) async {
  final created = await dio.post<Object?>(
    '/api/shopping-list-recipe/',
    data: {
      if (note.isNotEmpty) 'name': note,
      'recipe': recipeId,
      // Tandoor 2.7.12 answers an explicit `null` with a 500.
      'mealplan': ?mealPlanId,
      'servings': servings,
    },
  );
  return switch (created.data) {
    {'id': final int id} => id,
    _ => throw const FormatException('Shopping list recipe without id'),
  };
}
