import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/api/tandoor_dio.dart';
import '../data/cache/book_cache.dart';
import '../data/cache/cache_database.dart';
import '../data/cache/cook_log_cache.dart';
import '../data/cache/draft_cache.dart';
import '../data/cache/meal_plan_cache.dart';
import '../data/cache/pending_shopping_item_cache.dart';
import '../data/cache/recipe_cache.dart';
import '../data/cache/saved_filter_cache.dart';
import '../data/cache/shopping_cache.dart';
import '../data/cache/shopping_check_cache.dart';
import '../data/repositories/tandoor_auth_repository.dart';
import '../data/repositories/tandoor_repositories.dart';
import '../data/repositories/tandoor_server_repository.dart';
import '../domain/repositories/auth_repository.dart';
import '../domain/repositories/book_repository.dart';
import '../domain/repositories/cook_log_repository.dart';
import '../domain/repositories/draft_store.dart';
import '../domain/repositories/food_repository.dart';
import '../domain/repositories/ingredient_parser.dart';
import '../domain/repositories/keyword_repository.dart';
import '../domain/repositories/meal_plan_repository.dart';
import '../domain/repositories/meal_type_repository.dart';
import '../domain/repositories/offline_cache.dart';
import '../domain/repositories/recipe_page_reader.dart';
import '../domain/repositories/recipe_picture_repository.dart';
import '../domain/repositories/pending_shopping_items.dart';
import '../domain/repositories/recipe_repository.dart';
import '../domain/repositories/saved_filter_repository.dart';
import '../domain/repositories/server_repository.dart';
import '../domain/repositories/shopping_check_queue.dart';
import '../domain/repositories/season_repository.dart';
import '../domain/repositories/shopping_repository.dart';
import '../domain/repositories/unit_repository.dart';
import '../domain/repositories/user_picture_repository.dart';
import '../domain/repositories/user_repository.dart';
import '../domain/services/shopping_items.dart';
import '../l10n/l10n.dart';
import 'offline.dart';
import 'platform_providers.dart';
import 'session.dart';

part 'repository_providers.g.dart';

// Repositories for features. Tests override these with fakes.

@Riverpod(keepAlive: true)
ServerRepository serverRepository(Ref ref) => TandoorServerRepository();

@Riverpod(keepAlive: true)
AuthRepository authRepository(Ref ref) => TandoorAuthRepository(
  csrfToken: ref.watch(csrfTokenSourceProvider).read,
  cookieless: ref.watch(cookielessRequestsProvider),
);

/// The server and token of the current session.
///
/// Reading it throws while nobody is logged in; the router keeps every screen
/// that needs it behind login.
@Riverpod(keepAlive: true)
TandoorConnection tandoorConnection(Ref ref) {
  final session = ref.watch(sessionControllerProvider).value;
  if (session == null) {
    throw StateError('Not logged in to a Tandoor server.');
  }
  return TandoorConnection(session.serverUrl, session.token);
}

@Riverpod(keepAlive: true)
TandoorRepositories _tandoorRepositories(Ref ref) {
  final repositories = TandoorRepositories(
    ref.watch(tandoorConnectionProvider),
    csrfToken: ref.watch(csrfTokenSourceProvider).read,
    onUnauthorized: () {
      if (ref.mounted) {
        ref.read(sessionControllerProvider.notifier).checkToken();
      }
    },
    onReachable: (reachable) {
      if (ref.mounted) {
        ref.read(isOfflineProvider.notifier).reportServerReachable(reachable);
      }
    },
    cache: ref.watch(_recipeCacheProvider),
    savedFilterCache: SavedFilterCache(ref.watch(_cacheDatabaseProvider)),
    mealPlanCache: MealPlanCache(ref.watch(_cacheDatabaseProvider)),
    shoppingCache: ShoppingCache(ref.watch(_cacheDatabaseProvider)),
    bookCache: BookCache(ref.watch(_cacheDatabaseProvider)),
    cookLogCache: CookLogCache(ref.watch(_cacheDatabaseProvider)),
  );
  ref.onDispose(repositories.close);
  return repositories;
}

@Riverpod(keepAlive: true)
RecipeRepository recipeRepository(Ref ref) =>
    ref.watch(_tandoorRepositoriesProvider).recipes;

@Riverpod(keepAlive: true)
FoodRepository foodRepository(Ref ref) =>
    ref.watch(_tandoorRepositoriesProvider).foods;

/// Non-food items on the shopping list, kept in the shopping items group
/// (docs/TANDOOR_API.md#shopping-items). One per session: it remembers the
/// group and what it learned of the food tree.
@Riverpod(keepAlive: true)
ShoppingItems shoppingItems(Ref ref) => ShoppingItems(
  ref.watch(foodRepositoryProvider),
  // The group has the name of the language of the device that created it.
  groupNames: [
    for (final locale in AppLocalizations.supportedLocales) ...[
      lookupAppLocalizations(locale).shoppingItemsGroupName,
      lookupAppLocalizations(locale).shoppingItemsGroupNameTaken,
    ],
  ],
);

/// The foods as ingredients, for the recipe editor and the search: without
/// the shopping items group and its children.
@Riverpod(keepAlive: true)
FoodRepository ingredientFoods(Ref ref) => IngredientFoods(
  ref.watch(foodRepositoryProvider),
  ref.watch(shoppingItemsProvider),
);

@Riverpod(keepAlive: true)
KeywordRepository keywordRepository(Ref ref) =>
    ref.watch(_tandoorRepositoriesProvider).keywords;

@Riverpod(keepAlive: true)
UnitRepository unitRepository(Ref ref) =>
    ref.watch(_tandoorRepositoriesProvider).units;

@Riverpod(keepAlive: true)
IngredientParser ingredientParser(Ref ref) =>
    ref.watch(_tandoorRepositoriesProvider).ingredientParser;

@Riverpod(keepAlive: true)
RecipePageReader recipePageReader(Ref ref) =>
    ref.watch(_tandoorRepositoriesProvider).recipePages;

@Riverpod(keepAlive: true)
CookLogRepository cookLogRepository(Ref ref) =>
    ref.watch(_tandoorRepositoriesProvider).cookLogs;

@Riverpod(keepAlive: true)
BookRepository bookRepository(Ref ref) =>
    ref.watch(_tandoorRepositoriesProvider).books;

@Riverpod(keepAlive: true)
UserRepository userRepository(Ref ref) =>
    ref.watch(_tandoorRepositoriesProvider).users;

@Riverpod(keepAlive: true)
RecipePictureRepository recipePictureRepository(Ref ref) =>
    ref.watch(_tandoorRepositoriesProvider).recipePictures;

@Riverpod(keepAlive: true)
UserPictureRepository userPictureRepository(Ref ref) =>
    ref.watch(_tandoorRepositoriesProvider).userPictures;

@Riverpod(keepAlive: true)
SavedFilterRepository savedFilterRepository(Ref ref) =>
    ref.watch(_tandoorRepositoriesProvider).savedFilters;

@Riverpod(keepAlive: true)
SeasonRepository seasonRepository(Ref ref) =>
    ref.watch(_tandoorRepositoriesProvider).season;

@Riverpod(keepAlive: true)
MealPlanRepository mealPlanRepository(Ref ref) =>
    ref.watch(_tandoorRepositoriesProvider).mealPlans;

@Riverpod(keepAlive: true)
MealTypeRepository mealTypeRepository(Ref ref) =>
    ref.watch(_tandoorRepositoriesProvider).mealTypes;

@Riverpod(keepAlive: true)
ShoppingRepository shoppingRepository(Ref ref) =>
    ref.watch(_tandoorRepositoriesProvider).shopping;

@Riverpod(keepAlive: true)
CacheDatabase _cacheDatabase(Ref ref) {
  final database = CacheDatabase.open();
  ref.onDispose(() => unawaited(database.close()));
  return database;
}

@Riverpod(keepAlive: true)
RecipeCache _recipeCache(Ref ref) =>
    RecipeCache(ref.watch(_cacheDatabaseProvider));

/// Recipes and images stored for offline use. Kept across sessions until
/// logout clears it.
@Riverpod(keepAlive: true)
OfflineCache offlineCache(Ref ref) => ref.watch(_recipeCacheProvider);

/// The recipe editor's unsaved drafts, in the offline cache's database.
/// Kept across sessions until logout clears them.
@Riverpod(keepAlive: true)
DraftStore draftStore(Ref ref) => DraftCache(ref.watch(_cacheDatabaseProvider));

/// The shopping check-offs made offline and not sent yet, in the offline
/// cache's database, for the session's server. One per session, like the
/// repositories: logout clears them; a session ended because the token was
/// rejected leaves them to the next login to the same server.
@Riverpod(keepAlive: true)
ShoppingCheckQueue shoppingCheckQueue(Ref ref) {
  // First: without a session, this throws before the database is opened.
  final server = ref.watch(tandoorConnectionProvider).serverUrl;
  return ShoppingCheckCache(ref.watch(_cacheDatabaseProvider), server: server);
}

/// Items added to the shopping list still to be sent, on the device; per
/// session like the [shoppingCheckQueue].
@Riverpod(keepAlive: true)
PendingShoppingItems pendingShoppingItems(Ref ref) {
  final server = ref.watch(tandoorConnectionProvider).serverUrl;
  return PendingShoppingItemCache(
    ref.watch(_cacheDatabaseProvider),
    server: server,
  );
}
