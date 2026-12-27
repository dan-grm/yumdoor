import '../../core/cancellation.dart';
import '../../core/failures.dart';
import '../models/diet.dart';
import '../models/food.dart';
import '../models/result_page.dart';

/// Foods of the current space. Methods throw a [Failure].
abstract interface class FoodRepository {
  /// Up to [limit] foods whose name matches [query], best matches first.
  /// [cancel] aborts the request.
  Future<List<Food>> autocomplete(
    String query, {
    int limit = 10,
    CancelSignal? cancel,
  });

  /// One page of the foods whose name matches [query], all of them if it is
  /// blank, starting with [page] 1: by name, or for a text the best matches
  /// first. [cancel] aborts the request.
  Future<ResultPage<Food>> list(
    String query, {
    required int page,
    int pageSize = 50,
    CancelSignal? cancel,
  });

  /// Throws [NotFoundFailure] if the food doesn't exist.
  Future<Food> fetchFood(int id);

  /// Creates a food called [name] (trimmed), with [description] and in the
  /// supermarket category called [category] (got or created by name) if
  /// given. If a food with that name or plural name already exists (ignoring
  /// case), returns it unchanged instead. Fails with an [ArgumentError] if
  /// [name] is blank.
  Future<Food> create(String name, {String? description, String? category});

  /// One page of the foods at the top of the food tree, [pageSize] (at most
  /// 200) per page, starting with [page] 1.
  Future<ResultPage<Food>> roots({required int page, int pageSize = 200});

  /// Moves the food [foodId], with its children, under the food [parentId],
  /// or to the top of the tree if that is `null`. Throws [NotFoundFailure]
  /// if either doesn't exist.
  Future<void> move(int foodId, {required int? parentId});

  /// Whether a recipe the user can see has the food [foodId], or one of its
  /// children, as an ingredient.
  Future<bool> isInRecipes(int foodId);

  /// Marks the food with [foodId] as on hand ([onHand] `true`) or not, for
  /// the whole household, and returns it. Throws [NotFoundFailure] if the
  /// food doesn't exist.
  Future<Food> setOnHand(int foodId, {required bool onHand});

  /// The foods in the recipes the user can see, by id, and how many
  /// ingredients each is.
  Future<Map<int, int>> usage();

  /// Classifies the food with [foodId] for everyone in the space, or removes
  /// its classification if [diet] is `null`, and returns it. Throws
  /// [NotFoundFailure] if the food doesn't exist.
  Future<Food> setDiet(int foodId, Diet? diet);
}
