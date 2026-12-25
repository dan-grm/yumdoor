import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/offline.dart';
import '../../app/platform_providers.dart';
import '../../app/recommendation_memory_store.dart';
import '../../app/repository_providers.dart';
import '../../core/failures.dart';
import '../../domain/models/calendar_day.dart';
import '../../domain/models/meal_plan.dart';
import '../../domain/models/recommendation.dart';
import '../../domain/models/recommendation_memory.dart';
import '../../domain/repositories/recommendation_memory_store.dart';
import '../../domain/services/recommendation_provider.dart';
import '../../domain/services/rule_based_recommendation_provider.dart';
import 'season_providers.dart';

part 'recommendation_providers.g.dart';

/// Where recipe suggestions come from: the rules for now. Rebuilt when the
/// session changes.
@riverpod
RecommendationProvider recommender(Ref ref) {
  return RuleBasedRecommendationProvider(
    recipes: ref.watch(recipeRepositoryProvider),
    cookLogs: ref.watch(cookLogRepositoryProvider),
    // Not watched here: the suggestions are computed again when it changes.
    season: (month) => ref.read(seasonMonthProvider(month).future),
  );
}

/// How many suggestions are computed: the list screen shows all of them, the
/// start screen the first [homeRecommendationCount].
const recommendationCount = 20;

/// How many suggestions the start screen shows: one block of the rule
/// provider's variety cap ([RuleBasedRecommendationProvider.varietyWindow]),
/// so the cap holds on the start screen too.
const homeRecommendationCount = 10;

/// Which round of suggestions [day] is on: 0 until the user asks for other
/// suggestions. Kept in memory, per day, so it starts over at 0 on the next
/// day (the day is the key). The start screen and the list screen share it.
@Riverpod(keepAlive: true)
class RecommendationRound extends _$RecommendationRound {
  @override
  int build(CalendarDay day) => 0;

  /// Moves on to the next round, which recomputes the suggestions.
  void next() => state++;
}

/// The suggestions for [day], in the order to show them, computed once per
/// day and round: the start screen and the list screen share them, and visiting either
/// again doesn't compute them again. Invalidate it to compute them anew (pull
/// to refresh; the same data gives the same list for a round); it also is when
/// what is in season this month changes, and once the server can be reached again
/// after a failure.
///
/// Recipes the [RecommendationMemory] hides on [day] (paused, skipped,
/// blocked) are left out before the draw
/// ([RecommendationContext.excludedRecipeIds]), so the list is refilled with
/// others and the variety cap still holds. It is computed again when that
/// set changes, but not when a suggestion is recorded as shown.
///
/// Failures aren't retried; the screens show them with a button.
@Riverpod(keepAlive: true, retry: _noRetry)
Future<List<Recommendation>> recommendations(Ref ref, CalendarDay day) async {
  ref.listen(isOfflineProvider, (was, offline) {
    if (was == true && !offline) ref.invalidateSelf();
  });
  ref.listen(seasonMonthProvider(day.month), (was, now) {
    if (was == null || !now.hasValue || now.isLoading) return;
    if (was.hasError || (was.hasValue && was.value != now.value)) {
      ref.invalidateSelf();
    }
  });
  final round = ref.watch(recommendationRoundProvider(day));
  final userId = await ref.watch(userRepositoryProvider).currentUserId();
  // A failed look at what is in season is tried again with the suggestions.
  final season = ref.read(seasonMonthProvider(day.month));
  if (season.hasError && !season.isLoading) {
    ref.invalidate(seasonMonthProvider(day.month));
  }
  // So recipes planned this week aren't suggested. Without the plans the
  // suggestions are still worth showing.
  List<MealPlan> plans;
  try {
    final list = await ref
        .watch(mealPlanRepositoryProvider)
        .list(day, day.addDays(6));
    plans = list.plans;
  } on Failure {
    plans = const [];
  }
  final hidden = await _hiddenOn(ref, day);
  final recommended = await ref
      .watch(recommenderProvider)
      .recommend(
        RecommendationContext(
          today: day,
          userId: userId,
          mealPlans: plans,
          excludedRecipeIds: hidden,
          round: round,
        ),
        limit: recommendationCount,
      );
  // In case a provider doesn't keep to the excluded recipes.
  return [
    for (final recommendation in recommended)
      if (!hidden.contains(recommendation.recipe.id)) recommendation,
  ];
}

/// The recipes the memory hides on [day]; none if it can't be read. A
/// memory that failed to load is loaded again first, like the suggestions.
Future<Set<int>> _hiddenOn(Ref ref, CalendarDay day) async {
  final memory = ref.read(recommendationMemoryControllerProvider);
  if (memory.hasError && !memory.isLoading) {
    ref
      ..invalidate(recommendationMemoryStoreProvider)
      ..invalidate(recommendationMemoryControllerProvider);
  }
  try {
    final hidden = await ref.watch(
      recommendationMemoryControllerProvider.selectAsync(
        (memory) => _RecipeIds(memory.hiddenOn(day)),
      ),
    );
    return hidden.ids;
  } on Object {
    return const {};
  }
}

/// A set of recipe ids that is equal to another with the same ids, so a
/// `select` only notifies when the set changes.
class _RecipeIds {
  const _RecipeIds(this.ids);

  final Set<int> ids;

  @override
  bool operator ==(Object other) =>
      other is _RecipeIds &&
      other.ids.length == ids.length &&
      other.ids.containsAll(ids);

  @override
  int get hashCode => Object.hashAllUnordered(ids);
}

/// What this device remembers about the suggestions it made
/// ([RecommendationMemory]), for the logged-in account. Kept on the device
/// only.
///
/// Every change is pruned to [RecommendationMemory.retentionDays] and saved
/// at once. Changes made before it is loaded wait for it; while it can't be
/// loaded (no session, the user can't be read) they are dropped. Failures
/// aren't retried on their own: it is loaded again with the suggestions, and
/// once the server can be reached again.
@Riverpod(keepAlive: true, retry: _noRetry)
class RecommendationMemoryController extends _$RecommendationMemoryController {
  @override
  Future<RecommendationMemory> build() async {
    // Reading the user fails offline at the first start; try again once the
    // server can be reached.
    ref.listen(isOfflineProvider, (was, offline) {
      if (was == true && !offline && state.hasError) {
        // The store keeps its failure until it is invalidated too.
        ref
          ..invalidate(recommendationMemoryStoreProvider)
          ..invalidateSelf();
      }
    });
    final store = await ref.watch(recommendationMemoryStoreProvider.future);
    final today = CalendarDay.of(ref.read(clockProvider)());
    return store.load().prune(today);
  }

  /// Remembers that [recipeId] was shown as a suggestion on [day]; once per
  /// recipe and day.
  Future<void> recordShown(int recipeId, CalendarDay day) =>
      _update(day, (memory) => memory.recordShown(recipeId, day));

  /// Remembers that [recipeId] was opened or cooked on [day], which ends its
  /// pause.
  Future<void> recordOpened(int recipeId, CalendarDay day) =>
      _update(day, (memory) => memory.recordOpened(recipeId, day));

  /// "Heute nicht": hides [recipeId] for the rest of [day].
  Future<bool> skipToday(int recipeId, CalendarDay day) =>
      _update(day, (memory) => memory.skipToday(recipeId, day));

  /// Takes back [skipToday].
  Future<void> undoSkip(int recipeId, CalendarDay day) =>
      _update(day, (memory) => memory.undoSkip(recipeId));

  /// "Nicht mehr vorschlagen": hides [recipeId] until [unblock].
  Future<bool> block(int recipeId, CalendarDay day, {String? name}) =>
      _update(day, (memory) => memory.block(recipeId, name: name));

  /// Takes back [block].
  Future<void> unblock(int recipeId, CalendarDay day) =>
      _update(day, (memory) => memory.unblock(recipeId));

  /// Forgets everything, including fatigue pauses.
  Future<void> reset(CalendarDay day) =>
      _update(day, (memory) => memory.clear());

  /// Whether the change is kept: `false` if the memory can't be loaded.
  Future<bool> _update(
    CalendarDay day,
    RecommendationMemory Function(RecommendationMemory) change,
  ) async {
    final RecommendationMemory loaded;
    final RecommendationMemoryStore store;
    try {
      loaded = await future;
      store = await ref.read(recommendationMemoryStoreProvider.future);
    } on Object {
      // Nobody is logged in, or the user can't be read: nothing to remember.
      return false;
    }
    if (!ref.mounted) return false;
    final current = state.value ?? loaded;
    final updated = change(current).prune(day);
    if (updated == current) return true;
    state = AsyncData(updated);
    store.save(updated);
    return true;
  }
}

const _seasonalHintKey = 'home.seasonal-hint-dismissed';

/// Whether the user dismissed the hint to set up the seasons, kept on
/// this device.
@Riverpod(keepAlive: true)
class SeasonalHintDismissed extends _$SeasonalHintDismissed {
  @override
  bool build() =>
      ref.watch(localStoreProvider).read(_seasonalHintKey) == 'true';

  void dismiss() {
    state = true;
    ref.read(localStoreProvider).write(_seasonalHintKey, 'true');
  }
}

Duration? _noRetry(int retryCount, Object error) => null;
