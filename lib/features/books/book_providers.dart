import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/repository_providers.dart';
import '../../core/cancellation.dart';
import '../../core/failures.dart';
import '../../domain/models/recipe_book.dart';
import '../../domain/models/recipe_query.dart';
import '../../domain/models/recipe_summary.dart';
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
    this.loadingMore = false,
    this.loadMoreError,
  });

  final List<RecipeSummary> items;
  final bool hasMore;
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
  final _loaded = <RecipeSummary>[];
  final _seen = <int>{};
  var _entryPage = 1;
  var _entriesDone = false;
  RecipeSearch? _search;
  var _searchDone = false;
  late RecipeBook _book;

  bool get _hasMore => !_entriesDone || (_book.isDynamic && !_searchDone);

  @override
  Future<BookRecipesState> build(RecipeBook book) async {
    _book = book;
    final cancel = CancelSignal();
    ref.onDispose(cancel.cancel);
    _search = book.isDynamic
        ? ref
              .watch(universalSearchProvider)
              .start(
                RecipeQuery(savedSearchOfBook: book.id),
                pageSize: searchPageSize,
                cancel: cancel,
              )
        : null;
    await reloadOnline(ref, _loadPage());
    return BookRecipesState(items: [..._loaded], hasMore: _hasMore);
  }

  /// Loads requests until a page is full or nothing is left. What arrived
  /// before a failure is kept in [_loaded], so the retry carries on after it.
  Future<void> _loadPage() async {
    final target = _loaded.length + searchPageSize;
    final repository = ref.read(bookRepositoryProvider);
    while (_loaded.length < target && _hasMore) {
      if (!_entriesDone) {
        final page = await repository.addedRecipes(
          _book.id,
          page: _entryPage,
          pageSize: searchPageSize,
        );
        _entryPage += 1;
        _entriesDone = !page.hasMore;
        for (final recipe in page.items) {
          if (_seen.add(recipe.id)) _loaded.add(recipe);
        }
      } else {
        final page = await _search!.next();
        _searchDone = !page.hasMore;
        for (final match in page.items) {
          if (_seen.add(match.recipe.id)) _loaded.add(match.recipe);
        }
      }
    }
  }

  /// Appends the next page. Does nothing while one is loading or when there
  /// is none.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null ||
        state.isLoading ||
        !current.hasMore ||
        current.loadingMore) {
      return;
    }
    state = AsyncData(
      BookRecipesState(items: current.items, hasMore: true, loadingMore: true),
    );
    Failure? failure;
    try {
      await _loadPage();
    } on Failure catch (e) {
      failure = e;
    }
    if (!ref.mounted || failure is CancelledFailure) return;
    state = AsyncData(
      BookRecipesState(
        items: [..._loaded],
        hasMore: _hasMore,
        loadMoreError: failure,
      ),
    );
  }
}

Duration? _noRetry(int retryCount, Object error) => null;
