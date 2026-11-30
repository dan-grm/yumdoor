import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/repository_providers.dart';
import '../../core/cancellation.dart';
import '../../core/failures.dart';
import '../../domain/models/recipe_book.dart';
import '../../domain/models/recipe_query.dart';
import '../../domain/models/recipe_summary.dart';
import '../../domain/repositories/book_repository.dart';
import '../../domain/services/universal_search.dart';
import '../common/reload_online.dart';
import '../search/search_providers.dart';

part 'book_providers.g.dart';

/// The books the user owns or that are shared with them, in the order
/// Tandoor gives.
///
/// Failures are shown with a retry button instead of retrying on their own.
@Riverpod(retry: _noRetry)
Future<List<RecipeBook>> books(Ref ref) =>
    reloadOnline(ref, ref.watch(bookRepositoryProvider).books());

/// How many recipes [book] holds. Read per tile, when it is built, so a
/// long list of books doesn't start all its counts at once; kept while the
/// tile scrolls out of view, and read again by pull to refresh.
@Riverpod(keepAlive: true, retry: _noRetry)
Future<int> bookRecipeCount(Ref ref, RecipeBook book) =>
    reloadOnline(ref, ref.watch(bookRepositoryProvider).recipeCount(book));

/// The recipes of a book loaded so far.
class BookRecipesState {
  const BookRecipesState({
    required this.items,
    required this.hasMore,
    this.entryIds = const {},
    this.loadingMore = false,
    this.loadMoreError,
  });

  final List<RecipeSummary> items;
  final bool hasMore;

  /// The ids of the recipes among [items] that were added to the book, as
  /// opposed to those only its saved search finds. Only these can be removed.
  final Set<int> entryIds;
  final bool loadingMore;

  /// Why the next page failed to load; [BookRecipes.loadMore] retries.
  final Failure? loadMoreError;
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
      ref.read(bookRepositoryProvider),
      book.isDynamic
          ? ref
                .watch(universalSearchProvider)
                .start(
                  RecipeQuery(savedSearchOfBook: book.id),
                  pageSize: searchPageSize,
                  cancel: cancel,
                )
          : null,
    );
    await reloadOnline(ref, paging.loadPage());
    return paging.state();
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
    state = AsyncData(paging.state(failure));
  }
}

/// Where the loading of one book has got to: the added recipes by page, then
/// the saved search.
class _Paging {
  _Paging(this._book, this._repository, this._search);

  final RecipeBook _book;
  final BookRepository _repository;
  final RecipeSearch? _search;
  final _loaded = <RecipeSummary>[];
  final _seen = <int>{};
  final _entryIds = <int>{};
  var _entryPage = 1;
  var _entriesDone = false;
  var _searchDone = false;

  bool get _hasMore => !_entriesDone || (_search != null && !_searchDone);

  BookRecipesState state([Failure? failure]) => BookRecipesState(
    items: [..._loaded],
    hasMore: _hasMore,
    entryIds: {..._entryIds},
    loadMoreError: failure,
  );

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
        final page = await _search!.next();
        _searchDone = !page.hasMore;
        for (final match in page.items) {
          if (_seen.add(match.recipe.id)) _loaded.add(match.recipe);
        }
      }
    }
  }
}

Duration? _noRetry(int retryCount, Object error) => null;
