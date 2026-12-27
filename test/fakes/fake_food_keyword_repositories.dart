import 'package:yumdoor/core/cancellation.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/data/mappers/mapping.dart' show requireName;
import 'package:yumdoor/domain/models/diet.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/models/keyword.dart';
import 'package:yumdoor/domain/models/result_page.dart';
import 'package:yumdoor/domain/models/shopping.dart';
import 'package:yumdoor/domain/models/unit.dart';
import 'package:yumdoor/domain/repositories/food_repository.dart';
import 'package:yumdoor/domain/repositories/keyword_repository.dart';
import 'package:yumdoor/domain/repositories/unit_repository.dart';
import 'package:yumdoor/domain/services/text_match.dart';

/// [FoodRepository] for tests: autocomplete matches names case-insensitively,
/// [create] is get-or-create by name or plural name like Tandoor's. Set
/// [failure] to make it throw.
class FakeFoodRepository implements FoodRepository {
  FakeFoodRepository([Iterable<Food> foods = const []]) : foods = [...foods];

  final List<Food> foods;
  final queries = <String>[];

  /// The names passed to [create], trimmed.
  final created = <String>[];
  Failure? failure;

  @override
  Future<List<Food>> autocomplete(
    String query, {
    int limit = 10,
    CancelSignal? cancel,
  }) async {
    queries.add(query);
    if (failure case final failure?) throw failure;
    return _complete(foods, (f) => f.name, query, limit);
  }

  @override
  Future<ResultPage<Food>> list(
    String query, {
    required int page,
    int pageSize = 50,
    CancelSignal? cancel,
  }) async {
    queries.add(query);
    pages.add(page);
    if (failure case final failure?) throw failure;
    return _page(foods, (x) => x.name, query, page, pageSize);
  }

  /// The pages [list] was asked for.
  final pages = <int>[];

  @override
  Future<Food> fetchFood(int id) async =>
      foods.where((f) => f.id == id).firstOrNull ??
      (throw const NotFoundFailure());

  @override
  Future<Food> create(
    String name, {
    String? description,
    String? category,
  }) async {
    final trimmed = requireName(name);
    if (failure case final failure?) throw failure;
    created.add(trimmed);
    if (category != null) categories[trimmed] = category;
    return _getOrCreate<Food>(
      foods,
      (f) => [f.name, ?f.pluralName],
      trimmed,
      (id) => Food(
        id: id,
        name: trimmed,
        description: description ?? '',
        category: category == null
            ? null
            : SupermarketCategory(id: 900, name: category),
      ),
      (f) => f.id,
    );
  }

  /// The categories passed to [create], by food name.
  final categories = <String, String>{};

  /// The ids of the foods some recipe has, for [isInRecipes].
  final inRecipes = <int>{};

  /// The [move] calls that succeeded.
  final moves = <({int foodId, int? parentId})>[];

  /// How many pages [roots] was asked for.
  var rootReads = 0;

  @override
  Future<ResultPage<Food>> roots({
    required int page,
    int pageSize = 200,
  }) async {
    if (failure case final failure?) throw failure;
    rootReads++;
    final roots = foods.where((f) => f.parentId == null).toList();
    final items = roots.skip((page - 1) * pageSize).take(pageSize).toList();
    return ResultPage(
      items: items,
      totalCount: roots.length,
      hasMore: page * pageSize < roots.length,
    );
  }

  @override
  Future<void> move(int foodId, {required int? parentId}) async {
    if (failure case final failure?) throw failure;
    final index = foods.indexWhere((f) => f.id == foodId);
    if (index < 0 ||
        (parentId != null && !foods.any((f) => f.id == parentId))) {
      throw const NotFoundFailure();
    }
    moves.add((foodId: foodId, parentId: parentId));
    foods[index] = foods[index].copyWith(parentId: parentId);
  }

  @override
  Future<bool> isInRecipes(int foodId) async {
    if (failure case final failure?) throw failure;
    return inRecipes.contains(foodId);
  }

  @override
  Future<Food> setOnHand(int foodId, {required bool onHand}) async {
    if (failure case final failure?) throw failure;
    final index = foods.indexWhere((f) => f.id == foodId);
    if (index < 0) throw const NotFoundFailure();
    return foods[index] = foods[index].copyWith(onHand: onHand);
  }

  /// What [usage] returns; `null` for one use of every food.
  Map<int, int>? uses;

  @override
  Future<Map<int, int>> usage() async {
    if (failure case final failure?) throw failure;
    return uses ?? {for (final food in foods) food.id: 1};
  }

  /// The [setDiet] calls that succeeded.
  final diets = <({int foodId, Diet? diet})>[];

  /// Which [setDiet] calls fail with [ServerFailure].
  bool Function(int foodId)? dietFails;

  @override
  Future<Food> setDiet(int foodId, Diet? diet) async {
    if (failure case final failure?) throw failure;
    if (dietFails?.call(foodId) ?? false) throw const ServerFailure();
    final index = foods.indexWhere((f) => f.id == foodId);
    if (index < 0) throw const NotFoundFailure();
    diets.add((foodId: foodId, diet: diet));
    return foods[index] = foods[index].copyWith(diet: diet);
  }
}

/// [KeywordRepository] for tests, like [FakeFoodRepository].
class FakeKeywordRepository implements KeywordRepository {
  FakeKeywordRepository([Iterable<Keyword> keywords = const []])
    : keywords = [...keywords];

  final List<Keyword> keywords;

  /// The names passed to [create], trimmed.
  final created = <String>[];
  Failure? failure;

  @override
  Future<List<Keyword>> autocomplete(
    String query, {
    int limit = 10,
    CancelSignal? cancel,
  }) async {
    if (failure case final failure?) throw failure;
    return _complete(keywords, (k) => k.name, query, limit);
  }

  @override
  Future<ResultPage<Keyword>> list(
    String query, {
    required int page,
    int pageSize = 50,
    CancelSignal? cancel,
  }) async {
    pages.add(page);
    if (failure case final failure?) throw failure;
    return _page(keywords, (x) => x.name, query, page, pageSize);
  }

  /// The pages [list] was asked for.
  final pages = <int>[];

  @override
  Future<Keyword> fetchKeyword(int id) async =>
      keywords.where((k) => k.id == id).firstOrNull ??
      (throw const NotFoundFailure());

  @override
  Future<Keyword> create(String name) async {
    final trimmed = requireName(name);
    if (failure case final failure?) throw failure;
    created.add(trimmed);
    return _getOrCreate<Keyword>(
      keywords,
      (k) => [k.name],
      trimmed,
      (id) => Keyword(id: id, name: trimmed),
      (k) => k.id,
    );
  }
}

/// [UnitRepository] for tests, like [FakeFoodRepository]; autocomplete
/// ignores accents like the real one.
class FakeUnitRepository implements UnitRepository {
  FakeUnitRepository([Iterable<Unit> units = const []]) : units = [...units];

  final List<Unit> units;
  final queries = <String>[];

  /// The names passed to [create], trimmed.
  final created = <String>[];
  Failure? failure;

  @override
  Future<List<Unit>> autocomplete(
    String query, {
    int limit = 10,
    CancelSignal? cancel,
  }) async {
    queries.add(query);
    if (failure case final failure?) throw failure;
    final matcher = TextMatcher(query);
    return units.where((u) => matcher.contains(u.name)).take(limit).toList();
  }

  @override
  Future<Unit> create(String name) async {
    final trimmed = requireName(name);
    if (failure case final failure?) throw failure;
    created.add(trimmed);
    return _getOrCreate<Unit>(
      units,
      (u) => [u.name, ?u.pluralName],
      trimmed,
      (id) => Unit(id: id, name: trimmed, pluralName: trimmed),
      (u) => u.id,
    );
  }
}

List<T> _complete<T>(
  List<T> items,
  String Function(T) name,
  String query,
  int limit,
) => items
    .where((item) => name(item).toLowerCase().contains(query.toLowerCase()))
    .take(limit)
    .toList();

/// The item in [items] one of whose [names] is [name] ignoring case, or a new
/// one from [make], added to [items] with the next free id.
T _getOrCreate<T>(
  List<T> items,
  List<String> Function(T) names,
  String name,
  T Function(int id) make,
  int Function(T) id,
) {
  final lower = name.toLowerCase();
  for (final item in items) {
    if (names(item).any((n) => n.toLowerCase() == lower)) return item;
  }
  final next = items.fold(0, (max, item) => id(item) > max ? id(item) : max);
  final item = make(next + 1);
  items.add(item);
  return item;
}

ResultPage<T> _page<T>(
  List<T> all,
  String Function(T) name,
  String query,
  int page,
  int pageSize,
) {
  final found = _complete(all, name, query, all.length)
    ..sort((a, b) => name(a).toLowerCase().compareTo(name(b).toLowerCase()));
  return ResultPage(
    items: found.skip((page - 1) * pageSize).take(pageSize).toList(),
    totalCount: found.length,
    hasMore: page * pageSize < found.length,
  );
}
