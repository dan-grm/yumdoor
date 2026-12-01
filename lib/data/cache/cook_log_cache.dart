import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/models/cook_log.dart';
import '../../domain/models/recipe_summary.dart';
import '../../domain/models/user_ref.dart';
import 'cache_database.dart';

/// The first page of the cook log feed as last read, the cook history of
/// the recipes in the recipe cache and the current user's id, in the
/// [CacheDatabase]. Cleared with the rest of the cache (`RecipeCache.clear`).
///
/// Every write takes the [epoch] noted before the server was asked and
/// does nothing if the cache was cleared since.
class CookLogCache {
  CookLogCache(this._db, {DateTime Function()? clock})
    : _now = clock ?? DateTime.now;

  final CacheDatabase _db;
  final DateTime Function() _now;

  static const _feedKey = 'cookLog.feed';
  static const _userKey = 'user.id';

  /// How long a history is kept although its recipe isn't stored: the
  /// recipe is read at the same time and stored after it.
  static const _pendingRecipe = Duration(minutes: 1);

  /// The number to pass to the writes for a read that starts now.
  int get epoch => _db.clears;

  /// Stores [items] as the first page of the feed, read from the server
  /// just now.
  Future<void> putFeed(List<RecentCookLog> items, {required int epoch}) =>
      _db.transaction(() async {
        if (_db.clears != epoch) return;
        await _putFeed(items, _now());
      });

  Future<void> _putFeed(List<RecentCookLog> items, DateTime storedAt) => _db
      .into(_db.cachedValues)
      .insertOnConflictUpdate(
        CachedValuesCompanion.insert(
          key: _feedKey,
          json: jsonEncode({
            'storedAt': storedAt.millisecondsSinceEpoch,
            'items': [
              for (final item in items)
                {
                  'entry': _entryToJson(item.entry),
                  'recipe': item.recipe.toJson(),
                },
            ],
          }),
        ),
      );

  /// The stored first page of the feed, with when it was read
  /// ([CookLogFeedPage.cachedAt]) and no page after it; `null` if none is
  /// stored or it can't be read.
  Future<CookLogFeedPage?> feed() async {
    final stored = await _storedFeed();
    if (stored == null) return null;
    return CookLogFeedPage(items: stored.items, cachedAt: stored.storedAt);
  }

  Future<({List<RecentCookLog> items, DateTime storedAt})?>
  _storedFeed() async {
    final row = await (_db.select(
      _db.cachedValues,
    )..where((r) => r.key.equals(_feedKey))).getSingleOrNull();
    if (row == null) return null;
    try {
      final json = jsonDecode(row.json) as Map<String, dynamic>;
      return (
        items: [
          for (final item in json['items'] as List<dynamic>)
            RecentCookLog(
              entry: _entryFromJson(
                (item as Map<String, dynamic>)['entry'] as Map<String, dynamic>,
              ),
              recipe: RecipeSummary.fromJson(
                item['recipe'] as Map<String, dynamic>,
              ),
            ),
        ],
        storedAt: DateTime.fromMillisecondsSinceEpoch(json['storedAt'] as int),
      );
    } on Object {
      // Only if a model changed without a new cache version.
      await (_db.delete(
        _db.cachedValues,
      )..where((r) => r.key.equals(_feedKey))).go();
      return null;
    }
  }

  /// Stores [entries] as the cook history of the recipe [recipeId], read
  /// from the server just now. Histories are kept only for recipes in the
  /// recipe cache: those of recipes no longer in it go, unless they were
  /// stored in the last [_pendingRecipe] (their recipe may still be being
  /// stored).
  Future<void> putHistory(
    int recipeId,
    List<CookLog> entries, {
    required int epoch,
  }) => _db.transaction(() async {
    if (_db.clears != epoch) return;
    await _db
        .into(_db.cachedCookHistories)
        .insertOnConflictUpdate(
          CachedCookHistoriesCompanion.insert(
            recipeId: Value(recipeId),
            json: jsonEncode([for (final e in entries) _entryToJson(e)]),
            storedAt: _now().millisecondsSinceEpoch,
          ),
        );
    final cached = _db.selectOnly(_db.cachedRecipes)
      ..addColumns([_db.cachedRecipes.id]);
    final recent = _now().subtract(_pendingRecipe).millisecondsSinceEpoch;
    await (_db.delete(_db.cachedCookHistories)..where(
          (r) =>
              r.recipeId.isNotInQuery(cached) &
              r.storedAt.isSmallerThanValue(recent),
        ))
        .go();
  });

  /// The stored cook history of the recipe [recipeId], with when it was
  /// read ([CookLogHistory.cachedAt]); `null` if none is stored, the recipe
  /// isn't in the recipe cache or it can't be read (the row is then
  /// dropped).
  Future<CookLogHistory?> history(int recipeId) async {
    final recipe =
        await (_db.selectOnly(_db.cachedRecipes)
              ..addColumns([_db.cachedRecipes.id])
              ..where(_db.cachedRecipes.id.equals(recipeId)))
            .getSingleOrNull();
    if (recipe == null) return null;
    final row = await (_db.select(
      _db.cachedCookHistories,
    )..where((r) => r.recipeId.equals(recipeId))).getSingleOrNull();
    if (row == null) return null;
    try {
      return CookLogHistory(
        entries: [
          for (final json in jsonDecode(row.json) as List<dynamic>)
            _entryFromJson(json as Map<String, dynamic>),
        ],
        cachedAt: DateTime.fromMillisecondsSinceEpoch(row.storedAt),
      );
    } on Object {
      // Only if a model changed without a new cache version.
      await (_db.delete(
        _db.cachedCookHistories,
      )..where((r) => r.recipeId.equals(recipeId))).go();
      return null;
    }
  }

  /// Shows [entry], saved on the server just now, in what is stored: in
  /// place of the entry with its id in the feed, and in the history of its
  /// recipe (newest first, where it is stored). When the lists were read
  /// stays as it is.
  Future<void> putEntry(CookLog entry, {required int epoch}) =>
      _db.transaction(() async {
        if (_db.clears != epoch) return;
        await _changeFeed(
          (items) => [
            for (final item in items)
              if (item.entry.id == entry.id)
                RecentCookLog(entry: entry, recipe: item.recipe)
              else
                item,
          ],
        );
        await _changeHistories(
          (recipeId, entries) => [
            for (final e in entries)
              if (e.id != entry.id) e,
            if (recipeId == entry.recipeId) entry,
          ],
        );
      });

  /// Drops the entry [id], deleted on the server just now, from what is
  /// stored.
  Future<void> removeEntry(int id, {required int epoch}) =>
      _db.transaction(() async {
        if (_db.clears != epoch) return;
        await _changeFeed(
          (items) => [
            for (final item in items)
              if (item.entry.id != id) item,
          ],
        );
        await _changeHistories(
          (_, entries) => [
            for (final e in entries)
              if (e.id != id) e,
          ],
        );
      });

  Future<void> _changeFeed(
    List<RecentCookLog> Function(List<RecentCookLog> items) change,
  ) async {
    final stored = await _storedFeed();
    if (stored == null) return;
    await _putFeed(
      change(stored.items)..sort((a, b) => _newestFirst(a.entry, b.entry)),
      stored.storedAt,
    );
  }

  Future<void> _changeHistories(
    List<CookLog> Function(int recipeId, List<CookLog> entries) change,
  ) async {
    for (final row in await _db.select(_db.cachedCookHistories).get()) {
      final List<CookLog> entries;
      try {
        entries = [
          for (final json in jsonDecode(row.json) as List<dynamic>)
            _entryFromJson(json as Map<String, dynamic>),
        ];
      } on Object {
        continue;
      }
      final changed = change(row.recipeId, entries)..sort(_newestFirst);
      await (_db.update(
        _db.cachedCookHistories,
      )..where((r) => r.recipeId.equals(row.recipeId))).write(
        CachedCookHistoriesCompanion(
          json: Value(jsonEncode([for (final e in changed) _entryToJson(e)])),
        ),
      );
    }
  }

  /// Stores [id] as the current user's.
  Future<void> putUserId(int id, {required int epoch}) =>
      _db.transaction(() async {
        if (_db.clears != epoch) return;
        await _db
            .into(_db.cachedValues)
            .insertOnConflictUpdate(
              CachedValuesCompanion.insert(key: _userKey, json: jsonEncode(id)),
            );
      });

  /// The stored id of the current user, or `null`.
  Future<int?> userId() async {
    final row = await (_db.select(
      _db.cachedValues,
    )..where((r) => r.key.equals(_userKey))).getSingleOrNull();
    if (row == null) return null;
    return switch (jsonDecode(row.json)) {
      final int id => id,
      _ => null,
    };
  }
}

int _newestFirst(CookLog a, CookLog b) =>
    switch (b.createdAt.compareTo(a.createdAt)) {
      0 => b.id.compareTo(a.id),
      final order => order,
    };

Map<String, Object?> _entryToJson(CookLog entry) => {
  'id': entry.id,
  'recipeId': entry.recipeId,
  'servings': entry.servings,
  'rating': entry.rating,
  'comment': entry.comment,
  'createdBy': entry.createdBy?.toJson(),
  'createdAt': entry.createdAt.toIso8601String(),
};

CookLog _entryFromJson(Map<String, dynamic> json) => CookLog(
  id: json['id'] as int,
  recipeId: json['recipeId'] as int,
  servings: json['servings'] as int?,
  rating: json['rating'] as int?,
  comment: json['comment'] as String?,
  createdBy: switch (json['createdBy']) {
    final Map<String, dynamic> user => UserRef.fromJson(user),
    _ => null,
  },
  createdAt: DateTime.parse(json['createdAt'] as String),
);
