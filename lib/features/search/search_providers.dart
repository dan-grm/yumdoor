import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/offline.dart';
import '../../app/repository_providers.dart';
import '../../core/cancellation.dart';
import '../../core/failures.dart';
import '../../domain/models/food.dart';
import '../../domain/models/keyword.dart';
import '../../domain/models/recipe_book.dart';
import '../../domain/models/recipe_match.dart';
import '../../domain/models/recipe_query.dart';
import '../../domain/models/saved_filter.dart';
import '../../domain/models/unit.dart';
import '../../domain/models/user_ref.dart';
import '../../domain/services/shopping_items.dart';
import '../../domain/services/universal_search.dart';
import '../common/reload_online.dart';

part 'search_providers.g.dart';

/// Recipes per request while scrolling through results.
const searchPageSize = 25;

/// How long typing has to pause before the search or a picker asks the server.
const searchDebounce = Duration(milliseconds: 300);

/// Suggestions shown in the food, unit and keyword pickers.
const _suggestionLimit = 20;

/// The results loaded so far for a search.
class RecipeResults {
  const RecipeResults({
    required this.items,
    required this.totalCount,
    required this.hasMore,
    this.fromCache = false,
    this.loadingMore = false,
    this.loadMoreError,
  });

  final List<RecipeMatch> items;

  /// The number of results over all pages.
  final int totalCount;
  final bool hasMore;

  /// The server couldn't be reached; these are matching recipes from the
  /// offline cache.
  final bool fromCache;

  /// Whether the next page is being loaded.
  final bool loadingMore;

  /// Why the next page failed to load; [SearchResults.loadMore] retries.
  final Failure? loadMoreError;
}

/// Searches names, ingredients and keywords at once.
@riverpod
UniversalSearch universalSearch(Ref ref) => UniversalSearch(
  recipes: ref.watch(recipeRepositoryProvider),
  foods: ref.watch(ingredientFoodsProvider),
  keywords: ref.watch(keywordRepositoryProvider),
);

/// Changes whenever recipes were added to or removed from a book
/// (`bookContentsChanged`), so searches in books run again.
@Riverpod(keepAlive: true)
Object bookContents(Ref ref) => Object();

/// Results for [query], one page at a time.
///
/// A new query is a new provider; the old one is disposed and its requests
/// cancelled, so a slow answer to an old query can't replace a newer one.
@Riverpod(retry: _noRetry)
class SearchResults extends _$SearchResults {
  late RecipeSearch _search;

  @override
  Future<RecipeResults> build(RecipeQuery query) async {
    if (query.bookIds.isNotEmpty) ref.watch(bookContentsProvider);
    final cancel = CancelSignal();
    ref.onDispose(cancel.cancel);
    final search = _search = ref
        .watch(universalSearchProvider)
        .start(query, pageSize: searchPageSize, cancel: cancel);
    final page = await search.next();
    if (page.fromCache) {
      // Ask the server again as soon as it may answer.
      ref.listen(isOfflineProvider, (_, offline) {
        if (!offline) ref.invalidateSelf();
      });
    }
    return RecipeResults(
      items: page.items,
      totalCount: page.totalCount,
      hasMore: page.hasMore,
      fromCache: page.fromCache,
    );
  }

  /// Appends the next page. Does nothing while one is loading or when there
  /// is none.
  Future<void> loadMore() async {
    final current = state.value;
    // While the search reloads (e.g. back online), the next page would come
    // from the new search before its first page.
    if (current == null ||
        state.isLoading ||
        !current.hasMore ||
        current.loadingMore) {
      return;
    }
    state = AsyncData(
      RecipeResults(
        items: current.items,
        totalCount: current.totalCount,
        hasMore: true,
        fromCache: current.fromCache,
        loadingMore: true,
      ),
    );
    final search = _search;
    try {
      final page = await search.next();
      if (!identical(search, _search) || !ref.mounted) return;
      state = AsyncData(
        RecipeResults(
          items: [...current.items, ...page.items],
          totalCount: page.totalCount,
          hasMore: page.hasMore,
          fromCache: page.fromCache,
        ),
      );
    } on Failure catch (failure) {
      if (!identical(search, _search) || !ref.mounted) return;
      if (failure is CancelledFailure) return;
      state = AsyncData(
        RecipeResults(
          items: current.items,
          totalCount: current.totalCount,
          hasMore: true,
          fromCache: current.fromCache,
          loadMoreError: failure,
        ),
      );
    }
  }
}

/// A food by id, for the label of a filter chip opened from a link.
@Riverpod(retry: _noRetry)
Future<Food> food(Ref ref, int id) =>
    ref.watch(foodRepositoryProvider).fetchFood(id);

/// A keyword by id, for the label of a filter chip opened from a link.
@Riverpod(retry: _noRetry)
Future<Keyword> keyword(Ref ref, int id) =>
    ref.watch(keywordRepositoryProvider).fetchKeyword(id);

/// Foods matching what was typed into the food picker.
@Riverpod(retry: _noRetry)
Future<List<Food>> foodSuggestions(Ref ref, String query) {
  final cancel = CancelSignal();
  ref.onDispose(cancel.cancel);
  return ref
      .watch(ingredientFoodsProvider)
      .autocomplete(query, limit: _suggestionLimit, cancel: cancel);
}

/// A food for the shopping list: one Tandoor has, or only the [name] of a new
/// one.
typedef ItemFood = ({String name, Food? food});

/// Foods and shopping items matching what was typed into the shopping
/// list's food picker, without the group of the shopping items itself.
@Riverpod(retry: _noRetry)
Future<List<ItemFood>> itemSuggestions(Ref ref, String query) async {
  final cancel = CancelSignal();
  ref.onDispose(cancel.cancel);
  final foods = await ref
      .watch(foodRepositoryProvider)
      .autocomplete(query, limit: _suggestionLimit, cancel: cancel);
  return [
    for (final food in foods)
      if (!ShoppingItems.isGroup(food)) (name: food.name, food: food),
  ];
}

/// Keywords matching what was typed into the keyword picker.
@Riverpod(retry: _noRetry)
Future<List<Keyword>> keywordSuggestions(Ref ref, String query) {
  final cancel = CancelSignal();
  ref.onDispose(cancel.cancel);
  return ref
      .watch(keywordRepositoryProvider)
      .autocomplete(query, limit: _suggestionLimit, cancel: cancel);
}

/// Units matching what was typed into the editor's unit picker.
@Riverpod(retry: _noRetry)
Future<List<Unit>> unitSuggestions(Ref ref, String query) {
  final cancel = CancelSignal();
  ref.onDispose(cancel.cancel);
  return ref
      .watch(unitRepositoryProvider)
      .autocomplete(query, limit: _suggestionLimit, cancel: cancel);
}

/// The user's recipe books, for the book filter and its chips; offline, as
/// last read, if they were.
@Riverpod(retry: _noRetry)
Future<List<RecipeBook>> recipeBooks(Ref ref) async {
  final list = await reloadOnline(
    ref,
    ref.watch(bookRepositoryProvider).books(),
  );
  if (list.cachedAt != null) reloadWhenOnline(ref);
  return list.books;
}

/// The members of the space, for the created-by filter and its chip.
@Riverpod(retry: _noRetry)
Future<List<UserRef>> spaceUsers(Ref ref) =>
    reloadOnline(ref, ref.watch(userRepositoryProvider).users());

/// The user's saved searches and those shared with them, by name. Offline,
/// the list as last loaded.
@Riverpod(retry: _noRetry)
Future<List<SavedFilter>> savedFilters(Ref ref) async {
  final filters = await reloadOnline(
    ref,
    ref.watch(savedFilterRepositoryProvider).savedFilters(),
  );
  // From the offline cache: the server's list replaces it once it answers.
  if (ref.read(isOfflineProvider)) {
    ref.listen(isOfflineProvider, (_, offline) {
      if (!offline) ref.invalidateSelf();
    });
  }
  return filters;
}

Duration? _noRetry(int retryCount, Object error) => null;
