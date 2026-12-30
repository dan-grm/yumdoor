import 'dart:math';

import 'package:built_collection/built_collection.dart';
import 'package:dio/dio.dart';
import 'package:tandoor_api/tandoor_api.dart' as api;

import '../../core/cancellation.dart';
import '../../core/failures.dart';
import '../../domain/models/image_upload.dart';
import '../../domain/models/recipe.dart';
import '../../domain/models/recipe_draft.dart';
import '../../domain/models/recipe_query.dart';
import '../../domain/models/recipe_sort.dart';
import '../../domain/models/recipe_summary.dart';
import '../../domain/models/result_page.dart';
import '../../domain/repositories/cook_log_repository.dart';
import '../../domain/repositories/recipe_repository.dart';
import '../../domain/services/recipe_order.dart';
import '../api/api_failures.dart';
import '../api/extra_query_interceptor.dart';
import '../mappers/mapping.dart';
import '../mappers/recipe_draft_mapper.dart';
import '../mappers/recipe_mapper.dart';
import '../mappers/recipe_sort_mapper.dart';
import 'recipe_diets.dart';
import 'saved_search.dart';

class TandoorRecipeRepository implements RecipeRepository {
  TandoorRecipeRepository(this._api, {required this._dio, this.lastCooked});

  final api.ApiApi _api;

  /// The [Dio] behind [_api], for the image upload: the generated client
  /// takes the file as a string (docs/TANDOOR_API.md#recipe-images).
  final Dio _dio;

  /// When the current user last cooked a recipe. Tandoor 2.7.12 sends
  /// `last_cooked: null` on every recipe, so [fetchRecipe] asks this instead
  /// (see [CookLogRepository.lastCooked]).
  final Future<DateTime?> Function(int recipeId)? lastCooked;

  late final _diets = RecipeDiets(_api);

  /// Works out again which recipes are vegan and vegetarian: a recipe or the
  /// classification of a food changed.
  void forgetDiets() => _diets.forget();

  /// The saved searches of dynamic books and saved filters, shared by the
  /// searches and pages that need one within [_savedSearchLifetime].
  final _savedSearches =
      <_SavedSearchSource, ({DateTime loaded, Future<SavedSearch?> search})>{};

  @override
  Future<ResultPage<RecipeSummary>> search(
    RecipeQuery query, {
    int page = 1,
    int pageSize = 25,
    CancelSignal? cancel,
  }) async {
    if (query.quick || query.diet != null) {
      // All of them are on the first page.
      if (page > 1) throw const NotFoundFailure();
      return _searchFiltered(query, cancel);
    }
    final sources = [
      if (query.savedSearchOfBook case final book?) (book: true, id: book),
      if (query.savedFilter case final filter?) (book: false, id: filter),
    ];
    if (sources.isEmpty) {
      return guardRequest(() async {
        final response = await _list(query, page, pageSize, cancel);
        return _resultPage(requireBody(response.data));
      });
    }
    final saved = await _whileWanted(
      Future.wait([
        for (final source in sources)
          _savedSearch(source, firstPage: page == 1),
      ]),
      cancel,
    );
    if (saved.contains(null)) {
      return const ResultPage(items: [], totalCount: 0, hasMore: false);
    }
    final searches = saved.nonNulls.toList();
    // The first saved search's parameters go with ours; a later one's where
    // they don't clash with an earlier one's. Each one that couldn't send
    // all of its own is checked by the ids it finds.
    final extraQuery = <String, Object>{};
    final checked = <SavedSearch>{};
    for (final search in searches) {
      // Its own parameters don't clash with each other, only with those of
      // the saved searches before it.
      final earlier = extraQuery.keys.toSet();
      for (final MapEntry(:key, :value) in search.mergeable.entries) {
        if (ExtraQueryInterceptor.clashes(key, earlier)) {
          checked.add(search);
        } else {
          extraQuery[key] = value;
        }
      }
    }
    return guardRequest(() async {
      final response = await _list(
        query,
        page,
        // Pages filtered by the ids can come back nearly empty; fewer, larger
        // ones save round trips. Always, so the pages of a search line up.
        max(pageSize, _idPageSize),
        cancel,
        extraQuery: extraQuery,
      );
      final body = requireBody(response.data);
      final skipped =
          response.requestOptions.extra[ExtraQueryInterceptor.skippedKey];
      for (final search in searches) {
        // Without the interceptor's answer, nothing of it was sent.
        if (search.needsIds ||
            skipped is! List ||
            search.mergeable.keys.any(skipped.contains)) {
          checked.add(search);
        }
      }
      if (checked.isEmpty) return _resultPage(body);
      // A parameter both send can only hold one value: this request left out
      // the saved search's, so keep what the whole saved search finds.
      final ids = (await Future.wait([
        for (final search in checked)
          _whileWanted(search.ids(() => _savedSearchIds(search)), cancel),
      ])).reduce((a, b) => a.intersection(b));
      final items = [
        for (final recipe in body.results)
          if (ids.contains(recipe.id)) recipe.toDomain(),
      ];
      final hasMore = body.next != null;
      return ResultPage(
        items: items,
        totalCount: page == 1 && !hasMore
            ? items.length
            : min(body.count, ids.length),
        hasMore: hasMore,
      );
    });
  }

  /// The quick, vegan or vegetarian recipes [query] finds, all on one page:
  /// Tandoor can't filter by time or by its foods' properties
  /// (docs/TANDOOR_API.md), so this reads every recipe the rest of the query
  /// finds.
  Future<ResultPage<RecipeSummary>> _searchFiltered(
    RecipeQuery query,
    CancelSignal? cancel,
  ) async {
    // Random pages overlap and leave recipes out; shuffled below instead.
    final shuffle = query.sort == RecipeSort.random;
    final rest = query.copyWith(
      quick: false,
      diet: null,
      sort: shuffle ? RecipeSort.newest : query.sort,
    );
    // In parallel; a failure is thrown where it is awaited below.
    final dietRecipes = switch (query.diet) {
      final diet? => _whileWanted(_diets.recipesFor(diet), cancel)..ignore(),
      null => null,
    };
    final (:recipes, :overlap) = await _searchAll(rest, cancel);
    if (overlap && rest.sort != RecipeSort.newest) {
      // Recipes that are equal in the sort order can change places between
      // two pages: one came twice, so another one may be missing. By
      // creation time no two are equal.
      final all = await _searchAll(
        rest.copyWith(sort: RecipeSort.newest),
        cancel,
      );
      final order = rest.sort == null ? null : recipeOrder(rest.sort!);
      for (final MapEntry(key: id, value: recipe) in all.recipes.entries) {
        if (recipes.containsKey(id)) continue;
        final sorted = recipes.values.toList();
        final after = order == null
            ? -1
            : sorted.indexWhere((other) => order(recipe, other) < 0);
        sorted.insert(after < 0 ? sorted.length : after, recipe);
        recipes
          ..clear()
          ..addEntries([for (final r in sorted) MapEntry(r.id, r)]);
      }
    }
    final items = [
      for (final recipe in recipes.values)
        if (!query.quick ||
            isQuickRecipe(
              working: recipe.workingTime,
              waiting: recipe.waitingTime,
            ))
          recipe,
    ];
    final unclear = <int>{};
    if (await dietRecipes case final diet?) {
      items.removeWhere((recipe) {
        if (diet.suit.contains(recipe.id)) return false;
        if (!diet.ruledOut.contains(recipe.id)) unclear.add(recipe.id);
        return true;
      });
    }
    if (shuffle) items.shuffle();
    return ResultPage(
      items: items,
      totalCount: items.length,
      hasMore: false,
      unclear: unclear,
    );
  }

  /// Every recipe [query] finds, by id, in its order, and whether pages
  /// overlapped.
  Future<({Map<int, RecipeSummary> recipes, bool overlap})> _searchAll(
    RecipeQuery query,
    CancelSignal? cancel,
  ) async {
    Future<ResultPage<RecipeSummary>?> load(int page) async {
      try {
        return await search(
          query,
          page: page,
          pageSize: _idPageSize,
          cancel: cancel,
        );
      } on NotFoundFailure {
        // Past the end, or recipes were deleted since the first page.
        if (page == 1) rethrow;
        return null;
      }
    }

    final first = (await load(1))!;
    final pages = <ResultPage<RecipeSummary>?>[first];
    // With a saved search the count is only an estimate, so go page by page.
    final exact = query.savedSearchOfBook == null && query.savedFilter == null;
    while (pages.last?.hasMore ?? false) {
      final next = pages.length + 1;
      final left = (first.totalCount / _idPageSize).ceil() - pages.length;
      final count = exact ? left.clamp(1, _idParallelPages) : 1;
      pages.addAll(
        await Future.wait([for (var i = 0; i < count; i++) load(next + i)]),
      );
    }
    final recipes = <int, RecipeSummary>{};
    var overlap = false;
    for (final recipe in pages.nonNulls.expand((page) => page.items)) {
      if (recipes.containsKey(recipe.id)) {
        overlap = true;
      } else {
        recipes[recipe.id] = recipe;
      }
    }
    return (recipes: recipes, overlap: overlap);
  }

  ResultPage<RecipeSummary> _resultPage(api.PaginatedRecipeOverviewList body) =>
      ResultPage(
        items: [for (final recipe in body.results) recipe.toDomain()],
        totalCount: body.count,
        hasMore: body.next != null,
      );

  /// The saved search of [source], `null` if a book has none (any more), it
  /// can't be read or isn't there (any more). For a [firstPage], only one
  /// loaded moments ago is reused: the searches of one universal search
  /// start together, a new one sees changes made since.
  Future<SavedSearch?> _savedSearch(
    _SavedSearchSource source, {
    required bool firstPage,
  }) {
    final now = DateTime.now();
    _savedSearches.removeWhere(
      (_, entry) => now.difference(entry.loaded) > _savedSearchLifetime,
    );
    if (_savedSearches[source] case final entry?
        when !firstPage || now.difference(entry.loaded) < _sameSearch) {
      return entry.search;
    }
    final load = source.book
        ? _loadSavedSearchOfBook(source.id)
        : _loadSavedFilter(source.id);
    _savedSearches[source] = (loaded: now, search: load);
    // A failed load isn't kept; the caller gets the failure from [load].
    load.catchError((Object _) {
      if (identical(_savedSearches[source]?.search, load)) {
        _savedSearches.remove(source);
      }
      return null;
    });
    return load;
  }

  /// [shared], which other searches may wait for too, or [CancelledFailure]
  /// as soon as [cancel] fires; [shared] itself goes on.
  Future<T> _whileWanted<T>(Future<T> shared, CancelSignal? cancel) {
    if (cancel == null) return shared;
    if (cancel.isCancelled) return Future.error(const CancelledFailure());
    return Future.any([
      shared,
      cancel.whenCancelled.then<T>((_) => throw const CancelledFailure()),
    ]);
  }

  Future<SavedSearch?> _loadSavedSearchOfBook(int bookId) async {
    try {
      return await guardRequest(() async {
        final response = await _api.apiRecipeBookRetrieve(id: bookId);
        final filter = requireBody(response.data).filter;
        return filter == null ? null : SavedSearch.parse(filter.search);
      });
    } on NotFoundFailure {
      // Deleted, or no longer shared with the user.
      return null;
    }
  }

  /// The saved filter [id], from the list: Tandoor answers 403 when someone
  /// it is shared with asks for it by id (docs/TANDOOR_API.md).
  Future<SavedSearch?> _loadSavedFilter(int id) => guardRequest(() async {
    for (var page = 1; ; page++) {
      final response = await _api.apiCustomFilterList(
        page: page,
        pageSize: _idPageSize,
      );
      final body = requireBody(response.data);
      for (final filter in body.results) {
        if (filter.id == id) return SavedSearch.parse(filter.search);
      }
      // Deleted, or no longer shared with the user.
      if (body.next == null) return null;
    }
  });

  /// The ids of every recipe [saved] finds, by itself. Not cancelled with
  /// one search: others may be waiting for it.
  Future<Set<int>> _savedSearchIds(SavedSearch saved) => guardRequest(() async {
    Future<api.PaginatedRecipeOverviewList?> load(int page) async {
      try {
        final response = await _api.apiRecipeList(
          page: page,
          pageSize: _idPageSize,
          // By name, recipes of the same name could swap pages; creation
          // times hardly ever tie.
          sortOrder: 'created_at',
          extra: {ExtraQueryInterceptor.paramsKey: saved.all},
        );
        return requireBody<api.PaginatedRecipeOverviewList>(response.data);
      } on DioException catch (e) {
        // Recipes were deleted since the first page.
        if (page > 1 && e.response?.statusCode == 404) return null;
        rethrow;
      }
    }

    final first = (await load(1))!;
    final ids = {for (final recipe in first.results) ?recipe.id};
    final pages = (first.count / _idPageSize).ceil();
    // The other pages a few at a time, to spare the server.
    for (var page = 2; page <= pages; page += _idParallelPages) {
      final bodies = await Future.wait([
        for (var p = page; p < page + _idParallelPages && p <= pages; p++)
          load(p),
      ]);
      for (final body in bodies.nonNulls) {
        ids.addAll([for (final recipe in body.results) ?recipe.id]);
      }
    }
    return ids;
  });

  Future<Response<api.PaginatedRecipeOverviewList>> _list(
    RecipeQuery query,
    int page,
    int pageSize,
    CancelSignal? cancel, {
    Map<String, Object>? extraQuery,
  }) {
    final text = query.text.trim();
    // Tandoor's default order is ours: by relevance with text, else by name.
    final sort = query.sort == null
        ? (sortOrder: null, random: null)
        : sortParams(query.effectiveSort);
    return _api.apiRecipeList(
      query: text.isEmpty ? null : text,
      // `foods_and` includes child foods (`include_children` defaults to
      // true), so filtering by "Wurzelgemüse" finds carrot recipes.
      foodsAnd: query.foodIds.isEmpty ? null : BuiltList.of(query.foodIds),
      keywordsAnd: query.keywordIds.isEmpty
          ? null
          : BuiltList.of(query.keywordIds),
      // Combined with the other parameters by AND, like all of them.
      foodsOr: query.anyFoodIds.isEmpty ? null : BuiltList.of(query.anyFoodIds),
      keywordsOr: query.anyKeywordIds.isEmpty
          ? null
          : BuiltList.of(query.anyKeywordIds),
      ratingGte: query.minRating,
      cookedonLte: switch (query.lastCookedBefore) {
        final day? => api.Date(day.year, day.month, day.day),
        null => null,
      },
      // `timescooked_lte` would leave out recipes cooked 0 times, so "never"
      // is the exact count (docs/TANDOOR_API.md).
      timescooked: query.neverCooked ? 0 : null,
      timescookedGte: query.neverCooked ? null : query.minTimesCooked,
      // An int on Tandoor, although the schema says boolean
      // (docs/TANDOOR_API.md).
      makenow: query.maxMissingFoods,
      booksOr: query.bookIds.isEmpty ? null : BuiltList.of(query.bookIds),
      createdby: query.createdBy,
      createdonGte: switch (query.createdAfter) {
        final day? => api.Date(day.year, day.month, day.day),
        null => null,
      },
      // A single key: Tandoor has no second key for ties, so recipes that
      // are equal can move between pages (docs/TANDOOR_API.md).
      sortOrder: sort.sortOrder,
      // Every page is drawn anew; the universal search drops repeats.
      random: sort.random,
      page: page,
      pageSize: pageSize,
      cancelToken: cancelTokenFor(cancel),
      // The saved search of a dynamic book, where it doesn't clash with
      // these (ExtraQueryInterceptor).
      extra: extraQuery == null
          ? null
          : {ExtraQueryInterceptor.paramsKey: extraQuery},
    );
  }

  @override
  Future<Recipe> fetchRecipe(
    int id, {
    bool allowCached = true,
    bool opened = true,
  }) async {
    // Nothing is cached here; see CachingRecipeRepository.
    // In parallel with the recipe. It's a detail: if it fails, the recipe
    // is shown without it.
    final cooked = opened ? _lastCooked(id) : Future<DateTime?>.value();
    final recipe = await guardRequest(() async {
      final response = await _api.apiRecipeRetrieve(id: id);
      return requireBody(response.data).toDomain();
    });
    if (recipe.lastCooked != null) return recipe;
    return recipe.copyWith(lastCooked: await cooked);
  }

  @override
  Future<Recipe> createRecipe(RecipeDraft draft) => guardRequest(() async {
    final response = await _api
        .apiRecipeCreate(recipe: draft.toApiRecipe())
        .whenComplete(forgetDiets);
    return requireBody(response.data).toDomain();
  });

  @override
  Future<Recipe> updateRecipe(int id, RecipeDraft draft) async {
    // In parallel, as in fetchRecipe.
    final cooked = _lastCooked(id);
    // A PATCH, so the fields a draft doesn't hold stay as they are
    // (docs/TANDOOR_API.md#recipe-writes). The response is the recipe as
    // saved, like a fetch.
    final recipe = await guardRequest(() async {
      final response = await _api
          .apiRecipePartialUpdate(
            id: id,
            patchedRecipe: draft.toPatchedRecipe(),
          )
          .whenComplete(forgetDiets);
      return requireBody(response.data).toDomain();
    });
    if (recipe.lastCooked != null) return recipe;
    return recipe.copyWith(lastCooked: await cooked);
  }

  @override
  Future<void> deleteRecipe(int id) => guardRequest(() async {
    await _api.apiRecipeDestroy(id: id);
    forgetDiets();
  });

  @override
  Future<Uri> uploadImage(
    int id,
    ImageUpload image, {
    void Function(double progress)? onProgress,
  }) async {
    final path = await _putImage(
      id,
      FormData.fromMap({
        'image': MultipartFile.fromBytes(
          image.bytes,
          filename: image.fileName,
          contentType: DioMediaType.parse(image.mimeType),
        ),
      }),
      upload: true,
      onProgress: onProgress,
    );
    return _imageUrl(path);
  }

  @override
  Future<Uri> importImage(int id, Uri url) async {
    final String? path;
    try {
      path = await _putImage(
        id,
        FormData.fromMap({'image_url': url.toString()}),
      );
    } on ServerFailure catch (failure) {
      // Loaded, but not an image Tandoor takes: then it keeps the old photo.
      // Removed here, so that a failed import always leaves none.
      if (failure.statusCode == 400) {
        try {
          await removeImage(id);
        } on Failure {
          // Then the old photo stays; why the import failed matters more.
        }
      }
      rethrow;
    }
    // Without a photo if the server couldn't load it
    // (docs/TANDOOR_API.md#recipe-images).
    return _imageUrl(path);
  }

  /// [path] is relative to the server's origin (`/media/recipes/…`, or
  /// wherever `MEDIA_URL` puts it), like the absolute URL a fetch would give.
  Uri _imageUrl(String? path) => path == null || path.isEmpty
      ? throw const ServerFailure(cause: 'No image path')
      : Uri.parse(_dio.options.baseUrl).resolve(path);

  @override
  Future<void> removeImage(int id) async {
    // A form without `image` and `image_url` clears the image
    // (docs/TANDOOR_API.md#recipe-images).
    await _putImage(id, FormData());
  }

  /// `PUT /api/recipe/{id}/image/` with [form]; returns the path of the
  /// image the recipe has now, `null` for none.
  ///
  /// An [upload] that ends without an answer fails with
  /// [UploadInterruptedFailure]: a proxy refusing the size often resets the
  /// connection instead of answering 413 (docs/TANDOOR_API.md#recipe-images).
  Future<String?> _putImage(
    int id,
    FormData form, {
    bool upload = false,
    void Function(double progress)? onProgress,
  }) async {
    final Response<Object?> response;
    try {
      response = await _dio.put<Object?>(
        '/api/recipe/$id/image/',
        data: form,
        onSendProgress: onProgress == null
            ? null
            : (sent, total) => onProgress(total <= 0 ? 0 : sent / total),
        options: Options(
          // Sending a large photo over a slow connection, then Tandoor
          // scaling it, takes longer than an ordinary request may. On the
          // web this is the whole request's timeout.
          receiveTimeout: _imageTimeout,
        ),
      );
    } on DioException catch (e) {
      // A reset while sending is `connectionError` on the web, and
      // `unknown` (a SocketException) on native.
      if (upload &&
          e.response == null &&
          (e.type == DioExceptionType.connectionError ||
              e.type == DioExceptionType.unknown)) {
        throw const UploadInterruptedFailure();
      }
      throw failureFromDioException(e);
    }
    return switch (response.data) {
      {'image': final String? path} => path,
      final body => throw ServerFailure(cause: body),
    };
  }

  @override
  Future<void> recordView(int id) => guardRequest(() async {
    // Tandoor keeps one view per recipe and user every 5 minutes, so opening
    // a recipe again soon after doesn't add one (docs/TANDOOR_API.md).
    await _api.apiViewLogCreate(viewLog: api.ViewLog((b) => b..recipe = id));
  });

  Future<DateTime?> _lastCooked(int id) async {
    try {
      return await lastCooked?.call(id);
    } on Failure {
      return null;
    }
  }
}

/// How long an image upload may take.
const _imageTimeout = Duration(minutes: 5);

/// Recipes per request when loading every recipe a saved search finds; the
/// most Tandoor allows for recipes.
const _idPageSize = 100;

/// How many of those requests run at once.
const _idParallelPages = 4;

/// How long a dynamic book's saved search, and what it finds, is reused for
/// the later pages of a search.
const _savedSearchLifetime = Duration(minutes: 1);

/// Where a saved search comes from: a dynamic book or a saved filter, by id.
typedef _SavedSearchSource = ({bool book, int id});

/// How long it is reused for first pages, which belong to one search.
const _sameSearch = Duration(seconds: 5);
