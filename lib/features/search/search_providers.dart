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
import '../../domain/repositories/food_repository.dart';
import '../../domain/repositories/keyword_repository.dart';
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
    this.unclearCount = 0,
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

  /// How many recipes were left out as it isn't known whether they suit the
  /// diet searched for.
  final int unclearCount;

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

  /// With [forBook], finds what a dynamic book with this search holds.
  @override
  Future<RecipeResults> build(RecipeQuery query, {bool forBook = false}) async {
    if (query.bookIds.isNotEmpty) ref.watch(bookContentsProvider);
    final cancel = CancelSignal();
    ref.onDispose(cancel.cancel);
    final search = _search = ref
        .watch(universalSearchProvider)
        .start(
          query,
          pageSize: searchPageSize,
          asSaved: forBook,
          cancel: cancel,
        );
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
      unclearCount: page.unclear.length,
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
        unclearCount: current.unclearCount,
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
          unclearCount: page.unclear.length,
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
          unclearCount: current.unclearCount,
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

/// Foods or keywords per request while scrolling through a filter's list.
const _filterPageSize = 50;

/// What a filter sheet lists.
enum FilterKind { food, keyword }

/// A food or keyword to filter by.
typedef FilterOption = ({int id, String name});

/// The foods or keywords loaded so far for a filter's list.
class FilterOptionList {
  const FilterOptionList({
    required this.items,
    required this.hasMore,
    this.loadMoreError,
  });

  final List<FilterOption> items;
  final bool hasMore;

  /// Why the next page failed to load; [FilterOptions.loadMore] retries.
  final Failure? loadMoreError;
}

/// All foods or keywords matching what was typed, one page at a time.
@Riverpod(retry: _noRetry)
class FilterOptions extends _$FilterOptions {
  late FoodRepository _foods;
  late KeywordRepository _keywords;
  late CancelSignal _cancel;
  var _page = 0;
  var _loading = false;

  @override
  Future<FilterOptionList> build(FilterKind kind, String query) {
    _foods = ref.watch(ingredientFoodsProvider);
    _keywords = ref.watch(keywordRepositoryProvider);
    _cancel = CancelSignal();
    ref.onDispose(_cancel.cancel);
    _page = 0;
    _loading = false;
    return _next(const []);
  }

  /// [before] and the next page. One without anything new, as all of it is
  /// left out or known already, is followed by another.
  Future<FilterOptionList> _next(List<FilterOption> before) async {
    final known = {for (final option in before) option.id};
    final cancel = _cancel;
    while (true) {
      final page = _page + 1;
      final (options, hasMore) = switch (kind) {
        FilterKind.food =>
          await _foods
              .list(
                query,
                page: page,
                pageSize: _filterPageSize,
                cancel: cancel,
              )
              .then(
                (found) => (
                  [for (final f in found.items) (id: f.id, name: f.name)],
                  found.hasMore,
                ),
              ),
        FilterKind.keyword =>
          await _keywords
              .list(
                query,
                page: page,
                pageSize: _filterPageSize,
                cancel: cancel,
              )
              .then(
                (found) => (
                  [for (final k in found.items) (id: k.id, name: k.name)],
                  found.hasMore,
                ),
              ),
      };
      if (cancel.isCancelled) throw const CancelledFailure();
      _page = page;
      final added = options.where((option) => known.add(option.id)).toList();
      if (added.isNotEmpty || !hasMore) {
        return FilterOptionList(items: [...before, ...added], hasMore: hasMore);
      }
    }
  }

  /// Appends the next page. Does nothing while one is loading or when there
  /// is none.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || state.isLoading || !current.hasMore || _loading) {
      return;
    }
    _loading = true;
    final cancel = _cancel;
    if (current.loadMoreError != null) {
      state = AsyncData(FilterOptionList(items: current.items, hasMore: true));
    }
    FilterOptionList result;
    try {
      result = await _next(current.items);
    } on Failure catch (failure) {
      result = FilterOptionList(
        items: current.items,
        // Fewer than there were: something was deleted meanwhile.
        hasMore: failure is! NotFoundFailure,
        loadMoreError: failure is NotFoundFailure ? null : failure,
      );
    }
    if (cancel.isCancelled || !ref.mounted) return;
    _loading = false;
    state = AsyncData(result);
  }
}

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

/// The most words [itemSuggestions] searches one by one, and the fewest
/// characters of such a word.
const _maxItemWords = 3;
const _minItemWordLength = 3;

/// Foods and shopping items matching what was typed into the shopping
/// list's food picker, without the group of the shopping items itself.
///
/// Below those with the whole text in their name come those with one of its
/// words, the longest word first: "Dose Tomatenstücke" also finds
/// "Tomatenstücke".
@Riverpod(retry: _noRetry)
Future<List<ItemFood>> itemSuggestions(Ref ref, String query) async {
  final cancel = CancelSignal();
  ref.onDispose(cancel.cancel);
  final repository = ref.watch(foodRepositoryProvider);
  final items = ref.watch(shoppingItemsProvider);
  final words = query.split(RegExp(r'\s+'));
  final long = {
    for (final word in words)
      if (word.length >= _minItemWordLength) word,
  }.toList()..sort((a, b) => b.length.compareTo(a.length));
  final found = await Future.wait([
    for (final text in [
      query,
      if (words.length > 1) ...long.take(_maxItemWords),
    ])
      repository.autocomplete(text, limit: _suggestionLimit, cancel: cancel),
  ]);
  final foods = await items.withoutNotes([
    for (final food in found.expand((foods) => foods))
      if (!ShoppingItems.isGroup(food)) food,
  ]);
  return [
    for (final food in foods.take(_suggestionLimit))
      (name: food.name, food: food),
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
