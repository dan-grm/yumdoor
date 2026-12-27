import 'package:built_collection/built_collection.dart';
import 'package:dio/dio.dart';
import 'package:tandoor_api/tandoor_api.dart' as api;

import '../../core/cancellation.dart';
import '../../domain/models/recipe_book.dart';
import '../../domain/models/recipe_query.dart';
import '../../domain/models/recipe_summary.dart';
import '../../domain/models/result_page.dart';
import '../../domain/models/saved_filter.dart';
import '../../domain/models/user_ref.dart';
import '../../domain/repositories/book_repository.dart';
import '../api/api_failures.dart';
import '../api/extra_query_interceptor.dart';
import '../mappers/book_mapper.dart';
import '../mappers/mapping.dart';
import '../mappers/recipe_mapper.dart';
import 'current_user.dart';
import 'saved_search.dart';

/// Books per request; the most Tandoor's default pagination allows.
const _pageSize = 200;

/// Book entries per request.
const _entryPageSize = 100;

/// Tandoor's `/api/recipe-book/` and `/api/recipe-book-entry/`
/// (docs/TANDOOR_API.md#recipe-books).
///
/// Books are written through [Dio] directly: the generated client can't
/// send `filter: null`, and its `CustomFilter` needs a name and search where
/// Tandoor only needs the id.
class TandoorBookRepository implements BookRepository {
  TandoorBookRepository(
    this._api,
    this._dio, {
    required this.searchRecipes,
    CurrentUser? currentUser,
  }) : _currentUser = currentUser ?? CurrentUser(_api);

  final api.ApiApi _api;
  final Dio _dio;
  final CurrentUser _currentUser;

  /// The recipe search (`RecipeRepository.search`), which finds what a
  /// book's saved search finds ([RecipeQuery.savedSearchOfBook]).
  final Future<ResultPage<RecipeSummary>> Function(
    RecipeQuery query, {
    int page,
    int pageSize,
    CancelSignal? cancel,
  })
  searchRecipes;

  @override
  Future<RecipeBookList> books() => guardRequest(() async {
    final userId = _currentUser.id();
    final books = <api.RecipeBook>[];
    for (var page = 1; ; page++) {
      final response = await _api.apiRecipeBookList(
        page: page,
        pageSize: _pageSize,
      );
      final body = requireBody(response.data);
      books.addAll(body.results);
      if (body.next == null) break;
    }
    final id = await userId;
    return RecipeBookList(
      books: [for (final book in books) book.toDomain(userId: id)],
    );
  });

  @override
  Future<RecipeBook> create({
    required String name,
    String description = '',
    List<UserRef> sharedWith = const [],
    SavedFilter? savedSearch,
  }) {
    final trimmed = requireName(name);
    return guardRequest(() async {
      // Before the book exists, so a failure here can't leave it behind.
      final userId = await _currentUser.id();
      // A nested `filter` on create needs the saved search's name and search
      // and would overwrite them; a PATCH with only its id doesn't
      // (docs/TANDOOR_API.md#recipe-books).
      final response = await _dio.post<Object?>(
        '/api/recipe-book/',
        data: {
          'name': trimmed,
          'description': description.trim(),
          'shared': _users(sharedWith),
        },
      );
      final created = _parse(response.data);
      if (savedSearch == null) return created.toDomain(userId: userId);
      final id = requireId(created.id, 'RecipeBook');
      try {
        final patched = await _dio.patch<Object?>(
          '/api/recipe-book/$id/',
          data: {'filter': _filter(savedSearch)},
        );
        return _parse(patched.data).toDomain(userId: userId);
      } on Object catch (e) {
        // Deleted meanwhile: the book stays plain, as the result says.
        if (e is DioException && _savedSearchGone(e)) {
          return created.toDomain(userId: userId);
        }
        // Without it, trying again would create the book twice.
        try {
          await _api.apiRecipeBookDestroy(id: id);
        } on DioException {
          // It stays, as a plain book: say so rather than fail, or trying
          // again would create it twice.
          return created.toDomain(userId: userId);
        }
        rethrow;
      }
    });
  }

  @override
  Future<RecipeBook> update(RecipeBook book) {
    final name = requireName(book.name);
    return guardRequest(() async {
      final userId = _currentUser.id();
      Future<Response<Object?>> patch(SavedFilter? savedSearch) =>
          _dio.patch<Object?>(
            '/api/recipe-book/${book.id}/',
            data: {
              'name': name,
              'description': book.description.trim(),
              'shared': _users(book.sharedWith),
              'filter': switch (savedSearch) {
                final filter? => _filter(filter),
                null => null,
              },
            },
          );
      Response<Object?> response;
      try {
        response = await patch(book.savedSearch);
      } on DioException catch (e) {
        // Deleted since the book was loaded, which made the book plain on
        // Tandoor; the result says so.
        if (!_savedSearchGone(e)) rethrow;
        response = await patch(null);
      }
      return _parse(response.data).toDomain(userId: await userId);
    });
  }

  @override
  Future<void> delete(int id) =>
      guardRequest(() => _api.apiRecipeBookDestroy(id: id));

  @override
  Future<void> add(int bookId, int recipeId) => guardRequest(() async {
    try {
      await _api.apiRecipeBookEntryCreate(
        recipeBookEntry: api.RecipeBookEntry(
          (b) => b
            ..book = bookId
            ..recipe = recipeId,
        ),
      );
    } on DioException catch (e, stackTrace) {
      // A recipe that is in the book already is a 400 (a unique
      // constraint); anything else is a failure.
      if (e.response?.statusCode != 400) rethrow;
      final List<api.RecipeBookEntry> existing;
      try {
        existing = await _entries(book: bookId, recipe: recipeId);
      } on Object {
        // The 400 says more than why the check failed.
        Error.throwWithStackTrace(e, stackTrace);
      }
      if (existing.isEmpty) rethrow;
    }
  });

  @override
  Future<void> remove(int bookId, int recipeId) => guardRequest(() async {
    for (final entry in await _entries(book: bookId, recipe: recipeId)) {
      try {
        await _api.apiRecipeBookEntryDestroy(
          id: requireId(entry.id, 'RecipeBookEntry'),
        );
      } on DioException catch (e) {
        // Removed meanwhile, by another device or a second tap.
        if (e.response?.statusCode != 404) rethrow;
      }
    }
  });

  @override
  Future<RecipeBookList> booksContaining(int recipeId) =>
      guardRequest(() async {
        final userId = _currentUser.id();
        final entries = await _entries(recipe: recipeId);
        final id = await userId;
        final books = <int, RecipeBook>{};
        for (final entry in entries) {
          final book = entry.bookContent?.toDomain(userId: id);
          if (book == null) {
            throw const FormatException('RecipeBookEntry without its book');
          }
          books[book.id] = book;
        }
        // As Tandoor orders [books].
        return RecipeBookList(
          books: books.values.toList()
            ..sort(
              (a, b) => a.order != b.order
                  ? a.order.compareTo(b.order)
                  : a.id.compareTo(b.id),
            ),
        );
      });

  @override
  Future<ResultPage<RecipeSummary>> addedRecipes(
    int bookId, {
    int page = 1,
    int pageSize = 25,
  }) => guardRequest(() async {
    final response = await _api.apiRecipeBookEntryList(
      book: bookId,
      page: page,
      pageSize: pageSize,
    );
    final body = requireBody(response.data);
    return ResultPage(
      items: [
        for (final entry in body.results)
          requireBody(entry.recipeContent).toDomain(),
      ],
      totalCount: body.count,
      hasMore: body.next != null,
    );
  });

  @override
  Future<ResultPage<RecipeSummary>> foundRecipes(
    int bookId, {
    int page = 1,
    int pageSize = 25,
    CancelSignal? cancel,
  }) => searchRecipes(
    // Without text, ordered by name (RecipeQuery.effectiveSort).
    RecipeQuery(savedSearchOfBook: bookId),
    page: page,
    pageSize: pageSize,
    cancel: cancel,
  );

  @override
  Future<BookRecipeCount> recipeCount(RecipeBook book) =>
      guardRequest(() async {
        // Counted with recipe searches, not the entry list: they leave out
        // the recipes the user can't see, as the book's recipes do.
        if (!book.isDynamic) {
          return (count: await _count(booksOr: book.id), cachedAt: null);
        }
        final [entries, onlyFound] = await Future.wait([
          _count(booksOr: book.id),
          _onlyFoundBySavedSearch(book.id),
        ]);
        return (count: entries + onlyFound, cachedAt: null);
      });

  /// How many recipes the saved search of the book [bookId] finds that
  /// weren't added to it.
  Future<int> _onlyFoundBySavedSearch(int bookId) async {
    // The saved search as it is now, with its raw parameters.
    final current = requireBody(
      (await _api.apiRecipeBookRetrieve(id: bookId)).data,
    );
    final saved = switch (current.filter) {
      final filter? => SavedSearch.parse(filter.search),
      null => null,
    };
    // Unreadable, or removed meanwhile: only the entries count.
    if (saved == null) return 0;
    // The saved search's own parameters, so `filter=<id>` isn't needed (it
    // can't be combined with others); the overlap with the entries is what
    // both find.
    final both = {
      ...saved.all,
      'books_and': ListParam<String>([
        '$bookId',
        ...switch (saved.all['books_and']) {
          ListParam<String>(:final value) => value,
          final String value => [value],
          _ => const <String>[],
        },
      ], ListFormat.multi),
    };
    final [found, overlap] = await Future.wait([
      _count(extra: saved.all),
      _count(extra: both),
    ]);
    return found - overlap;
  }

  /// How many recipes a search with [booksOr] or the parameters [extra]
  /// finds.
  Future<int> _count({int? booksOr, Map<String, Object>? extra}) async {
    final response = await _api.apiRecipeList(
      booksOr: booksOr == null ? null : BuiltList.of([booksOr]),
      pageSize: 1,
      extra: extra == null ? null : {ExtraQueryInterceptor.paramsKey: extra},
    );
    return requireBody(response.data).count;
  }

  /// The entries of the book [book] or of the recipe [recipe], or both.
  Future<List<api.RecipeBookEntry>> _entries({int? book, int? recipe}) async {
    final entries = <api.RecipeBookEntry>[];
    for (var page = 1; ; page++) {
      final response = await _api.apiRecipeBookEntryList(
        book: book,
        recipe: recipe,
        page: page,
        pageSize: _entryPageSize,
      );
      final body = requireBody(response.data);
      entries.addAll(body.results);
      if (body.next == null) return entries;
    }
  }

  /// Whether [e] is Tandoor's 400 for a saved search that doesn't exist (any
  /// more): a nested write with an unknown id tries to create one, which
  /// needs a name and search.
  static bool _savedSearchGone(DioException e) =>
      e.response?.statusCode == 400 &&
      switch (e.response?.data) {
        {'filter': _} => true,
        _ => false,
      };

  /// Users as Tandoor's nested writes take them: by id.
  static List<Map<String, int>> _users(List<UserRef> users) => [
    for (final user in users) {'id': user.id},
  ];

  /// A saved search to attach: only its id, so a PATCH leaves its name and
  /// search as they are.
  static Map<String, int> _filter(SavedFilter filter) => {'id': filter.id};

  static api.RecipeBook _parse(Object? json) {
    try {
      return requireBody(
        api.standardSerializers.deserializeWith(
          api.RecipeBook.serializer,
          requireBody(json),
        ),
      );
    } on FormatException {
      rethrow;
    } on Object catch (e) {
      // built_value throws its own error types for unexpected JSON.
      throw FormatException('Unexpected recipe book: $e');
    }
  }
}
