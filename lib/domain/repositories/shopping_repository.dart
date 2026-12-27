import '../../core/failures.dart';
import '../models/meal_plan.dart';
import '../models/recipe.dart';
import '../models/shopping.dart';
import '../services/recipe_shopping.dart';
import '../services/shopping_edit.dart';
import '../services/shopping_list_groups.dart';

/// The shopping list of the current user's household. Methods throw a
/// [Failure].
abstract interface class ShoppingRepository {
  /// Reads the shopping list: entries of the current user and everyone in
  /// their household.
  ///
  /// With [updatedAfter] (a previous [ShoppingListSnapshot.syncedAt]), only
  /// the entries created, changed, checked or unchecked since then, by
  /// anyone in the household. Deleted entries are not reported, so read the
  /// whole list now and then.
  ///
  /// When the server can't be reached, a full read may answer with the list
  /// as last read, from the offline cache ([ShoppingListSnapshot.cachedAt]);
  /// an incremental read fails.
  Future<ShoppingListSnapshot> fetch({DateTime? updatedAfter});

  /// Checks off ([checked] `true`) or unchecks the entries with [ids].
  /// Ids the household doesn't have are ignored.
  Future<void> setChecked(Set<int> ids, {required bool checked});

  /// The supermarkets of the space with their category order.
  Future<List<Supermarket>> supermarkets();

  /// The supermarket categories of the space, by name
  /// ([compareCategories]).
  Future<List<SupermarketCategory>> categories();

  /// Gets or creates the supermarket category called [name] (trimmed);
  /// one whose name matches ignoring case is returned as it is. Fails with
  /// an [ArgumentError] if [name] is blank.
  Future<SupermarketCategory> createCategory(String name);

  /// Puts the food [foodId] into [category], or into none if that is
  /// `null`, for the whole space: every entry of the food, now and later,
  /// is grouped there. The food keeps everything else, its on-hand flag
  /// included. Throws [NotFoundFailure] if the food doesn't exist.
  Future<void> setFoodCategory(int foodId, SupermarketCategory? category);

  /// Puts the ingredients of [recipe] for [servings] on the list, as
  /// [buildRecipeShopping] picks them ([ingredientIds] if the user chose),
  /// linked to the meal plan [mealPlanId]
  /// if given. The plan is then [MealPlan.onShoppingList].
  ///
  /// Returns what was added and how many ingredients were on hand. When
  /// there is nothing to add ([RecipeShopping.isEmpty]), nothing is created
  /// and the plan is not marked. If adding fails, the recipe is taken off the
  /// list again where the server can be reached, so a retry doesn't add it
  /// twice; read the list again before retrying. Where it can't, a retry with
  /// the same [attempt] object takes it off first; without one, entries that
  /// did arrive are never touched.
  ///
  /// For a meal plan, pass its servings: Tandoor rescales the entries to
  /// them whenever the plan is saved. Skip plans that are
  /// [MealPlan.onShoppingList]; adding one again adds its ingredients twice.
  /// Rarely (a failed add whose cleanup failed, too) a plan is marked
  /// without entries on the list; adding it again is fine then.
  /// The on-hand flags come from [recipe], so pass a freshly read one.
  Future<RecipeShopping> addRecipe(
    Recipe recipe,
    double servings, {
    int? mealPlanId,
    Set<int>? ingredientIds,
    Object? attempt,
  });

  /// Adds [amount] (0 for none) of the food [foodId] in [unitId] (`null` for
  /// none) by hand, without a recipe, with [note] (at most
  /// `maxItemNoteLength` characters).
  Future<ShoppingEntry> addItem(
    int foodId,
    double amount, {
    int? unitId,
    String note = '',
  });

  /// Changes the food, unit, amount and note of entries for the whole
  /// household, each as its [ShoppingEntryEdit] says, and returns the ones that are now
  /// as wanted. Entries that were checked off or on meanwhile, or are gone, are
  /// left alone, and missing from the result; a checked one stays checked, with its completion time. The foods themselves keep their
  /// names and on-hand flags, so recipes don't change. An entry keeps its link
  /// to a recipe and meal plan. If one fails, the ones changed so far are changed back where the server can be reached.
  Future<List<ShoppingEntry>> editEntries(Iterable<ShoppingEntryEdit> edits);

  /// Deletes [entries]; ones already gone are ignored. A meal plan left
  /// without entries on the list is no longer [MealPlan.onShoppingList], so
  /// it can be added again.
  Future<void> deleteEntries(Iterable<ShoppingEntry> entries);
}
