import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/models/recipe_book.dart';
import '../../domain/models/recipe_summary.dart';
import '../../domain/models/result_page.dart';
import '../../domain/models/saved_filter.dart';
import '../../domain/models/user_ref.dart';
import '../../domain/repositories/book_repository.dart';
import '../mappers/saved_filter_mapper.dart';
import 'cache_database.dart';

/// Which recipes of a book a stored page holds.
enum BookPageKind {
  /// Those added to the book (`BookRepository.addedRecipes`).
  added,

  /// Those its saved search finds (`BookRepository.foundRecipes`).
  found,
}

/// The recipe books as last listed, their recipe counts, the first
/// [maxPages] pages of the recipes of each book opened and the books each
/// recipe opened is in, in the [CacheDatabase]. Cleared with the rest of the cache (`RecipeCache.clear`).
///
/// Every write takes the [epoch] noted before the server was asked and
/// does nothing if the cache was cleared since.
class BookCache {
  BookCache(
    this._db, {
    this.maxPages = defaultMaxPages,
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;

  /// With 25 recipes a page, the first 100 recipes added to a book. Pages of
  /// what a saved search finds can hold more (the recipe search reads those
  /// 100 at a time).
  static const defaultMaxPages = 4;

  final CacheDatabase _db;

  /// Pages after these aren't stored.
  final int maxPages;
  final DateTime Function() _now;

  static const _storedAtKey = 'books.storedAt';

  /// The number to pass to the writes for a read that starts now.
  int get epoch => _db.clears;

  /// Replaces the stored books with [books], read from the server just now.
  /// The counts of the books still there stay; the pages and counts of the
  /// others go.
  Future<void> putBooks(List<RecipeBook> books, {required int epoch}) =>
      _db.transaction(() async {
        if (_db.clears != epoch) return;
        // A book listed twice (it moved while the pages were read) once.
        final ids = <int>{};
        final listed = [
          for (final book in books)
            if (ids.add(book.id)) book,
        ];
        final counts = {
          for (final row in await _db.select(_db.cachedBooks).get())
            if (ids.contains(row.id)) row.id: row,
        };
        await _db.delete(_db.cachedBooks).go();
        await _db.batch(
          (batch) => batch.insertAll(_db.cachedBooks, [
            for (final (position, book) in listed.indexed)
              CachedBooksCompanion.insert(
                id: Value(book.id),
                position: position,
                json: jsonEncode(_bookToJson(book)),
                recipeCount: Value(counts[book.id]?.recipeCount),
                recipeCountAt: Value(counts[book.id]?.recipeCountAt),
              ),
          ]),
        );
        await (_db.delete(
          _db.cachedBookPages,
        )..where((r) => r.bookId.isNotIn(ids))).go();
        await _db
            .into(_db.cachedValues)
            .insertOnConflictUpdate(
              CachedValuesCompanion.insert(
                key: _storedAtKey,
                json: jsonEncode(_now().millisecondsSinceEpoch),
              ),
            );
      });

  /// The stored books, in their order, with when they were read; `null` if
  /// none were stored. Books that can't be read are left out.
  Future<RecipeBookList?> books() async {
    final storedAt = await (_db.select(
      _db.cachedValues,
    )..where((r) => r.key.equals(_storedAtKey))).getSingleOrNull();
    if (storedAt == null) return null;
    final query = _db.select(_db.cachedBooks)
      ..orderBy([(r) => OrderingTerm.asc(r.position)]);
    final books = <RecipeBook>[];
    for (final row in await query.get()) {
      try {
        books.add(_bookFromJson(jsonDecode(row.json) as Map<String, dynamic>));
      } on Object {
        // Only if the format changed without a new cache version.
      }
    }
    return RecipeBookList(
      books: books,
      cachedAt: DateTime.fromMillisecondsSinceEpoch(
        jsonDecode(storedAt.json) as int,
      ),
    );
  }

  static String _containingKey(int recipeId) => 'books.containing.$recipeId';

  /// Stores [books] as those the recipe [recipeId] is in, read from the
  /// server just now.
  Future<void> putContaining(
    int recipeId,
    List<RecipeBook> books, {
    required int epoch,
  }) => _db.transaction(() async {
    if (_db.clears != epoch) return;
    await _db
        .into(_db.cachedValues)
        .insertOnConflictUpdate(
          CachedValuesCompanion.insert(
            key: _containingKey(recipeId),
            json: jsonEncode({
              'storedAt': _now().millisecondsSinceEpoch,
              'books': [for (final book in books) _bookToJson(book)],
            }),
          ),
        );
  });

  /// The stored books the recipe [recipeId] is in, with when they were read;
  /// `null` if they weren't or can't be read.
  Future<RecipeBookList?> containing(int recipeId) async {
    final row = await (_db.select(
      _db.cachedValues,
    )..where((r) => r.key.equals(_containingKey(recipeId)))).getSingleOrNull();
    if (row == null) return null;
    try {
      final json = jsonDecode(row.json) as Map<String, dynamic>;
      return RecipeBookList(
        books: [
          for (final book in json['books'] as List<dynamic>)
            _bookFromJson(book as Map<String, dynamic>),
        ],
        cachedAt: DateTime.fromMillisecondsSinceEpoch(json['storedAt'] as int),
      );
    } on Object {
      // Only if the format changed without a new cache version.
      return null;
    }
  }

  /// Stores [count] as the number of recipes of the book [bookId], if the
  /// book is stored.
  Future<void> putCount(int bookId, int count, {required int epoch}) =>
      _db.transaction(() async {
        if (_db.clears != epoch) return;
        await (_db.update(
          _db.cachedBooks,
        )..where((r) => r.id.equals(bookId))).write(
          CachedBooksCompanion(
            recipeCount: Value(count),
            recipeCountAt: Value(_now().millisecondsSinceEpoch),
          ),
        );
      });

  /// The stored number of recipes of the book [bookId], with when it was
  /// read, or `null`.
  Future<BookRecipeCount?> count(int bookId) async {
    final query = _db.select(_db.cachedBooks)
      ..where((r) => r.id.equals(bookId));
    final row = await query.getSingleOrNull();
    final count = row?.recipeCount;
    final at = row?.recipeCountAt;
    if (count == null || at == null) return null;
    return (count: count, cachedAt: DateTime.fromMillisecondsSinceEpoch(at));
  }

  /// Stores [result] as page [page] of [pageSize] recipes of the book
  /// [bookId], read from the server just now. Pages after [maxPages] aren't
  /// stored. A first page with other recipes than the stored one drops the
  /// later pages stored for the book: they were read before it and may no
  /// longer follow it.
  Future<void> putPage(
    int bookId,
    BookPageKind kind,
    ResultPage<RecipeSummary> result, {
    required int page,
    required int pageSize,
    required int epoch,
  }) {
    if (page > maxPages) return Future.value();
    return _db.transaction(() async {
      if (_db.clears != epoch) return;
      if (page == 1 && !await _sameFirstPage(bookId, kind, result, pageSize)) {
        await (_db.delete(
              _db.cachedBookPages,
            )..where((r) => r.bookId.equals(bookId) & r.kind.equals(kind.name)))
            .go();
      }
      await _db
          .into(_db.cachedBookPages)
          .insertOnConflictUpdate(
            CachedBookPagesCompanion.insert(
              bookId: bookId,
              kind: kind.name,
              page: page,
              pageSize: pageSize,
              json: jsonEncode([
                for (final recipe in result.items) recipe.toJson(),
              ]),
              totalCount: result.totalCount,
              hasMore: result.hasMore,
              storedAt: _now().millisecondsSinceEpoch,
            ),
          );
    });
  }

  /// Whether [result] has the recipes of the stored first page, in the same
  /// order, and the book as many as then.
  Future<bool> _sameFirstPage(
    int bookId,
    BookPageKind kind,
    ResultPage<RecipeSummary> result,
    int pageSize,
  ) async {
    final stored = await page(bookId, kind, page: 1, pageSize: pageSize);
    return stored != null &&
        stored.totalCount == result.totalCount &&
        stored.items.map((r) => r.id).join(',') ==
            result.items.map((r) => r.id).join(',');
  }

  /// The stored page [page] of [pageSize] recipes of the book [bookId], with
  /// when it was read ([ResultPage.cachedAt]); `null` if there is none or it
  /// can't be read (the row is then dropped).
  Future<ResultPage<RecipeSummary>?> page(
    int bookId,
    BookPageKind kind, {
    required int page,
    required int pageSize,
  }) async {
    Expression<bool> matches(CachedBookPages r) =>
        r.bookId.equals(bookId) &
        r.kind.equals(kind.name) &
        r.page.equals(page) &
        r.pageSize.equals(pageSize);
    final row = await (_db.select(
      _db.cachedBookPages,
    )..where(matches)).getSingleOrNull();
    if (row == null) return null;
    try {
      return ResultPage(
        items: [
          for (final json in jsonDecode(row.json) as List<dynamic>)
            RecipeSummary.fromJson(json as Map<String, dynamic>),
        ],
        totalCount: row.totalCount,
        hasMore: row.hasMore,
        cachedAt: DateTime.fromMillisecondsSinceEpoch(row.storedAt),
      );
    } on Object {
      // Only if a model changed without a new cache version.
      await (_db.delete(_db.cachedBookPages)..where(matches)).go();
      return null;
    }
  }
}

Map<String, Object?> _bookToJson(RecipeBook book) => {
  'id': book.id,
  'name': book.name,
  'description': book.description,
  'owner': book.owner.toJson(),
  'own': book.own,
  'sharedWith': [for (final user in book.sharedWith) user.toJson()],
  'savedSearch': switch (book.savedSearch) {
    final search? => {
      'id': search.id,
      'name': search.name,
      'own': search.own,
      'search': switch (search.query) {
        final query? => savedSearchJson(query),
        null => null,
      },
    },
    null => null,
  },
  'order': book.order,
};

RecipeBook _bookFromJson(Map<String, dynamic> json) => RecipeBook(
  id: json['id'] as int,
  name: json['name'] as String,
  description: json['description'] as String,
  owner: UserRef.fromJson(json['owner'] as Map<String, dynamic>),
  own: json['own'] as bool,
  sharedWith: [
    for (final user in json['sharedWith'] as List<dynamic>)
      UserRef.fromJson(user as Map<String, dynamic>),
  ],
  savedSearch: switch (json['savedSearch']) {
    final Map<String, dynamic> search => SavedFilter(
      id: search['id'] as int,
      name: search['name'] as String,
      own: search['own'] as bool,
      query: switch (search['search']) {
        final String search => savedSearchQuery(search),
        _ => null,
      },
    ),
    _ => null,
  },
  order: json['order'] as int,
);
