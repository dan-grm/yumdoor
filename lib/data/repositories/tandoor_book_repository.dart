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
import '../../domain/services/book_keyword.dart';
import '../api/api_failures.dart';
import '../api/extra_query_interceptor.dart';
import '../mappers/book_mapper.dart';
import '../mappers/keyword_mapper.dart';
import '../mappers/mapping.dart';
import '../mappers/recipe_mapper.dart';
import '../mappers/saved_filter_mapper.dart';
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
/// send `filter_id: null`.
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
      // First, so that a failure here can't leave a book behind that a retry
      // would create again.
      final userId = await _currentUser.id();
      final response = await _writeWithSearch(
        savedSearch,
        (search) => _dio.post<Object?>(
          '/api/recipe-book/',
          data: {
            'name': trimmed,
            'description': description.trim(),
            'shared': _users(sharedWith),
            if (savedSearch != null) ...search,
          },
        ),
      );
      return _parse(response.data).toDomain(userId: userId);
    });
  }

  @override
  Future<RecipeBook> update(RecipeBook book) {
    final name = requireName(book.name);
    return guardRequest(() async {
      final userId = _currentUser.id();
      final response = await _writeWithSearch(
        book.savedSearch,
        (search) => _dio.patch<Object?>(
          '/api/recipe-book/${book.id}/',
          data: {
            'name': name,
            'description': book.description.trim(),
            'shared': _users(book.sharedWith),
            ...search,
          },
        ),
      );
      final saved = _parse(response.data).toDomain(userId: await userId);
      if (saved.openKeywordId case final keyword?) {
        await _rename(saved, keyword);
      }
      return saved;
    });
  }

  /// Names the keyword and the saved search of the open [book] after it. Only
  /// Tandoor shows them, so a failure doesn't matter.
  Future<void> _rename(RecipeBook book, int keywordId) async {
    final name = bookKeywordName(book.id, book.name);
    final search = book.savedSearch!;
    if (search.name == name) return;
    await _ignoringFailure(
      () => _api.apiKeywordPartialUpdate(
        id: keywordId,
        patchedKeyword: api.PatchedKeyword((b) => b..name = name),
      ),
    );
    await _ignoringFailure(
      () => _api.apiCustomFilterPartialUpdate(
        id: search.id,
        patchedCustomFilter: api.PatchedCustomFilter((b) => b..name = name),
      ),
    );
  }

  static Future<void> _ignoringFailure(
    Future<Object?> Function() request,
  ) async {
    try {
      await request();
    } on DioException {
      // What is left over is hidden in Yumdoor.
    }
  }

  @override
  Future<RecipeBook> setOpen(RecipeBook book, bool open) =>
      guardRequest(() async => open ? await _open(book) : await _close(book));

  Future<RecipeBook> _open(RecipeBook book) async {
    if (book.isOpen) return book;
    final userId = await _currentUser.id();
    final name = bookKeywordName(book.id, book.name);
    // Tandoor gives back the one there is, from an earlier try.
    final keyword = requireBody(
      (await _api.apiKeywordCreate(keyword: api.Keyword((b) => b..name = name)))
          .data,
    ).toDomain();
    final search = savedSearchJson(RecipeQuery(keywordIds: {keyword.id}));
    // Names of saved searches are unique.
    final existing = await _ownSearch(name, userId);
    final filter = requireBody(
      existing == null
          ? (await _api.apiCustomFilterCreate(
              customFilter: api.CustomFilter(
                (b) => b
                  ..name = name
                  ..search = search,
              ),
            )).data
          : (await _api.apiCustomFilterPartialUpdate(
              id: existing,
              patchedCustomFilter: api.PatchedCustomFilter(
                (b) => b..search = search,
              ),
            )).data,
    );
    return _setSearch(book.id, requireId(filter.id, 'CustomFilter'), userId);
  }

  /// The id of the user's saved search called [name], if there is one.
  Future<int?> _ownSearch(String name, int userId) async {
    for (var page = 1; ; page++) {
      final body = requireBody(
        (await _api.apiCustomFilterList(page: page, pageSize: _pageSize)).data,
      );
      for (final filter in body.results) {
        if (filter.name == name && filter.createdBy == userId) return filter.id;
      }
      if (body.next == null) return null;
    }
  }

  Future<RecipeBook> _setSearch(int bookId, int? searchId, int userId) async {
    final response = await _dio.patch<Object?>(
      '/api/recipe-book/$bookId/',
      data: {'filter_id': searchId},
    );
    return _parse(response.data).toDomain(userId: userId);
  }

  Future<RecipeBook> _close(RecipeBook book) async {
    final keyword = book.openKeywordId;
    if (keyword == null) return book;
    final userId = await _currentUser.id();
    final recipes = <int>[];
    for (var page = 1; ; page++) {
      final found = await searchRecipes(
        RecipeQuery(keywordIds: {keyword}),
        page: page,
        pageSize: _entryPageSize,
      );
      recipes.addAll([for (final recipe in found.items) recipe.id]);
      if (!found.hasMore) break;
    }
    // One after the other: their order is the order of the book.
    for (final recipe in recipes) {
      await _addEntry(book.id, recipe);
    }
    // While the saved search is there, the book is still open and closing it
    // can be tried again.
    await _deleteKeyword(keyword);
    final closed = await _setSearch(book.id, null, userId);
    await _ignoringFailure(
      () => _api.apiCustomFilterDestroy(id: book.savedSearch!.id),
    );
    return closed;
  }

  Future<void> _deleteKeyword(int id) async {
    try {
      await _api.apiKeywordDestroy(id: id);
    } on DioException catch (e) {
      // Deleted in Tandoor, or by an earlier try.
      if (e.response?.statusCode != 404) rethrow;
    }
  }

  /// Writes a book with [write], which adds the given field for its saved
  /// search to the request.
  ///
  /// If [savedSearch] was deleted since it was loaded, or its owner no longer
  /// shares it, the book is written without that field: a new book is plain,
  /// a changed one keeps what it has. The answer says which it is.
  Future<Response<Object?>> _writeWithSearch(
    SavedFilter? savedSearch,
    Future<Response<Object?>> Function(Map<String, Object?> search) write,
  ) async {
    try {
      return await write({'filter_id': savedSearch?.id});
    } on DioException catch (e) {
      if (savedSearch == null || !_savedSearchRefused(e)) rethrow;
      return write(const {});
    }
  }

  @override
  Future<void> delete(RecipeBook book) => guardRequest(() async {
    await _api.apiRecipeBookDestroy(id: book.id);
    if (book.openKeywordId case final keyword?) {
      await _ignoringFailure(() => _api.apiKeywordDestroy(id: keyword));
      await _ignoringFailure(
        () => _api.apiCustomFilterDestroy(id: book.savedSearch!.id),
      );
    }
  });

  @override
  Future<void> add(RecipeBook book, int recipeId) => guardRequest(() async {
    final keyword = book.openKeywordId;
    if (keyword == null) return _addEntry(book.id, recipeId);
    // Tandoor ignores a keyword that doesn't exist. It is gone if the owner
    // closed the book meanwhile.
    await _api.apiKeywordRetrieve(id: keyword);
    await _changeKeywords(recipeId, {
      'keywords_add': [keyword],
    });
  });

  /// Changes only the keywords of a recipe, which everyone may who can see
  /// it.
  Future<void> _changeKeywords(int recipeId, Map<String, List<int>> change) =>
      _dio.put<Object?>(
        '/api/recipe/batch_update/',
        data: {
          'recipes': [recipeId],
          ...change,
        },
      );

  Future<void> _addEntry(int bookId, int recipeId) async {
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
  }

  @override
  Future<void> remove(RecipeBook book, int recipeId) => guardRequest(() async {
    for (final entry in await _entries(book: book.id, recipe: recipeId)) {
      try {
        await _api.apiRecipeBookEntryDestroy(
          id: requireId(entry.id, 'RecipeBookEntry'),
        );
      } on DioException catch (e) {
        // Removed meanwhile, by another device or a second tap.
        if (e.response?.statusCode != 404) rethrow;
      }
    }
    if (book.openKeywordId case final keyword?) {
      await _changeKeywords(recipeId, {
        'keywords_remove': [keyword],
      });
    }
  });

  @override
  Future<RecipeBookList> booksContaining(int recipeId) =>
      guardRequest(() async {
        final [entries as List<api.RecipeBookEntry>, all as RecipeBookList] =
            await Future.wait<Object>([_entries(recipe: recipeId), books()]);
        final ids = {for (final entry in entries) entry.book};
        if (all.books.any((book) => book.isOpen && !ids.contains(book.id))) {
          final recipe = requireBody(
            (await _api.apiRecipeRetrieve(id: recipeId)).data,
          ).toDomain();
          final keywords = {for (final keyword in recipe.keywords) keyword.id};
          ids.addAll([
            for (final book in all.books)
              if (keywords.contains(book.openKeywordId)) book.id,
          ]);
        }
        return RecipeBookList(
          books: [
            for (final book in all.books)
              if (ids.contains(book.id)) book,
          ],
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
  /// more) or that the user may not use.
  static bool _savedSearchRefused(DioException e) =>
      e.response?.statusCode == 400 &&
      switch (e.response?.data) {
        {'filter_id': _} => true,
        _ => false,
      };

  /// Users as Tandoor's nested writes take them: by id.
  static List<Map<String, int>> _users(List<UserRef> users) => [
    for (final user in users) {'id': user.id},
  ];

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
