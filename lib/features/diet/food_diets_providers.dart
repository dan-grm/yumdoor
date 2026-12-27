import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/repository_providers.dart';
import '../../core/failures.dart';
import '../../domain/models/diet.dart';
import '../../domain/models/food.dart';
import '../../domain/services/diet_suggestion.dart';
import '../recipe/recipe_providers.dart';
import '../search/search_providers.dart';

part 'food_diets_providers.g.dart';

/// The foods in recipes and how they are classified.
class FoodDietList {
  FoodDietList(this.foods, {required this.suggestions, this.progress});

  /// Those in the most recipes first.
  final List<Food> foods;

  /// What the foods likely are, by id, going by their names; none for a food
  /// whose name doesn't say.
  final Map<int, Diet> suggestions;

  /// How many of the suggestions being accepted are saved; `null` when none
  /// are.
  final ({int done, int total})? progress;

  /// The foods nobody classified yet.
  late final open = [
    for (final food in foods)
      if (food.diet == null) food,
  ];

  FoodDietList _copyWith({
    List<Food>? foods,
    required ({int done, int total})? progress,
  }) => FoodDietList(
    foods ?? this.foods,
    suggestions: suggestions,
    progress: progress,
  );
}

/// The foods in the space's recipes, to classify them as vegan or vegetarian.
/// Foods no recipe uses don't matter for the search and are left out.
@Riverpod(retry: _noRetry)
class FoodDiets extends _$FoodDiets {
  @override
  Future<FoodDietList> build() async {
    final repository = ref.watch(foodRepositoryProvider);
    final (uses, first) = await _both(
      repository.usage(),
      repository.list('', page: 1, pageSize: _pageSize),
    );
    final foods = {for (final food in first.items) food.id: food};
    var hasMore = first.hasMore;
    for (var page = 2; hasMore; page++) {
      final next = await repository.list('', page: page, pageSize: _pageSize);
      for (final food in next.items) {
        foods[food.id] = food;
      }
      hasMore = next.hasMore;
    }
    final used = [
      for (final food in foods.values)
        if (uses.containsKey(food.id)) food,
    ];
    final order = {for (final (index, food) in used.indexed) food.id: index};
    used.sort((a, b) {
      final byUse = uses[b.id]!.compareTo(uses[a.id]!);
      return byUse != 0 ? byUse : order[a.id]!.compareTo(order[b.id]!);
    });
    return FoodDietList(
      used,
      suggestions: {for (final food in used) food.id: ?suggestDiet(food)},
    );
  }

  /// Classifies [food] as [diet], shown at once. Throws a [Failure], with
  /// the food as it was, if that can't be saved.
  Future<void> classify(Food food, Diet? diet) async {
    final link = ref.keepAlive();
    _show(food.id, diet);
    try {
      await ref.read(foodRepositoryProvider).setDiet(food.id, diet);
    } on Failure {
      _show(food.id, food.diet);
      rethrow;
    } finally {
      _changed();
      link.close();
    }
  }

  /// Classifies the open ones of [foods] as suggested, a few at a time, also
  /// when the page is closed meanwhile. Stops at the first [Failure] and
  /// throws it; what is saved by then stays.
  Future<void> acceptSuggestions(List<Food> foods) async {
    final current = state.value;
    if (current == null || current.progress != null) return;
    final left = [
      for (final food in foods)
        if (current.suggestions[food.id] case final diet?) (food.id, diet),
    ];
    if (left.isEmpty) return;
    final link = ref.keepAlive();
    final repository = ref.read(foodRepositoryProvider);
    final total = left.length;
    var next = 0;
    var done = 0;
    Failure? failed;
    void report({required bool running}) {
      if (state.value case final list?) {
        state = AsyncData(
          list._copyWith(progress: running ? (done: done, total: total) : null),
        );
      }
    }

    Future<void> work() async {
      while (next < total && failed == null && ref.mounted) {
        final (id, diet) = left[next++];
        try {
          await repository.setDiet(id, diet);
        } on Failure catch (failure) {
          failed ??= failure;
          return;
        }
        if (!ref.mounted) return;
        done++;
        _show(id, diet);
        report(running: true);
      }
    }

    report(running: true);
    try {
      await Future.wait([for (var i = 0; i < _parallel; i++) work()]);
    } finally {
      if (ref.mounted) {
        report(running: false);
        _changed();
      }
      link.close();
    }
    if (failed case final failure?) throw failure;
  }

  void _show(int id, Diet? diet) {
    if (!ref.mounted) return;
    if (state.value case final list?) {
      state = AsyncData(
        list._copyWith(
          foods: [
            for (final food in list.foods)
              food.id == id ? food.copyWith(diet: diet) : food,
          ],
          progress: list.progress,
        ),
      );
    }
  }

  /// Searches for a diet and recipes are read again when next shown.
  void _changed() {
    if (!ref.mounted) return;
    ref
      ..invalidate(searchResultsProvider)
      ..invalidate(recipeProvider);
  }
}

/// Waits for both; if one fails, throws its error rather than a
/// [ParallelWaitError].
Future<(A, B)> _both<A, B>(Future<A> a, Future<B> b) async {
  b.ignore();
  return (await a, await b);
}

/// The most foods Tandoor returns per page.
const _pageSize = 200;

/// How many foods are saved at once.
const _parallel = 4;

Duration? _noRetry(int retryCount, Object error) => null;
