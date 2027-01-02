import 'dart:async';

import '../../core/cancellation.dart';
import '../../core/failures.dart';
import '../../domain/models/recipe_book.dart';
import '../../domain/models/recipe_summary.dart';
import '../../domain/models/result_page.dart';
import '../../domain/models/saved_filter.dart';
import '../../domain/models/user_ref.dart';
import '../../domain/repositories/book_repository.dart';
import 'book_cache.dart';

/// Reads books from the server and keeps what it read in the [BookCache]:
/// the list of books, their recipe counts, the first pages of the recipes
/// of each book opened and the books each recipe opened is in. When the server can't be reached
/// ([OfflineFailure]), the cache answers for the same reads. Changes are
/// only made online (offline is read-only); the screens read the books
/// again after each, which stores them anew.
class CachingBookRepository implements BookRepository {
  CachingBookRepository(this._remote, this._cache) : _epoch = _cache.epoch;

  final BookRepository _remote;
  final BookCache _cache;

  /// [BookCache.epoch] when this session started: once logout cleared the
  /// cache, nothing more is stored.
  final int _epoch;

  var _closed = false;

  /// Counts the reads started, to order them.
  var _clock = 0;

  /// For each thing stored, when the read stored for it started; an older
  /// read that answers later is not stored over it.
  final _storedRead = <String, int>{};

  Future<void> _writes = Future.value();

  /// Stops storing: the session ended, and logout clears the cache.
  void close() => _closed = true;

  /// For each book and kind of page, when the read of the first page stored
  /// in this session started. A later page is stored only after it: one
  /// read before it, or next to a first page from an earlier session, may
  /// not follow the stored first page.
  final _firstPageRead = <String, int>{};

  /// Reads [remote]; stores what it returns with [store] (in the
  /// background, after the writes before it, unless [skip] says not to) and,
  /// offline, answers from [cached] if it has something. Both get when the
  /// read started.
  Future<T> _read<T>(
    String key,
    Future<T> Function() remote,
    Future<void> Function(T value, int start) store,
    Future<T?> Function() cached, {
    bool Function(int start)? skip,
  }) async {
    final start = ++_clock;
    final T value;
    try {
      value = await remote();
    } on OfflineFailure {
      T? stored;
      try {
        // After what was read before: a first page still being stored drops
        // the later pages that may no longer follow it.
        await _writes;
        stored = await cached();
      } on Object {
        // The cache is a convenience: without it, the failure stands.
      }
      return stored ?? (throw const OfflineFailure());
    }
    if (!_closed) {
      _writes = _writes.then((_) async {
        if (_closed || (_storedRead[key] ?? -1) > start) return;
        if (skip?.call(start) ?? false) return;
        try {
          await store(value, start);
          _storedRead[key] = start;
        } on Object {
          // Ignored, as above.
        }
      });
    }
    return value;
  }

  @override
  Future<RecipeBookList> books() => _read(
    'books',
    _remote.books,
    (list, _) => _cache.putBooks(list.books, epoch: _epoch),
    _cache.books,
  );

  @override
  Future<BookRecipeCount> recipeCount(RecipeBook book) => _read(
    'count ${book.id}',
    () => _remote.recipeCount(book),
    (count, _) => _cache.putCount(book.id, count.count, epoch: _epoch),
    () => _cache.count(book.id),
  );

  @override
  Future<ResultPage<RecipeSummary>> addedRecipes(
    int bookId, {
    int page = 1,
    int pageSize = 25,
  }) => _readPage(
    bookId,
    BookPageKind.added,
    page,
    pageSize,
    () => _remote.addedRecipes(bookId, page: page, pageSize: pageSize),
  );

  @override
  Future<ResultPage<RecipeSummary>> foundRecipes(
    int bookId, {
    int page = 1,
    int pageSize = 25,
    CancelSignal? cancel,
  }) => _readPage(
    bookId,
    BookPageKind.found,
    page,
    pageSize,
    () => _remote.foundRecipes(
      bookId,
      page: page,
      pageSize: pageSize,
      cancel: cancel,
    ),
  );

  Future<ResultPage<RecipeSummary>> _readPage(
    int bookId,
    BookPageKind kind,
    int page,
    int pageSize,
    Future<ResultPage<RecipeSummary>> Function() remote,
  ) {
    // A first page replaces the later ones of the same book and kind.
    final key = 'page $bookId ${kind.name} $pageSize';
    return _read(
      '$key $page',
      remote,
      (result, start) async {
        await _cache.putPage(
          bookId,
          kind,
          result,
          page: page,
          pageSize: pageSize,
          epoch: _epoch,
        );
        if (page == 1) _firstPageRead[key] = start;
      },
      () => _cache.page(bookId, kind, page: page, pageSize: pageSize),
      skip: (start) => page > 1 && !((_firstPageRead[key] ?? start) < start),
    );
  }

  @override
  Future<RecipeBook> create({
    required String name,
    String description = '',
    List<UserRef> sharedWith = const [],
    SavedFilter? savedSearch,
  }) => _remote.create(
    name: name,
    description: description,
    sharedWith: sharedWith,
    savedSearch: savedSearch,
  );

  @override
  Future<RecipeBook> update(RecipeBook book) => _remote.update(book);

  @override
  Future<RecipeBook> setOpen(RecipeBook book, bool open) =>
      _remote.setOpen(book, open);

  @override
  Future<void> delete(RecipeBook book) => _remote.delete(book);

  @override
  Future<void> add(RecipeBook book, int recipeId) =>
      _remote.add(book, recipeId);

  @override
  Future<void> remove(RecipeBook book, int recipeId) =>
      _remote.remove(book, recipeId);

  @override
  Future<RecipeBookList> booksContaining(int recipeId) => _read(
    'containing $recipeId',
    () => _remote.booksContaining(recipeId),
    (list, _) => _cache.putContaining(recipeId, list.books, epoch: _epoch),
    () => _cache.containing(recipeId),
  );
}
