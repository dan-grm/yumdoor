import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/repository_providers.dart';
import '../../core/failures.dart';
import '../../domain/models/food.dart';
import '../../domain/services/shopping_items.dart';

part 'staples_providers.g.dart';

const _pageSize = 200;

/// All foods of the space, to manage the ones the household usually has at
/// home: those with [Food.onHand], which recipes don't put on the shopping
/// list by themselves. It is a tag, not a stock: nothing on the shopping list
/// changes it, and it changes nothing there.
@Riverpod(retry: _noRetry)
class Staples extends _$Staples {
  @override
  Future<List<Food>> build() async {
    final repository = ref.watch(foodRepositoryProvider);
    final foods = <int, Food>{};
    for (var page = 1; ; page++) {
      final result = await repository.list('', page: page, pageSize: _pageSize);
      for (final food in result.items) {
        if (!ShoppingItems.isGroup(food)) foods[food.id] = food;
      }
      if (!result.hasMore) return [...foods.values];
    }
  }

  /// Tags [food], or takes the tag away, for the household; shown at once.
  /// Throws a [Failure], with the food as it was, if that can't be saved.
  Future<void> setTagged(Food food, {required bool tagged}) async {
    final link = ref.keepAlive();
    _show(food.copyWith(onHand: tagged));
    try {
      await ref.read(foodRepositoryProvider).setOnHand(food.id, onHand: tagged);
    } on Failure {
      _show(food);
      rethrow;
    } finally {
      if (ref.mounted) ref.invalidate(foodOnHandProvider(food.id));
      link.close();
    }
  }

  /// Tags the food called [name], created if the space has none.
  Future<void> addNamed(String name) async {
    final link = ref.keepAlive();
    final repository = ref.read(foodRepositoryProvider);
    try {
      final food = await repository.create(name);
      final tagged = await repository.setOnHand(food.id, onHand: true);
      _show(tagged);
      if (ref.mounted) ref.invalidate(foodOnHandProvider(food.id));
    } finally {
      link.close();
    }
  }

  void _show(Food food) {
    if (!ref.mounted) return;
    if (state.value case final foods?) {
      state = AsyncData([
        for (final other in foods)
          if (other.id != food.id) other,
        food,
      ]);
    }
  }
}

/// Whether the household usually has the food [id] at home, read fresh for
/// the menu of its row on the shopping list.
@Riverpod(retry: _noRetry)
Future<bool> foodOnHand(Ref ref, int id) async =>
    (await ref.watch(foodRepositoryProvider).fetchFood(id)).onHand;

Duration? _noRetry(int retryCount, Object error) => null;
