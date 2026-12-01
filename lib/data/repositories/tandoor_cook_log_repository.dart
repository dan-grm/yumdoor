import 'dart:math';

import 'package:dio/dio.dart';
import 'package:tandoor_api/tandoor_api.dart' as api;

import '../../core/failures.dart';
import '../../domain/models/cook_log.dart';
import '../../domain/models/recipe_summary.dart';
import '../../domain/repositories/cook_log_repository.dart';
import '../api/api_failures.dart';
import '../mappers/cook_log_mapper.dart';
import '../mappers/mapping.dart';
import '../mappers/recipe_mapper.dart';
import 'current_user.dart';

/// Cook log entries per request page; the server allows up to 200.
const _pageSize = 100;

/// How many pages [TandoorCookLogRepository.lastCooked] reads at most, from
/// the newest. Older entries of the current user are not found.
const _maxPages = 3;

/// How many pages [TandoorCookLogRepository.recent] reads at most, from the
/// newest.
const _maxRecentPages = 5;

/// How many pages one call of [TandoorCookLogRepository.feed] reads at most,
/// e.g. in a log of mostly private recipes; the cursor goes on from there.
const _maxFeedPages = 8;

/// Entries per page of [TandoorCookLogRepository.history]: the server's
/// maximum.
const _historyPageSize = 200;

/// How many recipes [TandoorCookLogRepository.recent] and
/// [TandoorCookLogRepository.feed] load at once.
const _parallelRecipes = 6;

/// How long [TandoorCookLogRepository.recent] skips a recipe the server
/// refused to send; its author may share it meanwhile.
const _hiddenFor = Duration(minutes: 15);

/// Edits go through [Dio] directly: the generated `PatchedCookLog` leaves
/// `null` fields out, so it can't clear a rating or comment.
class TandoorCookLogRepository implements CookLogRepository {
  /// [storedRecipe] gives a recipe stored for offline use, if there is one,
  /// so [recent] and [feed] don't have to fetch it. A stored copy is trusted:
  /// a recipe made private since it was stored still shows, as it was stored.
  ///
  /// [feedPageSize] entries are read per server page of the feed; smaller
  /// than for [recent], so a feed page loads only the recipes it shows. A
  /// feed page has at least four fifths of it, unless it reaches the oldest.
  TandoorCookLogRepository(
    this._api,
    this._dio, {
    CurrentUser? currentUser,
    this.storedRecipe,
    this.feedPageSize = 25,
  }) : _currentUser = currentUser ?? CurrentUser(_api) {
    RangeError.checkValueInInterval(feedPageSize, 1, 200, 'feedPageSize');
  }

  final int feedPageSize;
  int get _feedMinimum => max(1, feedPageSize * 4 ~/ 5);

  final api.ApiApi _api;
  final Dio _dio;
  final CurrentUser _currentUser;

  /// The stored copy of a recipe, `null` if there is none. May throw.
  final Future<RecipeSummary?> Function(int id)? storedRecipe;

  @override
  Future<CookLog> create(NewCookLog entry) => guardRequest(() async {
    final response = await _api.apiCookLogCreate(cookLog: entry.toApi());
    return requireBody(response.data).toDomain();
  });

  /// The server also lets admins change others' entries; Yumdoor doesn't, so
  /// the entry is read first.
  @override
  Future<CookLog> update(int id, CookLogEdit edit) => guardRequest(() async {
    await _requireOwn(id);
    final response = await _dio.patch<Object?>(
      '/api/cook-log/$id/',
      data: edit.toApiJson(),
    );
    return _parse(response.data).toDomain();
  });

  /// Checks the author first, as [update] does.
  @override
  Future<void> delete(int id) => guardRequest(() async {
    await _requireOwn(id);
    await _api.apiCookLogDestroy(id: id);
  });

  /// Throws [UnauthorizedFailure] unless the entry [id] is the current
  /// user's.
  Future<void> _requireOwn(int id) async {
    final user = _currentUser.id();
    final entry = requireBody((await _api.apiCookLogRetrieve(id: id)).data);
    if (entry.createdBy?.id != await user) throw const UnauthorizedFailure();
  }

  static api.CookLog _parse(Object? json) {
    try {
      return requireBody(
        api.standardSerializers.deserializeWith(
          api.CookLog.serializer,
          requireBody(json),
        ),
      );
    } on FormatException {
      rethrow;
    } on Object catch (e) {
      // built_value throws its own error types for unexpected JSON.
      throw FormatException('Unexpected cook log entry: $e');
    }
  }

  /// Reads `?recipe=` by `count`, from the last page back to page 1, as a
  /// deletion meanwhile moves entries towards page 1 and not past what is
  /// still to be read; the pages after the counted last one hold entries
  /// logged meanwhile. An entry read twice counts once. Most recipes fit on
  /// page 1.
  @override
  Future<CookLogHistory> history(int recipeId) => guardRequest(() async {
    final first = await _page(1, pageSize: _historyPageSize, recipe: recipeId);
    final entries = <int, CookLog>{};
    void add(api.PaginatedCookLogList page) {
      for (final result in page.results) {
        final entry = result.toDomain();
        entries[entry.id] = entry;
      }
    }

    if (first.next == null) {
      add(first);
    } else {
      Future<api.PaginatedCookLogList?> page(int number) =>
          _pageIfAny(number, pageSize: _historyPageSize, recipe: recipeId);
      final lastPage = (first.count / _historyPageSize).ceil();
      for (var number = lastPage; ; number++) {
        final newer = await page(number);
        if (newer != null) add(newer);
        if (newer?.next == null) break;
      }
      for (var number = lastPage - 1; number >= 1; number--) {
        // Gone: entries were deleted since the count.
        if (await page(number) case final older?) add(older);
      }
    }
    return CookLogHistory(entries: entries.values.toList()..sort(_newestFirst));
  });

  /// The recipes of the feed's entries, from its first page on (`null`:
  /// gone or not visible). A refresh starts a new one.
  var _feedRecipes = <int, RecipeSummary?>{};

  /// The log is ordered by id only (docs/TANDOOR_API.md#cook-log-ratings-comments-feed),
  /// so this reads pages of [feedPageSize] from the end, as [recent] does,
  /// until it has [_feedMinimum] entries. The cursor holds the next page and
  /// the lowest id shown. New entries don't move older ones between pages; a
  /// deletion moves them towards page 1, where the id filters out those
  /// shown already. So "load more" neither skips nor repeats an entry.
  /// Entries logged after the first page was read show after a refresh.
  @override
  Future<CookLogFeedPage> feed({CookLogFeedCursor? cursor}) => guardRequest(
    () async {
      int number;
      int? beforeId;
      // Page 1 as read for the count, if it is the only one. With others, a
      // deletion since may move an entry onto it, so it is read again.
      api.PaginatedCookLogList? only;
      if (cursor == null) {
        _feedRecipes = {};
        final first = await _page(1, pageSize: feedPageSize);
        number = (first.count / feedPageSize).ceil();
        if (number == 1) only = first;
      } else {
        number = cursor.page;
        beforeId = cursor.beforeId;
      }
      // This call's, even if a refresh starts a new one meanwhile.
      final recipes = _feedRecipes;
      // Recipes the server failed to send: asked for again with the next
      // page and before returning.
      final failed = <int>{};
      final entries = <CookLog>[];
      var shown = 0;
      for (
        var read = 0;
        number >= 1 && shown < _feedMinimum && read < _maxFeedPages;
        read++
      ) {
        final page = only ?? await _pageIfAny(number, pageSize: feedPageSize);
        number--;
        // Gone: entries were deleted since the count.
        if (page == null) continue;
        final added = [
          for (final result in page.results)
            if (beforeId == null || requireId(result.id, 'CookLog') < beforeId)
              result.toDomain(),
        ];
        if (added.isEmpty) continue;
        // Pages are in id order, so this also skips the entries of this
        // call that a deletion moved onto the next page.
        beforeId = added.map((e) => e.id).reduce(min);
        entries.addAll(added);
        await _loadRecipes(
          {for (final e in added) e.recipeId},
          recipes,
          failed: failed,
        );
        shown += added.where((e) => recipes[e.recipeId] != null).length;
        failed
          ..forEach(recipes.remove)
          ..clear();
      }
      // The cursor moves past every entry read, so their recipes are asked
      // for once more; one the server still fails to send is left out here
      // and asked for again on the next call.
      await _loadRecipes(
        {for (final e in entries) e.recipeId},
        recipes,
        failed: failed,
      );
      final items = [
        for (final entry in entries..sort(_newestFirst))
          if (recipes[entry.recipeId] case final recipe?)
            RecentCookLog(entry: entry, recipe: recipe),
      ];
      failed.forEach(recipes.remove);
      return CookLogFeedPage(
        items: items,
        next: number >= 1
            ? CookLogFeedCursor(page: number, beforeId: beforeId)
            : null,
      );
    },
  );

  /// Nothing is stored here; see `CachingCookLogRepository`.
  @override
  Future<CookLogFeedPage?> storedRecent() async => null;

  /// Tandoor 2.6.15 always sends `last_cooked: null` on recipes
  /// (docs/TANDOOR_API.md#cook-log-ratings-comments-feed), so this reads the
  /// recipe's cook log. It lists every user's entries by id, oldest first;
  /// the newest pages are searched for the current user's.
  @override
  Future<DateTime?> lastCooked(int recipeId) => guardRequest(() async {
    Future<api.PaginatedCookLogList> page(int number) async => requireBody(
      (await _api.apiCookLogList(
        recipe: recipeId,
        page: number,
        pageSize: _pageSize,
      )).data,
    );

    // Most recipes have fewer entries than one page, so page 1 usually
    // answers it. The user is looked up meanwhile.
    final user = _currentUser.id();
    final first = await page(1);
    final userId = await user;
    final lastPage = (first.count / _pageSize).ceil();
    DateTime? latest;
    for (var number = lastPage; number >= 1; number--) {
      if (lastPage - number >= _maxPages) break;
      final entries = number == 1 ? first : await page(number);
      final before = latest;
      var own = false;
      for (final entry in entries.results) {
        final createdAt = entry.createdAt;
        if (entry.createdBy?.id != userId || createdAt == null) continue;
        own = true;
        if (latest == null || createdAt.isAfter(latest)) latest = createdAt;
      }
      // Done at a second page with the user's entries that brought nothing
      // newer: an entry logged later may carry an older date than those
      // before it, but older pages rarely beat two.
      if (own && before != null && latest == before) break;
    }
    return latest;
  });

  /// The space's cook log is ordered by id, oldest first, with no other
  /// order (docs/TANDOOR_API.md#cook-log-ratings-comments-feed), so this reads
  /// pages from the end and sorts them by `created_at`. Entries that were
  /// created long ago with a newer date are missed. Only the recipes of the
  /// entries it returns are loaded, each once.
  @override
  Future<List<RecentCookLog>> recent({int limit = 20, DateTime? since}) =>
      guardRequest(() async {
        RangeError.checkNotNegative(limit, 'limit');
        if (limit == 0) return const [];
        final first = await _page(1);
        final lastPage = (first.count / _pageSize).ceil();
        // The newest pages, without a gap.
        final numbers = [
          for (var n = lastPage; n > lastPage - _maxRecentPages && n >= 1; n--)
            n,
        ];
        // By id: deletions between requests move entries across pages.
        final entries = <int, CookLog>{};
        final recipes = <int, RecipeSummary?>{};
        var picked = const <RecentCookLog>[];
        var reachedSince = false;
        for (var i = 0; i < numbers.length; i++) {
          final number = numbers[i];
          // Page 1 is read again if there are others: a deletion since may
          // have moved an entry onto it.
          final page = lastPage == 1 ? first : await _pageIfAny(number);
          // Gone: entries were deleted since the count.
          if (page == null) continue;
          // The last page may hold only a few entries; only a full one counts.
          var allBefore = page.results.length >= _pageSize;
          for (final result in page.results) {
            final entry = result.toDomain();
            if (since != null && entry.createdAt.isBefore(since)) continue;
            allBefore = false;
            entries[entry.id] = entry;
          }
          // Dates don't follow ids exactly, so one old entry doesn't end
          // it; a full page of only old ones does.
          if (allBefore) reachedSince = true;
          // Entries created since the count are on the page after it.
          if (number == lastPage && number > 1 && page.next != null) {
            numbers.insert(i + 1, number + 1);
            continue;
          }
          final sorted = entries.values.toList()..sort(_newestFirst);
          picked = await _pick(sorted, limit, recipes);
          if (picked.length >= limit || reachedSince) break;
        }
        return picked;
      });

  /// The first [limit] of [entries] whose recipe the user can see, loading
  /// the recipes that aren't in [recipes] yet (`null` there: gone or not
  /// visible).
  Future<List<RecentCookLog>> _pick(
    List<CookLog> entries,
    int limit,
    Map<int, RecipeSummary?> recipes,
  ) async {
    while (true) {
      final picked = <RecentCookLog>[];
      final unknown = <int>{};
      var waiting = 0;
      for (final entry in entries) {
        if (picked.length + waiting >= limit) break;
        final id = entry.recipeId;
        if (!recipes.containsKey(id)) {
          unknown.add(id);
          waiting++;
        } else if (recipes[id] case final recipe?) {
          picked.add(RecentCookLog(entry: entry, recipe: recipe));
        }
      }
      if (unknown.isEmpty) return picked;
      await _loadRecipes(unknown, recipes);
    }
  }

  /// Loads the recipes [ids] that aren't in [recipes] yet into it, a few
  /// at a time.
  /// The ids of those the server failed to send go to [failed].
  Future<void> _loadRecipes(
    Set<int> ids,
    Map<int, RecipeSummary?> recipes, {
    Set<int>? failed,
  }) async {
    final missing = ids.where((id) => !recipes.containsKey(id)).toList();
    for (var start = 0; start < missing.length; start += _parallelRecipes) {
      await Future.wait([
        for (final id in missing.skip(start).take(_parallelRecipes))
          _recipe(id, failed: failed).then((r) => recipes[id] = r),
      ]);
    }
  }

  /// Recipes the server refused to send (someone else's private ones), with
  /// when it did. They aren't asked for again for [_hiddenFor].
  final _hiddenRecipes = <int, DateTime>{};

  /// The recipe [id], `null` if it is gone or the user can't see it.
  Future<RecipeSummary?> _recipe(int id, {Set<int>? failed}) async {
    if (_hiddenRecipes[id] case final since?) {
      if (DateTime.now().difference(since) < _hiddenFor) return null;
      _hiddenRecipes.remove(id);
    }
    try {
      if (await storedRecipe?.call(id) case final stored?) return stored;
    } on Object {
      // The stored copy is a shortcut; ask the server.
    }
    try {
      return await guardRequest(() async {
        final response = await _api.apiRecipeRetrieve(id: id);
        return requireBody(response.data).toDomain().summary;
      });
    } on NotFoundFailure {
      return null;
    } on UnauthorizedFailure {
      // Someone else's private recipe: Tandoor lists its cook log entries
      // but answers 403 for the recipe. (Each 403 also makes the app check
      // its token, which finds it valid; hence [_hiddenRecipes].)
      _hiddenRecipes[id] = DateTime.now();
      return null;
    } on ServerFailure {
      // One recipe the server can't send doesn't hide the others.
      failed?.add(id);
      return null;
    }
  }

  /// The page [number] of the space's cook log, or of the [recipe]'s.
  Future<api.PaginatedCookLogList> _page(
    int number, {
    int pageSize = _pageSize,
    int? recipe,
  }) => guardRequest(() async {
    final response = await _api.apiCookLogList(
      page: number,
      pageSize: pageSize,
      recipe: recipe,
    );
    return requireBody(response.data);
  });

  /// [_page], `null` if there is no such page (any more).
  Future<api.PaginatedCookLogList?> _pageIfAny(
    int number, {
    int pageSize = _pageSize,
    int? recipe,
  }) async {
    try {
      return await _page(number, pageSize: pageSize, recipe: recipe);
    } on NotFoundFailure {
      return null;
    }
  }
}

/// Newest `createdAt` first; equal dates by id, newest first.
int _newestFirst(CookLog a, CookLog b) =>
    switch (b.createdAt.compareTo(a.createdAt)) {
      0 => b.id.compareTo(a.id),
      final order => order,
    };
