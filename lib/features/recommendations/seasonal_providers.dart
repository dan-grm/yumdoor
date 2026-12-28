import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/offline.dart';
import '../../app/repository_providers.dart';
import '../../core/failures.dart';
import '../../domain/models/calendar_day.dart';
import '../../domain/models/recipe_query.dart';
import '../../domain/models/recipe_sort.dart';
import '../../domain/models/recipe_summary.dart';
import '../../domain/models/season_settings.dart';
import '../../domain/services/recommendation_draw.dart';
import 'recommendation_providers.dart';
import 'season_providers.dart';

part 'seasonal_providers.g.dart';

const _pageSize = 100;

/// Every recipe with a keyword or food that is in season in the month of
/// [day] for the user, in an order that changes from day to day. Computed
/// once per day, and again when what is in season changes; invalidate it for
/// recipes added since.
///
/// The start screen and `/seasonal` share it; both leave out
/// [rejectedRecipesProvider].
@Riverpod(keepAlive: true, retry: _noRetry)
Future<List<RecipeSummary>> seasonalRecipes(Ref ref, CalendarDay day) async {
  ref.listen(isOfflineProvider, (was, offline) {
    if (was == true && !offline) ref.invalidateSelf();
  });
  final recipes = ref.watch(recipeRepositoryProvider);
  final season = await ref.watch(seasonMonthProvider(day.month).future);
  Set<int> ids(List<SeasonItem> items) => {for (final item in items) item.id};
  final keywords = ids(season.keywords);
  final foods = ids(season.foods);

  Future<List<RecipeSummary>> all(RecipeQuery query) async {
    final found = <RecipeSummary>[];
    for (var page = 1; ; page++) {
      final result = await recipes.search(
        query,
        page: page,
        pageSize: _pageSize,
      );
      if (result.fromCache) throw const OfflineFailure();
      found.addAll(result.items);
      if (!result.hasMore || result.items.isEmpty) return found;
    }
  }

  // Tandoor would only find recipes that match both in one search. By
  // creation, which has no ties, so the pages don't overlap.
  final found = await Future.wait([
    if (keywords.isNotEmpty)
      all(RecipeQuery(anyKeywordIds: keywords, sort: RecipeSort.newest)),
    if (foods.isNotEmpty)
      all(RecipeQuery(anyFoodIds: foods, sort: RecipeSort.newest)),
  ]);
  return seededShuffle(
    {for (final recipe in found.expand((list) => list)) recipe.id: recipe}
        .values,
    seed: recommendationSeed(day, 0),
    idOf: (recipe) => recipe.id,
  );
}

/// The recipes the user doesn't want suggested on [day]: "Heute nicht" and
/// "Nicht mehr vorschlagen". Empty until the memory is loaded.
@riverpod
Set<int> rejectedRecipes(Ref ref, CalendarDay day) =>
    ref.watch(recommendationMemoryControllerProvider).value?.rejectedOn(day) ??
    const {};

Duration? _noRetry(int retryCount, Object error) => null;
