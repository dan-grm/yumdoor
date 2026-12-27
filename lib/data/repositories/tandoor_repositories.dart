import 'package:dio/dio.dart';
import 'package:tandoor_api/tandoor_api.dart' as api;

import '../../domain/repositories/book_repository.dart';
import '../../domain/repositories/cook_log_repository.dart';
import '../../domain/repositories/food_repository.dart';
import '../../domain/repositories/ingredient_parser.dart';
import '../../domain/repositories/keyword_repository.dart';
import '../../domain/repositories/meal_plan_repository.dart';
import '../../domain/repositories/meal_type_repository.dart';
import '../../domain/repositories/recipe_page_reader.dart';
import '../../domain/repositories/recipe_picture_repository.dart';
import '../../domain/repositories/recipe_repository.dart';
import '../../domain/repositories/saved_filter_repository.dart';
import '../../domain/repositories/season_repository.dart';
import '../../domain/repositories/shopping_repository.dart';
import '../../domain/repositories/unit_repository.dart';
import '../../domain/repositories/user_picture_repository.dart';
import '../../domain/repositories/user_repository.dart';
import '../api/image_downloader.dart';
import '../api/tandoor_dio.dart';
import '../cache/book_cache.dart';
import '../cache/cook_log_cache.dart';
import '../cache/caching_book_repository.dart';
import '../cache/caching_cook_log_repository.dart';
import '../cache/caching_meal_plan_repository.dart';
import '../cache/caching_recipe_repository.dart';
import '../cache/caching_saved_filter_repository.dart';
import '../cache/caching_shopping_repository.dart';
import '../cache/meal_plan_cache.dart';
import '../cache/recipe_cache.dart';
import '../cache/saved_filter_cache.dart';
import '../cache/shopping_cache.dart';
import 'tandoor_book_repository.dart';
import 'tandoor_cook_log_repository.dart';
import 'tandoor_food_repository.dart';
import 'tandoor_ingredient_parser.dart';
import 'tandoor_keyword_repository.dart';
import 'tandoor_meal_plan_repository.dart';
import 'tandoor_meal_type_repository.dart';
import 'current_user.dart';
import 'tandoor_recipe_page_reader.dart';
import 'tandoor_recipe_picture_repository.dart';
import 'tandoor_recipe_repository.dart';
import 'tandoor_saved_filter_repository.dart';
import 'tandoor_season_repository.dart';
import 'tandoor_shopping_repository.dart';
import 'tandoor_unit_repository.dart';
import 'tandoor_user_picture_repository.dart';
import 'tandoor_user_repository.dart';
import 'user_files.dart';

/// The repositories for one logged-in [TandoorConnection], sharing one [Dio].
///
/// See [createTandoorDio] for [csrfToken], [onUnauthorized] and
/// [onReachable]. With a [cache], recipes fall back to it offline (see
/// [CachingRecipeRepository]); so do saved searches, meal plans, the
/// shopping list, books, the feed and cook histories with theirs. Planned
/// recipes are stored in [cache] too.
class TandoorRepositories {
  factory TandoorRepositories(
    TandoorConnection connection, {
    String? Function()? csrfToken,
    void Function()? onUnauthorized,
    void Function(bool reachable)? onReachable,
    RecipeCache? cache,
    SavedFilterCache? savedFilterCache,
    MealPlanCache? mealPlanCache,
    ShoppingCache? shoppingCache,
    BookCache? bookCache,
    CookLogCache? cookLogCache,
  }) {
    final dio = createTandoorDio(
      connection.serverUrl,
      token: connection.token,
      csrfToken: csrfToken,
      onUnauthorized: onUnauthorized,
      onReachable: onReachable,
    );
    // An empty interceptor list keeps the generated auth interceptors out;
    // the Dio already has ours.
    final client = api.TandoorApi(dio: dio, interceptors: const []);
    final apiClient = client.getApiApi();
    final currentUser = CurrentUser(apiClient);
    final cookLogs = TandoorCookLogRepository(
      apiClient,
      dio,
      currentUser: currentUser,
      storedRecipe: switch (cache) {
        final cache? => (id) async => (await cache.peek(id))?.summary,
        null => null,
      },
    );
    final savedFilters = TandoorSavedFilterRepository(
      apiClient,
      currentUser: currentUser,
    );
    final remoteRecipes = TandoorRecipeRepository(
      apiClient,
      dio: dio,
      lastCooked: cookLogs.lastCooked,
    );
    final images = ImageDownloader();
    final files = UserFiles(apiClient, dio);
    final cachingRecipes = switch (cache) {
      final cache? => CachingRecipeRepository(
        remoteRecipes,
        cache,
        downloadImage: images.download,
      ),
      null => null,
    };
    final users = TandoorUserRepository(apiClient, currentUser: currentUser);
    final mealPlans = TandoorMealPlanRepository(apiClient, dio);
    final shopping = TandoorShoppingRepository(apiClient, dio);
    final books = TandoorBookRepository(
      apiClient,
      dio,
      // The server's search: offline, the book cache answers instead.
      searchRecipes: remoteRecipes.search,
      currentUser: currentUser,
    );
    return TandoorRepositories._(
      dio,
      images,
      recipes: cachingRecipes ?? remoteRecipes,
      foods: TandoorFoodRepository(
        apiClient,
        dio,
        onDietChanged: remoteRecipes.forgetDiets,
      ),
      keywords: TandoorKeywordRepository(apiClient),
      units: TandoorUnitRepository(apiClient),
      ingredientParser: TandoorIngredientParser(apiClient),
      recipePages: TandoorRecipePageReader(dio),
      cookLogs: switch (cookLogCache) {
        final cache? => CachingCookLogRepository(cookLogs, cache),
        null => cookLogs,
      },
      books: switch (bookCache) {
        final cache? => CachingBookRepository(books, cache),
        null => books,
      },
      users: switch (cookLogCache) {
        final cache? => CachingUserRepository(users, cache),
        null => users,
      },
      userPictures: TandoorUserPictureRepository(files, currentUser),
      recipePictures: TandoorRecipePictureRepository(files, images),
      savedFilters: switch (savedFilterCache) {
        final cache? => CachingSavedFilterRepository(savedFilters, cache),
        null => savedFilters,
      },
      season: TandoorSeasonRepository(apiClient, currentUser: currentUser),
      mealPlans: switch (mealPlanCache) {
        final cache? => CachingMealPlanRepository(
          mealPlans,
          cache,
          storeRecipe: cachingRecipes?.keepOffline,
        ),
        null => mealPlans,
      },
      mealTypes: TandoorMealTypeRepository(apiClient),
      shopping: switch (shoppingCache) {
        final cache? => CachingShoppingRepository(shopping, cache),
        null => shopping,
      },
    );
  }

  TandoorRepositories._(
    this._dio,
    this._images, {
    required this.recipes,
    required this.foods,
    required this.keywords,
    required this.units,
    required this.ingredientParser,
    required this.recipePages,
    required this.cookLogs,
    required this.books,
    required this.users,
    required this.userPictures,
    required this.recipePictures,
    required this.savedFilters,
    required this.season,
    required this.mealPlans,
    required this.mealTypes,
    required this.shopping,
  });

  final Dio _dio;
  final ImageDownloader _images;
  final RecipeRepository recipes;
  final FoodRepository foods;
  final KeywordRepository keywords;
  final UnitRepository units;
  final IngredientParser ingredientParser;
  final RecipePageReader recipePages;
  final CookLogRepository cookLogs;
  final BookRepository books;
  final UserRepository users;
  final UserPictureRepository userPictures;
  final RecipePictureRepository recipePictures;
  final SavedFilterRepository savedFilters;
  final SeasonRepository season;
  final MealPlanRepository mealPlans;
  final MealTypeRepository mealTypes;
  final ShoppingRepository shopping;

  /// Cancels open requests and frees the connection pool.
  void close() {
    if (savedFilters case final CachingSavedFilterRepository cached) {
      cached.close();
    }
    if (mealPlans case final CachingMealPlanRepository cached) cached.close();
    if (shopping case final CachingShoppingRepository cached) cached.close();
    if (books case final CachingBookRepository cached) cached.close();
    if (cookLogs case final CachingCookLogRepository cached) cached.close();
    if (users case final CachingUserRepository cached) cached.close();
    _dio.close(force: true);
    _images.close();
  }
}
