import 'package:dio/dio.dart';
import 'package:tandoor_api/tandoor_api.dart' as api;

import '../../domain/models/calendar_day.dart';
import '../../domain/models/meal_plan.dart';
import '../../domain/repositories/meal_plan_repository.dart';
import '../../domain/services/meal_kind.dart';
import '../api/api_failures.dart';
import '../mappers/mapping.dart';
import '../mappers/meal_plan_mapper.dart';
import 'shopping_entry_patches.dart';

/// Meal plans per request page: `DefaultPagination.max_page_size`.
const _pageSize = 200;

/// Days that cover any difference between two time zones.
const _timeZoneDays = 2;

/// Writes go through [Dio] directly: Tandoor needs the meal type as a plain
/// id (see [NewMealPlanMapper.toJson]), which the generated client can't
/// send.
class TandoorMealPlanRepository implements MealPlanRepository {
  TandoorMealPlanRepository(this._api, this._dio);

  final api.ApiApi _api;
  final Dio _dio;

  /// Tandoor filters by the server's calendar day of a plan's **last** day
  /// only (docs/TANDOOR_API.md#meal-plans). The query reaches
  /// [_timeZoneDays] further on both sides for the difference between the
  /// device's and the server's time zone (up to 26 hours), and [maxPlanDays]
  /// further for plans that end after the range; the rest is filtered here.
  @override
  Future<MealPlanList> list(CalendarDay from, CalendarDay to) =>
      guardRequest(() async {
        final plans = <MealPlan>[];
        for (var page = 1; ; page++) {
          final response = requireBody(
            (await _api.apiMealPlanList(
              fromDate: from.addDays(-_timeZoneDays).toString(),
              toDate: to.addDays(maxPlanDays + _timeZoneDays).toString(),
              page: page,
              pageSize: _pageSize,
            )).data,
          );
          for (final dto in response.results) {
            final plan = dto.toDomain();
            if (!plan.toDay.isBefore(from) && !plan.fromDay.isAfter(to)) {
              plans.add(plan);
            }
          }
          if (response.next == null || response.results.isEmpty) break;
        }
        return MealPlanList(plans: plans..sort(_compare));
      });

  static int _compare(MealPlan a, MealPlan b) {
    final byDay = a.fromDay.compareTo(b.fromDay);
    if (byDay != 0) return byDay;
    final byType = compareMealTypes(a.mealType, b.mealType);
    if (byType != 0) return byType;
    return a.id.compareTo(b.id);
  }

  /// On create, Tandoor moves a datetime that is exactly midnight in the
  /// server's time zone to the meal type's time on the server's day
  /// (docs/TANDOOR_API.md#meal-plans). If the device's time for the plan is
  /// such a midnight, the plan lands at another time, maybe on another day;
  /// it is then moved back. Update never changes the time. If that fails,
  /// the plan is deleted again, so trying again doesn't plan it twice.
  @override
  Future<MealPlan> create(NewMealPlan plan) => guardRequest(() async {
    final body = plan.toJson();
    final response = await _dio.post<Object?>('/api/meal-plan/', data: body);
    final saved = _parse(response.data);
    final sent = DateTime.parse(body['from_date']! as String);
    if (saved.fromDate.isAtSameMomentAs(sent)) return saved.toDomain();
    try {
      final fixed = await _dio.patch<Object?>(
        '/api/meal-plan/${saved.id}/',
        data: {
          'servings': body['servings'],
          'from_date': body['from_date'],
          'to_date': body['to_date'],
        },
      );
      return _parse(fixed.data).toDomain();
    } on Object {
      try {
        await _api.apiMealPlanDestroy(id: requireId(saved.id, 'MealPlan'));
      } on DioException {
        // It stays, on the day Tandoor chose.
      }
      rethrow;
    }
  });

  @override
  Future<MealPlan> update(
    int id,
    MealPlanChanges changes,
  ) => guardRequest(() async {
    // The new dates depend on the saved ones, which may have changed
    // since the plan was listed.
    final current = requireBody((await _api.apiMealPlanRetrieve(id: id)).data);
    final response = await _dio.patch<Object?>(
      '/api/meal-plan/$id/',
      data: changes.toJson(current),
    );
    final updated = _parse(response.data);
    if ((current.shopping ?? false) && updated.servings != current.servings) {
      try {
        await _rescaleShopping(id, updated.servings);
      } on Object {
        // The plan is saved. Those entries keep their amounts until its
        // servings change again.
      }
    }
    return updated.toDomain();
  });

  /// Tandoor rescales only the plan's oldest `ShoppingListRecipe`. Entries
  /// with a note have one of their own (docs/TANDOOR_API.md#shopping-list), so
  /// this rescales the others that aren't for [servings] yet, also those an
  /// earlier change didn't get to. Checked entries of someone else's stay as
  /// they are until they are open again and the servings change.
  Future<void> _rescaleShopping(int planId, double servings) async {
    if (servings <= 0) return;
    final left = <int, List<api.ShoppingListEntry>>{};
    for (var page = 1; ; page++) {
      final response = requireBody(
        (await _api.apiShoppingListEntryList(
          mealplan: planId,
          page: page,
          pageSize: _pageSize,
        )).data,
      );
      for (final entry in response.results) {
        final listRecipe = entry.listRecipeData;
        if (listRecipe == null ||
            listRecipe.servings == servings ||
            listRecipe.servings <= 0) {
          continue;
        }
        left
            .putIfAbsent(
              requireId(listRecipe.id, 'ShoppingListRecipe'),
              () => [],
            )
            .add(entry);
      }
      if (response.next == null || response.results.isEmpty) break;
    }
    final patches = ShoppingEntryPatches(_dio);
    try {
      for (final MapEntry(key: id, value: entries) in left.entries) {
        try {
          // Tandoor rescales its entries, too.
          await _dio.patch<Object?>(
            '/api/shopping-list-recipe/$id/',
            data: {'servings': servings},
          );
          continue;
        } on DioException catch (error) {
          if (error.response?.statusCode != 403) rethrow;
        }
        // Someone else's: only its entries can be changed.
        final open = entries.where((entry) => !(entry.checked ?? false));
        if (open.isEmpty) continue;
        final listRecipe = entries.first.listRecipeData!;
        final factor = servings / listRecipe.servings;
        final own = await createListRecipe(
          _dio,
          note: listRecipe.name ?? '',
          recipeId: listRecipe.recipe,
          mealPlanId: planId,
          servings: servings,
        );
        for (final entry in open) {
          if (entry.food?.id case final foodId?) {
            await patches.noteFood(foodId);
          }
          await patches.patch(requireId(entry.id, 'ShoppingListEntry'), {
            'list_recipe': own,
            // Like Tandoor, only amounts that come from the recipe.
            if (entry.ingredient != null)
              'amount': (entry.amount * factor * 10000).roundToDouble() / 10000,
          });
        }
      }
    } finally {
      await patches.restoreOnHand();
    }
  }

  @override
  Future<void> delete(int id) =>
      guardRequest(() => _api.apiMealPlanDestroy(id: id));

  static api.MealPlan _parse(Object? json) {
    try {
      return requireBody(
        api.standardSerializers.deserializeWith(
          api.MealPlan.serializer,
          requireBody(json),
        ),
      );
    } on FormatException {
      rethrow;
    } on Object catch (e) {
      // built_value throws its own error types for unexpected JSON.
      throw FormatException('Unexpected meal plan: $e');
    }
  }
}
