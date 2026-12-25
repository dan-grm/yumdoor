import 'package:built_collection/built_collection.dart';
import 'package:dio/dio.dart';
import 'package:tandoor_api/tandoor_api.dart' as api;

import '../../core/cancellation.dart';
import '../../domain/models/food.dart';
import '../../domain/models/result_page.dart';
import '../../domain/repositories/food_repository.dart';
import '../api/api_failures.dart';
import '../mappers/food_mapper.dart';
import '../mappers/mapping.dart';

/// The most foods Tandoor returns per page (`DefaultPagination`).
const _maxPageSize = 200;

class TandoorFoodRepository implements FoodRepository {
  TandoorFoodRepository(this._api, this._dio);

  final api.ApiApi _api;
  final Dio _dio;

  @override
  Future<List<Food>> autocomplete(
    String query, {
    int limit = 10,
    CancelSignal? cancel,
  }) => guardRequest(() async {
    final response = await _api.apiFoodList(
      query: query.trim(),
      pageSize: limit,
      cancelToken: cancelTokenFor(cancel),
    );
    return [
      for (final food in requireBody(response.data).results) food.toDomain(),
    ];
  });

  @override
  Future<ResultPage<Food>> list(
    String query, {
    required int page,
    int pageSize = 50,
    CancelSignal? cancel,
  }) => guardRequest(() async {
    final response = requireBody(
      (await _api.apiFoodList(
        query: query.trim(),
        page: page,
        pageSize: pageSize,
        cancelToken: cancelTokenFor(cancel),
      )).data,
    );
    return ResultPage(
      items: [for (final food in response.results) food.toDomain()],
      totalCount: response.count,
      hasMore: response.next != null && response.results.isNotEmpty,
    );
  });

  @override
  Future<Food> fetchFood(int id) => guardRequest(() async {
    final response = await _api.apiFoodRetrieve(id: id);
    return requireBody(response.data).toDomain();
  });

  /// The category goes by name: Tandoor gets or creates it by name, and a
  /// nested category with an id would rename it
  /// (docs/TANDOOR_API.md#shopping-list).
  @override
  Future<Food> create(
    String name, {
    String? description,
    String? category,
  }) async {
    final trimmed = requireName(name);
    return guardRequest(() async {
      final response = await _api.apiFoodCreate(
        food: api.Food((b) {
          b.name = trimmed;
          if (description != null) b.description = description;
          if (category != null) b.supermarketCategory.name = category;
        }),
      );
      return requireBody(response.data).toDomain();
    });
  }

  /// `root=0` lists the foods without a parent.
  @override
  Future<ResultPage<Food>> roots({
    required int page,
    int pageSize = _maxPageSize,
  }) => guardRequest(() async {
    final response = requireBody(
      (await _api.apiFoodList(
        root: 0,
        page: page,
        pageSize: pageSize.clamp(1, _maxPageSize),
      )).data,
    );
    return ResultPage(
      items: [for (final food in response.results) food.toDomain()],
      totalCount: response.count,
      hasMore: response.next != null && response.results.isNotEmpty,
    );
  });

  /// Through [Dio]: Tandoor answers with a message, not the food the
  /// generated client expects. `0` is the top of the tree.
  @override
  Future<void> move(int foodId, {required int? parentId}) async {
    if (foodId == parentId) {
      throw ArgumentError.value(parentId, 'parentId', 'is the food itself');
    }
    await guardRequest(
      () => _dio.put<Object?>('/api/food/$foodId/move/${parentId ?? 0}/'),
    );
  }

  /// A recipe search for the food, which includes the food's children and
  /// only recipes the user can see.
  @override
  Future<bool> isInRecipes(int foodId) => guardRequest(() async {
    final response = requireBody(
      (await _api.apiRecipeList(
        foodsOr: BuiltList([foodId]),
        pageSize: 1,
      )).data,
    );
    return response.count > 0;
  });

  /// Sends only `food_onhand`; Tandoor adds or removes every household
  /// member (docs/TANDOOR_API.md#on-hand-foods).
  @override
  Future<Food> setOnHand(int foodId, {required bool onHand}) =>
      guardRequest(() async {
        final response = await _api.apiFoodPartialUpdate(
          id: foodId,
          patchedFood: api.PatchedFood((b) => b..foodOnhand = onHand),
        );
        return requireBody(response.data).toDomain();
      });
}
