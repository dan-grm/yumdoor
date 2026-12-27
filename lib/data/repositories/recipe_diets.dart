import 'dart:math';

import 'package:built_collection/built_collection.dart';
import 'package:tandoor_api/tandoor_api.dart' as api;

import '../../domain/models/diet.dart';
import '../api/api_failures.dart';
import '../mappers/diet_mapper.dart';
import '../mappers/mapping.dart';

/// Which recipes suit a diet, by id, and which have a food that rules it out.
/// Every other recipe is unclear.
typedef DietRecipes = ({Set<int> suit, Set<int> ruledOut});

/// Works out which recipes are vegan or vegetarian from how their foods are
/// classified. Tandoor can't search by a food's properties, so this asks for
/// the recipes with foods of each kind
/// (docs/TANDOOR_API.md#vegan-and-vegetarian-foods).
class RecipeDiets {
  RecipeDiets(this._api, {this.now = DateTime.now});

  final api.ApiApi _api;
  final DateTime Function() now;

  ({DateTime loaded, Future<Map<Diet, DietRecipes>> recipes})? _loaded;

  /// The recipes for [wanted], [Diet.vegan] or [Diet.vegetarian]. Read again
  /// after a while, as others can change recipes and foods.
  Future<DietRecipes> recipesFor(Diet wanted) async {
    var loaded = _loaded;
    if (loaded == null || now().difference(loaded.loaded) > _lifetime) {
      final recipes = _load();
      loaded = _loaded = (loaded: now(), recipes: recipes);
      // A failed load isn't kept; the caller gets the failure.
      recipes.then(
        (_) {},
        onError: (Object _) {
          if (identical(_loaded?.recipes, recipes)) _loaded = null;
        },
      );
    }
    return (await loaded.recipes)[wanted]!;
  }

  /// Reads everything again next time: a recipe or a food changed.
  void forget() => _loaded = null;

  Future<Map<Diet, DietRecipes>> _load() => guardRequest(() async {
    final foods = <Diet?, List<int>>{};
    await _pages(
      _foodPageSize,
      (page) async => requireBody(
        (await _api.apiFoodList(page: page, pageSize: _foodPageSize)).data,
      ),
      count: (body) => body.count,
      onPage: (body) {
        for (final food in body.results) {
          (foods[dietOf(food.properties)] ??= []).add(
            requireId(food.id, 'Food'),
          );
        }
      },
    );
    final recipes = <Diet?, Set<int>>{};
    for (final diet in [...Diet.values, null]) {
      recipes[diet] = await _recipesWith(foods[diet] ?? const []);
    }
    final vegan = recipes[Diet.vegan]!;
    final vegetarian = recipes[Diet.vegetarian]!;
    final neither = recipes[Diet.neither]!;
    final open = recipes[null]!;
    return {
      Diet.vegan: (
        suit: vegan.difference({...vegetarian, ...neither, ...open}),
        ruledOut: {...vegetarian, ...neither},
      ),
      Diet.vegetarian: (
        suit: {...vegan, ...vegetarian}.difference({...neither, ...open}),
        ruledOut: neither,
      ),
    };
  });

  /// The ids of the recipes with at least one of [foods] itself, not with
  /// one of its children: "Milch" can have the child "Hafermilch".
  Future<Set<int>> _recipesWith(List<int> foods) async {
    final found = <int>{};
    for (final batch in _batches(foods)) {
      await _pages(
        _recipePageSize,
        (page) async => requireBody(
          (await _api.apiRecipeList(
            foodsOr: BuiltList(batch),
            includeChildren: false,
            // Creation times hardly ever tie, so no recipe slips between
            // two pages.
            sortOrder: 'created_at',
            page: page,
            pageSize: _recipePageSize,
          )).data,
        ),
        count: (body) => body.count,
        onPage: (body) => found.addAll([
          for (final recipe in body.results) requireId(recipe.id, 'Recipe'),
        ]),
      );
    }
    return found;
  }

  /// Calls [onPage] with every page [load] gives, a few at a time.
  static Future<void> _pages<T>(
    int pageSize,
    Future<T> Function(int page) load, {
    required int Function(T body) count,
    required void Function(T body) onPage,
  }) async {
    final first = await load(1);
    onPage(first);
    final pages = (count(first) / pageSize).ceil();
    for (var next = 2; next <= pages; next += _parallel) {
      final bodies = await Future.wait([
        for (var page = next; page < min(next + _parallel, pages + 1); page++)
          load(page),
      ]);
      bodies.forEach(onPage);
    }
  }

  /// [ids] in parts whose parameters fit into a request line.
  static Iterable<List<int>> _batches(List<int> ids) sync* {
    var batch = <int>[];
    var length = 0;
    for (final id in ids) {
      final size = '&foods_or=$id'.length;
      if (length + size > _maxIdsLength) {
        yield batch;
        batch = [];
        length = 0;
      }
      batch.add(id);
      length += size;
    }
    if (batch.isNotEmpty) yield batch;
  }
}

/// How long what was read is used for more searches.
const _lifetime = Duration(minutes: 5);

/// The most Tandoor returns per page.
const _foodPageSize = 200;
const _recipePageSize = 100;

/// How many pages are requested at once.
const _parallel = 4;

/// Tandoor's server refuses request lines over 4094 characters.
const _maxIdsLength = 3000;
