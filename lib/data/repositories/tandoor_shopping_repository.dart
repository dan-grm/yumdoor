import 'package:dio/dio.dart';
import 'package:tandoor_api/tandoor_api.dart' as api;

import '../../core/failures.dart';
import '../../domain/models/recipe.dart';
import '../../domain/models/shopping.dart';
import '../../domain/repositories/shopping_repository.dart';
import '../../domain/services/recipe_shopping.dart';
import '../../domain/services/shopping_edit.dart';
import '../../domain/services/shopping_list_groups.dart';
import '../api/api_failures.dart';
import '../mappers/mapping.dart';
import '../mappers/recipe_mapper.dart';
import '../mappers/shopping_mapper.dart';
import 'shopping_entry_patches.dart';

/// Entries and supermarkets per request page: `DefaultPagination.max_page_size`.
const _pageSize = 200;

/// How far [ShoppingListSnapshot.syncedAt] lies before the server's time of
/// the read. Tandoor stamps a response after running its query and
/// serializing up to [_pageSize] entries, which can take a while on a small
/// server; a change in between would otherwise be missed by the next
/// incremental read. Entries that come again are harmless.
const _syncMargin = Duration(minutes: 1);

/// How often [TandoorShoppingRepository.fetch] reads the list at most when
/// it changes while the pages are read.
const _attempts = 3;

/// How many entries [TandoorShoppingRepository.deleteEntries] deletes at
/// once, so a long list doesn't flood a small server.
const _parallelDeletes = 4;

/// Writes go through [Dio] directly: the generated `ShoppingListEntryBulk`
/// takes the ids as `JsonObject`s from a package the app doesn't depend on,
/// and the generated `ShoppingListEntry` sends its food and unit as nested
/// objects, which rename them (docs/TANDOOR_API.md#shopping-list).
class TandoorShoppingRepository implements ShoppingRepository {
  TandoorShoppingRepository(this._api, this._dio);

  final api.ApiApi _api;
  final Dio _dio;

  /// Tandoor returns at most [maxShoppingEntries] entries, the oldest
  /// (docs/TANDOOR_API.md#shopping-list); `count` is then exactly that.
  /// `updated_after` must carry a time zone, so it goes as UTC.
  ///
  /// Pages are offsets into the list ordered by id. If an entry is deleted
  /// (or a checked one ages out) between two pages, the later pages shift and
  /// an entry is skipped; a changed `count` shows that, and the read starts
  /// over. The last of [_attempts] reads is kept as it is. Not noticed: a
  /// delete and an add between two pages, or a delete in a list at the cap
  /// (its `count` stays 1000). Lists rarely have more than one page.
  ///
  /// A truncated incremental read keeps [updatedAfter] as `syncedAt`: the
  /// entries it left out are ordered by id, not by time, so moving on would
  /// lose them for good.
  @override
  Future<ShoppingListSnapshot> fetch({DateTime? updatedAfter}) =>
      guardRequest(() async {
        for (var attempt = 1; ; attempt++) {
          final snapshot = await _read(
            updatedAfter?.toUtc(),
            strict: attempt < _attempts,
          );
          if (snapshot == null) continue;
          if (snapshot.truncated && updatedAfter != null) {
            return snapshot.copyWith(syncedAt: updatedAfter.toUtc());
          }
          return snapshot;
        }
      });

  /// One read of every page; `null` if the list changed in between, unless
  /// not [strict].
  Future<ShoppingListSnapshot?> _read(
    DateTime? updatedAfter, {
    bool strict = true,
  }) async {
    final entries = <ShoppingEntry>[];
    DateTime? serverTime;
    int? count;
    for (var page = 1; ; page++) {
      final response = requireBody(
        (await _api.apiShoppingListEntryList(
          updatedAfter: updatedAfter,
          page: page,
          pageSize: _pageSize,
        )).data,
      );
      serverTime ??= response.timestamp;
      if (count != null && response.count != count && strict) return null;
      count ??= response.count;
      entries.addAll(response.results.map((dto) => dto.toDomain()));
      if (response.next == null || response.results.isEmpty) break;
    }
    return ShoppingListSnapshot(
      entries: entries,
      syncedAt:
          (serverTime ??
                  (throw const FormatException(
                    'Shopping list without timestamp',
                  )))
              .toUtc()
              .subtract(_syncMargin),
      truncated: count >= maxShoppingEntries,
    );
  }

  /// Through the bulk endpoint: a PATCH without `checked` can clear the
  /// food's on-hand flag (docs/TANDOOR_API.md#on-hand-foods).
  @override
  Future<void> setChecked(Set<int> ids, {required bool checked}) async {
    if (ids.isEmpty) return;
    await guardRequest(() async {
      await _keepOnHand();
      await _dio.post<Object?>(
        '/api/shopping-list-entry/bulk/',
        data: {'ids': ids.toList(), 'checked': checked},
      );
    });
  }

  /// Whether checking off is known to leave the on-hand flags alone.
  var _keepsOnHand = false;

  /// Turns the user's Tandoor preference `shopping_add_onhand` off if it is
  /// on: with it, checking an entry off sets its food on hand and unchecking
  /// clears that, but in Yumdoor the flag means "usually at home"
  /// (docs/TANDOOR_API.md#on-hand-foods). Once per session. A server that
  /// refuses it doesn't keep the user from checking off.
  Future<void> _keepOnHand() async {
    if (_keepsOnHand) return;
    try {
      final preference = requireBody((await _api.apiUserPreferenceList()).data)
          .firstOrNull;
      if (preference?.shoppingAddOnhand ?? false) {
        await _api.apiUserPreferencePartialUpdate(
          user: requireId(preference!.user?.id, 'User'),
          patchedUserPreference: api.PatchedUserPreference(
            (b) => b.shoppingAddOnhand = false,
          ),
        );
      }
      _keepsOnHand = true;
    } on DioException catch (error) {
      // Not reached: checking off wouldn't get there either.
      if (error.response == null) rethrow;
    }
  }

  @override
  Future<List<Supermarket>> supermarkets() => guardRequest(() async {
    final supermarkets = <Supermarket>[];
    for (var page = 1; ; page++) {
      final response = requireBody(
        (await _api.apiSupermarketList(page: page, pageSize: _pageSize)).data,
      );
      supermarkets.addAll(response.results.map((dto) => dto.toDomain()));
      if (response.next == null || response.results.isEmpty) break;
    }
    return supermarkets;
  });

  /// Sorted as the list sorts its sections ([compareCategories]): the
  /// server's order folds no umlauts.
  @override
  Future<List<SupermarketCategory>> categories() => guardRequest(() async {
    final categories = <SupermarketCategory>[];
    for (var page = 1; ; page++) {
      final response = requireBody(
        (await _api.apiSupermarketCategoryList(
          page: page,
          pageSize: _pageSize,
        )).data,
      );
      categories.addAll(response.results.map((dto) => dto.toDomain()));
      if (response.next == null || response.results.isEmpty) break;
    }
    return categories..sort(compareCategories);
  });

  /// `POST /api/supermarket-category/` gets or creates by name, ignoring
  /// case (docs/TANDOOR_API.md#supermarket-categories).
  @override
  Future<SupermarketCategory> createCategory(String name) async {
    final trimmed = requireName(name);
    return guardRequest(() async {
      final response = await _api.apiSupermarketCategoryCreate(
        supermarketCategory: api.SupermarketCategory((b) => b.name = trimmed),
      );
      return requireBody(response.data).toDomain();
    });
  }

  /// Only `supermarket_category`, as `{id}`: a nested category with a name
  /// would rename it if the name differed, and `null` clears it
  /// (docs/TANDOOR_API.md#supermarket-categories).
  @override
  Future<void> setFoodCategory(int foodId, SupermarketCategory? category) =>
      guardRequest(
        () => _dio.patch<Object?>(
          '/api/food/$foodId/',
          data: {
            'supermarket_category': category == null
                ? null
                : {'id': category.id},
          },
        ),
      );

  /// The last failed addition of [addRecipe] that couldn't be deleted again,
  /// and the `attempt` it was part of.
  ({Object of, int listRecipeId})? _leftover;

  /// Deletes a `ShoppingListRecipe` with its entries, if it is still there.
  Future<void> _deleteListRecipe(int id) async {
    try {
      await _dio.delete<Object?>('/api/shopping-list-recipe/$id/');
    } on DioException catch (error) {
      if (error.response?.statusCode != 404) rethrow;
    }
  }

  /// The client path of docs/TANDOOR_API.md#meal-plan--shopping-list: a
  /// `ShoppingListRecipe`, then its entries in bulk. The recipe alone already
  /// marks the meal plan as on the list, so it is deleted again if the
  /// entries fail; that also removes any entries the server did create.
  @override
  Future<RecipeShopping> addRecipe(
    Recipe recipe,
    double servings, {
    int? mealPlanId,
    Set<int>? ingredientIds,
    Object? attempt,
  }) async {
    final scaledTo = servings > 0 ? servings : 1.0;
    final shopping = buildRecipeShopping(
      recipe,
      servings: scaledTo,
      ingredientIds: ingredientIds,
    );
    if (shopping.isEmpty) return shopping;
    await guardRequest(() async {
      if (_leftover case (of: final of, :final listRecipeId)
          when attempt != null && identical(attempt, of)) {
        await _deleteListRecipe(listRecipeId);
        _leftover = null;
      }
      await _requireCurrent(recipe.id, shopping);
      // Without an id, the recipe can't be deleted again; the plan then
      // stays marked until it is added again and its entries deleted.
      final listRecipeId = await createListRecipe(
        _dio,
        recipeId: recipe.id,
        mealPlanId: mealPlanId,
        servings: scaledTo,
      );
      try {
        await _dio.post<Object?>(
          '/api/shopping-list-recipe/$listRecipeId/bulk_create_entries/',
          data: {
            'entries': [
              for (final entry in shopping.entries)
                {
                  'amount': entry.amount,
                  'food_id': entry.foodId,
                  'unit_id': entry.unitId,
                  'ingredient_id': entry.ingredientId,
                },
            ],
            // Optional in the schema, but the view needs it.
            'shopping_lists_ids': <int>[],
          },
        );
      } on Object {
        try {
          await _deleteListRecipe(listRecipeId);
        } on Object {
          // It stays, unless [attempt] tries again; its entries may be on
          // the list by now, though the answer never came.
          if (attempt != null) {
            _leftover = (of: attempt, listRecipeId: listRecipeId);
          }
        }
        rethrow;
      }
    });
    return shopping;
  }

  /// Throws if the recipe changed on the server in a way that [shopping]
  /// doesn't fit any more, e.g. after another device replaced an ingredient:
  /// Tandoor would skip such entries without a word
  /// (docs/TANDOOR_API.md#meal-plan--shopping-list).
  Future<void> _requireCurrent(int recipeId, RecipeShopping shopping) async {
    final recipe = requireBody(
      (await _api.apiRecipeRetrieve(id: recipeId)).data,
    ).toDomain();
    final current = {
      for (final step in recipe.steps)
        for (final ingredient in step.ingredients)
          (ingredient.id, ingredient.food?.id, ingredient.unit?.id),
    };
    for (final entry in shopping.entries) {
      if (!current.contains((entry.ingredientId, entry.foodId, entry.unitId))) {
        throw ServerFailure(cause: 'Recipe $recipeId has changed');
      }
    }
  }

  /// Food and unit go as plain ids; nested objects would rename them. The
  /// [note] is the name of a `ShoppingListRecipe` without a recipe; if adding
  /// the entry fails, that stays, empty and seen by nobody.
  @override
  Future<ShoppingEntry> addItem(
    int foodId,
    double amount, {
    int? unitId,
    String note = '',
  }) => guardRequest(() async {
    final listRecipe = note.isEmpty
        ? null
        : await createListRecipe(_dio, note: note);
    final response = await _dio.post<Object?>(
      '/api/shopping-list-entry/',
      data: {
        'food': foodId,
        'unit': unitId,
        'amount': amount,
        'list_recipe': ?listRecipe,
      },
    );
    return _parseEntry(response.data).toDomain();
  });

  /// One PATCH per entry with only what changes. Food and unit go as plain
  /// ids, never nested objects, which would rename them
  /// (docs/TANDOOR_API.md#shopping-list). On-hand flags are kept
  /// ([ShoppingEntryPatches]).
  ///
  /// A changed note moves the entry to a new `ShoppingListRecipe` with the
  /// same recipe, meal plan and servings: only who created one can rename it,
  /// and its other entries keep their note.
  ///
  /// Each entry is read first, so one ticked off or deleted meanwhile is
  /// left alone rather than opened again. If changing an entry fails, the
  /// ones sent so far are changed back (best effort).
  @override
  Future<List<ShoppingEntry>> editEntries(Iterable<ShoppingEntryEdit> edits) =>
      guardRequest(() async {
        // With the preference on, a checked entry would get a new completion
        // time.
        if (edits.any((edit) => edit.entry.checked)) await _keepOnHand();
        final patches = ShoppingEntryPatches(_dio);
        // Entries of one recipe on the list that get the same note share the
        // new one, too.
        final listRecipes = <(int?, String), int>{};
        Future<int?> listRecipeFor(
          api.ShoppingListEntry entry,
          String note,
        ) async {
          // Tandoor's own answer: the mapped one lacks a plan it can't map.
          final source = switch (entry.listRecipeData) {
            final listRecipe? when listRecipe.hasSource => listRecipe,
            _ => null,
          };
          if (source == null && note.isEmpty) return null;
          return listRecipes[(source?.id, note)] ??= await createListRecipe(
            _dio,
            note: note,
            recipeId: source?.recipe,
            mealPlanId: source?.mealplan,
            servings: source?.servings ?? 1,
          );
        }

        final edited = <ShoppingEntry>[];
        // How to undo those sent, including one whose answer got lost.
        final undo = <(ShoppingEntry, Map<String, Object?>)>[];
        try {
          for (final edit in edits) {
            // As the server has it now: the PATCH sets `checked`, and the list
            // shown may not know yet that someone ticked it off or deleted it.
            final current = await _current(edit.entry.id);
            if (current == null) continue;
            final entry = current.toDomain();
            if (entry.checked != edit.entry.checked) continue;
            final food = edit.changesFood && entry.food.id != edit.foodId;
            final unit = edit.changesUnit && entry.unit?.id != edit.unit?.id;
            final amount = edit.changesAmount && entry.amount != edit.amount;
            final note = edit.changesNote && entry.note != edit.note;
            if (!food && !unit && !amount && !note) {
              edited.add(entry);
              continue;
            }
            // Changing the food back would clear the new one's flag.
            if (food) await patches.noteFood(edit.foodId);
            await patches.noteFood(entry.food.id);
            final listRecipe = note
                ? await listRecipeFor(current, edit.note)
                : null;
            undo.add((
              entry,
              {
                if (food) 'food': entry.food.id,
                if (unit) 'unit': entry.unit?.id,
                if (amount) 'amount': entry.amount,
                if (note) 'list_recipe': current.listRecipe,
              },
            ));
            final changed = await patches.patch(entry.id, {
              if (food) 'food': edit.foodId,
              if (unit) 'unit': edit.unit?.id,
              if (amount) 'amount': edit.amount,
              if (note) 'list_recipe': listRecipe,
            }, checked: entry.checked);
            edited.add(_parseEntry(changed).toDomain());
          }
        } on Object {
          for (final (entry, changes) in undo) {
            try {
              await patches.patch(entry.id, changes, checked: entry.checked);
            } on Object {
              // The list is read again after a failure and shows what is left.
            }
          }
          rethrow;
        } finally {
          await patches.restoreOnHand();
        }
        return edited;
      });

  /// The entry [id] as the server has it; `null` if it is gone.
  Future<api.ShoppingListEntry?> _current(int id) async {
    try {
      final response = await _dio.get<Object?>('/api/shopping-list-entry/$id/');
      return _parseEntry(response.data);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  /// One request per entry, [_parallelDeletes] at a time: Tandoor has no
  /// bulk delete. All are tried; the first failure is thrown at the end.
  ///
  /// Deleting a plan's last entries leaves its `ShoppingListRecipe`, and
  /// with it the plan's `shopping` flag. So when a meal plan of the deleted
  /// entries has none left on the list, its `ShoppingListRecipe`s are deleted
  /// too. That cleanup is best effort, and skipped for a plan whose entries
  /// failed to delete.
  @override
  Future<void> deleteEntries(Iterable<ShoppingEntry> entries) async {
    final list = entries.toList();
    if (list.isEmpty) return;
    (Object, StackTrace)? failure;
    final failedPlans = <int>{};
    for (var i = 0; i < list.length; i += _parallelDeletes) {
      await Future.wait([
        for (final entry in list.skip(i).take(_parallelDeletes))
          _ignoreNotFound(
            () => _dio.delete<Object?>('/api/shopping-list-entry/${entry.id}/'),
          ).catchError((Object e, StackTrace s) {
            failure ??= (e, s);
            if (entry.source?.mealPlan case final plan?) {
              failedPlans.add(plan.id);
            }
          }),
      ]);
    }
    final plans = {
      for (final entry in list)
        if (entry.source?.mealPlan case final plan?)
          if (!failedPlans.contains(plan.id)) plan.id,
    };
    for (final planId in plans) {
      try {
        await _clearIfEmpty(planId);
      } on Object {
        // The plan stays marked as on the list.
      }
    }
    if (failure case (final error, final stack)) {
      if (error is DioException) {
        Error.throwWithStackTrace(failureFromDioException(error), stack);
      }
      Error.throwWithStackTrace(
        error is Failure ? error : ServerFailure(cause: error),
        stack,
      );
    }
  }

  /// Deletes the `ShoppingListRecipe`s of the meal plan [mealPlanId] if the
  /// plan has no entries on the list, so it is no longer marked.
  ///
  /// This also deletes entries that were bought too long ago to be on the
  /// list. Unlinking them from the plan would keep those, but Tandoor 2.7.12
  /// answers `mealplan: null` with a 500
  /// (docs/TANDOOR_API.md#meal-plan--shopping-list).
  Future<void> _clearIfEmpty(int mealPlanId) async {
    final left = requireBody(
      (await _api.apiShoppingListEntryList(
        mealplan: mealPlanId,
        pageSize: 1,
      )).data,
    );
    if (left.count > 0) return;
    final ids = <int>[];
    for (var page = 1; ; page++) {
      final response = requireBody(
        (await _api.apiShoppingListRecipeList(
          mealplan: mealPlanId,
          page: page,
          pageSize: _pageSize,
        )).data,
      );
      ids.addAll([
        for (final listRecipe in response.results)
          requireId(listRecipe.id, 'ShoppingListRecipe'),
      ]);
      if (response.next == null || response.results.isEmpty) break;
    }
    for (final id in ids) {
      try {
        await _deleteListRecipe(id);
      } on DioException {
        // Gone already, or someone else's (403): the others are still tried.
      }
    }
  }

  static Future<void> _ignoreNotFound(
    Future<Object?> Function() request,
  ) async {
    try {
      await request();
    } on DioException catch (e) {
      if (e.response?.statusCode != 404) rethrow;
    }
  }

  static api.ShoppingListEntry _parseEntry(Object? json) {
    try {
      return requireBody(
        api.standardSerializers.deserializeWith(
          api.ShoppingListEntry.serializer,
          requireBody(json),
        ),
      );
    } on FormatException {
      rethrow;
    } on Object catch (e) {
      // built_value throws its own error types for unexpected JSON.
      throw FormatException('Unexpected shopping list entry: $e');
    }
  }
}
