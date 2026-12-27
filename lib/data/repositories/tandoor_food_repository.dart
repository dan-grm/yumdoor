import 'package:built_collection/built_collection.dart';
import 'package:dio/dio.dart';
import 'package:tandoor_api/tandoor_api.dart' as api;

import '../../core/cancellation.dart';
import '../../domain/models/diet.dart';
import '../../domain/models/food.dart';
import '../../domain/models/result_page.dart';
import '../../domain/repositories/food_repository.dart';
import '../api/api_failures.dart';
import '../mappers/diet_mapper.dart';
import '../mappers/food_mapper.dart';
import '../mappers/mapping.dart';

/// The most foods Tandoor returns per page (`DefaultPagination`).
const _maxPageSize = 200;

/// How many pages of ingredients are requested at once.
const _parallelPages = 4;

class TandoorFoodRepository implements FoodRepository {
  TandoorFoodRepository(this._api, this._dio, {this._onDietChanged});

  final api.ApiApi _api;
  final Dio _dio;

  /// Called after a food was classified, so the recipe search works out
  /// again which recipes are vegan and vegetarian.
  final void Function()? _onDietChanged;

  /// The property type that holds the classification, once found or created.
  Future<api.PropertyType>? _dietType;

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

  /// Through [Dio]: the short form (`simple`) isn't in the schema, and the
  /// long one is ten times as large.
  @override
  Future<Map<int, int>> usage() => guardRequest(() async {
    final uses = <int, int>{};
    Future<int> read(int page) async {
      final response = await _dio.get<Object?>(
        '/api/ingredient/',
        queryParameters: {
          'simple': 'true',
          'page': page,
          'page_size': _maxPageSize,
        },
      );
      final data = response.data;
      if (data case {
        'count': final int count,
        'results': final List<Object?> results,
      }) {
        for (final ingredient in results) {
          // Headings have no food.
          if (ingredient case {'food': {'id': final int id}}) {
            uses[id] = (uses[id] ?? 0) + 1;
          }
        }
        return count;
      }
      throw FormatException('Unexpected ingredient list: $data');
    }

    final pages = (await read(1) / _maxPageSize).ceil();
    for (var next = 2; next <= pages; next += _parallelPages) {
      await Future.wait([
        for (var i = next; i < next + _parallelPages && i <= pages; i++)
          read(i),
      ]);
    }
    return uses;
  });

  /// A PATCH with `properties` replaces all of them, so the others go back as
  /// they were just read (docs/TANDOOR_API.md#vegan-and-vegetarian-foods).
  @override
  Future<Food> setDiet(int foodId, Diet? diet) => guardRequest(() async {
    final type = diet == null ? null : await _dietPropertyType();
    final food = requireBody((await _api.apiFoodRetrieve(id: foodId)).data);
    final (:own, :others) = _splitProperties(food);
    try {
      final response = await _api.apiFoodPartialUpdate(
        id: foodId,
        patchedFood: api.PatchedFood(
          (b) => b
            ..properties.replace([
              ...others,
              if (diet != null && type != null)
                // The one it has, if any: a new one would leave that behind.
                (own ?? api.Property((b) => b.propertyType.replace(type)))
                    .rebuild((b) => b.propertyAmount = diet.amount),
            ]),
        ),
      );
      return requireBody(response.data).toDomain();
    } on DioException {
      // The property type may be gone; look for it again next time.
      _dietType = null;
      rethrow;
    } finally {
      _onDietChanged?.call();
    }
  });

  /// The property of [food] that classifies it, and all others.
  static ({api.Property? own, List<api.Property> others}) _splitProperties(
    api.Food food,
  ) {
    final properties = food.properties ?? BuiltList<api.Property>();
    bool isOwn(api.Property property) => isDietProperty(property.propertyType);
    return (
      own: properties.where(isOwn).firstOrNull,
      others: [...properties.where((property) => !isOwn(property))],
    );
  }

  Future<api.PropertyType> _dietPropertyType() async {
    final lookup = _dietType ??= _findOrCreateDietType();
    try {
      return await lookup;
    } on Object {
      if (identical(_dietType, lookup)) _dietType = null;
      rethrow;
    }
  }

  Future<api.PropertyType> _findOrCreateDietType() async {
    for (var page = 1; ; page++) {
      final body = requireBody(
        (await _api.apiPropertyTypeList(
          page: page,
          pageSize: _maxPageSize,
        )).data,
      );
      final found = body.results.where(isDietProperty).firstOrNull;
      if (found != null) return found;
      if (body.next == null) break;
    }
    final type = requireBody(
      (await _api.apiPropertyTypeCreate(
        propertyType: api.PropertyType(
          (b) => b
            ..name = dietPropertyName
            ..description = dietPropertyDescription,
        ),
      )).data,
    );
    if (isDietProperty(type)) return type;
    // Someone removed the marker from the description: put it back, or the
    // foods classified with it wouldn't be recognized.
    final old = type.description?.trim() ?? '';
    return requireBody(
      (await _api.apiPropertyTypePartialUpdate(
        id: type.id!,
        patchedPropertyType: api.PatchedPropertyType(
          (b) => b.description = old.isEmpty
              ? dietPropertyDescription
              : '$old $dietPropertyMarker',
        ),
      )).data,
    );
  }
}
