import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/repository_providers.dart';
import '../../core/cancellation.dart';
import '../../core/failures.dart';
import '../../domain/models/recipe_book.dart';
import '../../domain/models/recipe_query.dart';
import '../../domain/models/recipe_summary.dart';
import '../../domain/models/result_page.dart';
import '../../domain/repositories/book_repository.dart';
import '../common/reload_online.dart';
import '../search/search_providers.dart';

part 'book_providers.g.dart';

/// The books the user owns or that are shared with them, in the order
/// Tandoor gives; offline, as last read, if they were
/// ([RecipeBookList.cachedAt]).
///
/// Failures are shown with a retry button instead of retrying on their own.
@Riverpod(retry: _noRetry)
Future<RecipeBookList> books(Ref ref) async {
  final books = await reloadOnline(
    ref,
    ref.watch(bookRepositoryProvider).books(),
  );
  if (books.cachedAt != null) reloadWhenOnline(ref);
  return books;
}

/// The ids of the recipes stored for offline use, to tell which recipes of
/// a book shown from the offline cache open. Read when such a book is shown.
@Riverpod(retry: _noRetry)
Future<Set<int>> storedRecipeIds(Ref ref) =>
    ref.watch(offlineCacheProvider).recipeIds();

/// How many recipes [book] holds. Read per tile, when it is built, so a
/// long list of books doesn't start all its counts at once; kept while the
/// tile scrolls out of view, and read again by pull to refresh.
@Riverpod(keepAlive: true, retry: _noRetry)
Future<int> bookRecipeCount(Ref ref, RecipeBook book) async {
  final count = await reloadOnline(
    ref,
    ref.watch(bookRepositoryProvider).recipeCount(book),
  );
  // The count as last read: read again once the server answers.
  // Not after a mere timeout: every tile would ask again every few seconds.
  if (count.cachedAt != null) reloadWhenOnline(ref, retryAfterTimeout: false);
  return count.count;
}

/// The books the recipe [recipeId] was added to; offline, as last read, if
/// they were ([RecipeBookList.cachedAt]). Not the dynamic books whose saved
/// search finds it.
@Riverpod(retry: _noRetry)
Future<RecipeBookList> booksOfRecipe(Ref ref, int recipeId) async {
  final books = await reloadOnline(
    ref,
    ref.watch(bookRepositoryProvider).booksContaining(recipeId),
  );
  if (books.cachedAt != null) reloadWhenOnline(ref);
  return books;
}

/// How many pictures [bookCovers] gives at most.
const bookCoverCount = 4;

/// Pictures of the first recipes of [book] that have one, up to
/// [bookCoverCount]. Reads the pages the book's screen reads, so they come
/// from its offline copy, too.
@Riverpod(keepAlive: true, retry: _noRetry)
Future<List<Uri>> bookCovers(Ref ref, RecipeBook book) async {
  final repository = ref.watch(bookRepositoryProvider);
  final images = <Uri>{};
  Future<void> add(Future<ResultPage<RecipeSummary>> page) async {
    final recipes = await reloadOnline(ref, page);
    if (recipes.cachedAt != null) {
      reloadWhenOnline(ref, retryAfterTimeout: false);
    }
    images.addAll([for (final recipe in recipes.items) ?recipe.image]);
  }

  await add(repository.addedRecipes(book.id, pageSize: searchPageSize));
  if (images.length < bookCoverCount && book.isDynamic) {
    try {
      await add(repository.foundRecipes(book.id, pageSize: searchPageSize));
    } on Failure catch (failure) {
      // Better some pictures than none.
      if (images.isEmpty) rethrow;
      if (failure is OfflineFailure) {
        reloadWhenOnline(ref, retryAfterTimeout: false);
      }
    }
  }
  return images.take(bookCoverCount).toList();
}

/// Reads again what depends on which recipes the books hold.
void bookContentsChanged(ProviderContainer container) => container
  ..invalidate(booksOfRecipeProvider)
  ..invalidate(bookRecipesProvider)
  ..invalidate(bookCoversProvider)
  ..invalidate(bookRecipeCountProvider)
  ..invalidate(bookContentsProvider);

/// The ids of all recipes added to the book [bookId], as opposed to those only
/// its saved search finds. For recipes found by a search, which doesn't say.
@Riverpod(retry: _noRetry)
Future<Set<int>> bookEntryIds(Ref ref, int bookId) =>
    _allIds(ref, RecipeQuery(bookIds: {bookId}));

/// The ids of all recipes the saved search of the book [bookId] finds, added
/// to it or not; none for a book without one.
@Riverpod(retry: _noRetry)
Future<Set<int>> bookFoundIds(Ref ref, int bookId) =>
    _allIds(ref, RecipeQuery(savedSearchOfBook: bookId));

Future<Set<int>> _allIds(Ref ref, RecipeQuery query) async {
  ref.watch(bookContentsProvider);
  final cancel = CancelSignal();
  ref.onDispose(cancel.cancel);
  final repository = ref.watch(recipeRepositoryProvider);
  final ids = <int>{};
  for (var page = 1; ; page++) {
    final ResultPage<RecipeSummary> found;
    try {
      found = await reloadOnline(
        ref,
        repository.search(
          query,
          page: page,
          pageSize: _entryIdsPageSize,
          cancel: cancel,
        ),
      );
    } on NotFoundFailure {
      // Recipes were removed since the last page, which is gone now.
      if (page == 1) rethrow;
      return ids;
    }
    if (found.fromCache) {
      // Not known offline.
      reloadWhenOnline(ref);
      throw const OfflineFailure();
    }
    ids.addAll([for (final recipe in found.items) recipe.id]);
    if (!found.hasMore) return ids;
  }
}

/// The most recipes Tandoor gives per request.
const _entryIdsPageSize = 100;

/// The recipes of a book loaded so far.
class BookRecipesState {
  const BookRecipesState({
    required this.items,
    required this.hasMore,
    this.entryIds = const {},
    this.loadingMore = false,
    this.loadMoreError,
    this.cachedAt,
  });

  final List<RecipeSummary> items;
  final bool hasMore;

  /// The ids of the recipes among [items] that were added to the book, as
  /// opposed to those only its saved search finds. Only these can be removed.
  final Set<int> entryIds;
  final bool loadingMore;

  /// Why the next page failed to load; [BookRecipes.loadMore] retries.
  final Failure? loadMoreError;

  /// When the oldest of the pages shown from the offline cache was read
  /// ([ResultPage.cachedAt]); `null` if all were read just now.
  final DateTime? cachedAt;
}

/// The recipes of [book], one page at a time: first the ones added to it, in
/// the order they were added, then, for a dynamic book, those its saved
/// search finds (by name) that weren't added.
///
/// A page is [searchPageSize] recipes or a little more; where the saved
/// search finds recipes that were added too, those are left out.
@Riverpod(retry: _noRetry)
class BookRecipes extends _$BookRecipes {
  /// The paging of the current build. A refresh starts a new one, so a page
  /// still loading for the old one can't change what the new one shows.
  _Paging? _paging;

  @override
  Future<BookRecipesState> build(RecipeBook book) async {
    final cancel = CancelSignal();
    ref.onDispose(cancel.cancel);
    final paging = _paging = _Paging(
      book,
      ref.watch(bookRepositoryProvider),
      cancel,
    );
    try {
      await reloadOnline(ref, paging.loadPage());
    } on OfflineFailure catch (failure) {
      // Offline, part of the book may be stored (a dynamic book's added
      // recipes, but not what its saved search found): show that, with the
      // rest failing like a next page.
      if (!paging.hasItems) rethrow;
      reloadWhenOnline(ref, retryAfterTimeout: false);
      return paging.state(failure);
    }
    final state = paging.state();
    // Not after a mere timeout, which would take the user back to the first
    // page every few seconds while the server is slow: the book says it is
    // offline, and pull to refresh reads it again.
    if (state.cachedAt != null) {
      reloadWhenOnline(ref, retryAfterTimeout: false);
    }
    return state;
  }

  /// Appends the next page. Does nothing while one is loading or when there
  /// is none.
  Future<void> loadMore() async {
    final current = state.value;
    final paging = _paging;
    if (paging == null ||
        current == null ||
        state.isLoading ||
        !current.hasMore ||
        current.loadingMore) {
      return;
    }
    state = AsyncData(
      BookRecipesState(
        items: current.items,
        hasMore: true,
        entryIds: current.entryIds,
        loadingMore: true,
        cachedAt: current.cachedAt,
      ),
    );
    Failure? failure;
    try {
      await paging.loadPage();
    } on Failure catch (e) {
      failure = e;
    }
    if (!ref.mounted || !identical(paging, _paging)) return;
    if (failure is CancelledFailure) return;
    final next = paging.state(failure);
    // The first page from the offline cache: load the book again once the
    // server answers, as for one built from the cache.
    // Not after a mere timeout: that would collapse the book to its first
    // page every few seconds.
    if (current.cachedAt == null && next.cachedAt != null) {
      reloadWhenOnline(ref, retryAfterTimeout: false);
    }
    state = AsyncData(next);
  }
}

/// Where the loading of one book has got to: the added recipes by page, then
/// those its saved search finds.
class _Paging {
  _Paging(this._book, this._repository, this._cancel);

  final RecipeBook _book;
  final BookRepository _repository;
  final CancelSignal _cancel;
  final _loaded = <RecipeSummary>[];
  final _seen = <int>{};
  final _entryIds = <int>{};
  var _entryPage = 1;
  var _entriesDone = false;
  var _foundPage = 1;
  var _foundDone = false;
  DateTime? _cachedAt;

  bool get hasItems => _loaded.isNotEmpty;

  bool get _hasMore => !_entriesDone || (_book.isDynamic && !_foundDone);

  BookRecipesState state([Failure? failure]) => BookRecipesState(
    items: [..._loaded],
    hasMore: _hasMore,
    entryIds: {..._entryIds},
    loadMoreError: failure,
    cachedAt: _cachedAt,
  );

  void _noteCached(ResultPage<RecipeSummary> page) {
    if (page.cachedAt case final at?) {
      if (_cachedAt == null || at.isBefore(_cachedAt!)) _cachedAt = at;
    }
  }

  /// Loads requests until a page is full or nothing is left. What arrived
  /// before a failure is kept, so the retry carries on after it.
  Future<void> loadPage() async {
    final target = _loaded.length + searchPageSize;
    while (_loaded.length < target && _hasMore) {
      if (!_entriesDone) {
        try {
          final page = await _repository.addedRecipes(
            _book.id,
            page: _entryPage,
            pageSize: searchPageSize,
          );
          _noteCached(page);
          _entriesDone = !page.hasMore;
          for (final recipe in page.items) {
            _entryIds.add(recipe.id);
            if (_seen.add(recipe.id)) _loaded.add(recipe);
          }
        } on NotFoundFailure {
          // Recipes were removed since the last page, which is gone now.
          if (_entryPage == 1) rethrow;
          _entriesDone = true;
        }
        _entryPage += 1;
      } else {
        try {
          final page = await _repository.foundRecipes(
            _book.id,
            page: _foundPage,
            pageSize: searchPageSize,
            cancel: _cancel,
          );
          _noteCached(page);
          _foundDone = !page.hasMore;
          for (final recipe in page.items) {
            if (_seen.add(recipe.id)) _loaded.add(recipe);
          }
        } on NotFoundFailure {
          // Recipes were deleted since the last page, which is gone now.
          if (_foundPage == 1) rethrow;
          _foundDone = true;
        }
        _foundPage += 1;
      }
    }
  }
}

Duration? _noRetry(int retryCount, Object error) => null;
