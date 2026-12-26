import 'dart:async';

import '../../core/failures.dart';
import '../../domain/models/recipe.dart';
import '../../domain/models/shopping.dart';
import '../../domain/repositories/shopping_repository.dart';
import '../../domain/services/recipe_shopping.dart';
import '../../domain/services/shopping_edit.dart';
import 'shopping_cache.dart';

/// Reads the shopping list from the server and keeps it in the
/// [ShoppingCache], which answers a full read when the server can't be
/// reached ([OfflineFailure]); so do the supermarkets.
///
/// The stored list follows what the server says: full reads replace it,
/// incremental reads are merged into it, and the check-offs, added items and
/// deletions the server accepted are applied to it. Recipes added to the
/// list show up with the next read. Changes are only made online (offline
/// is read-only).
///
/// Cache writes run one after another, in the order the server answered.
/// A read that answers late doesn't undo what is stored already: a full
/// read older than the stored one is dropped, and no read touches an entry
/// changed here, or stored from a newer read, after it started.
///
/// One repository serves one session: once the cache is cleared (logout),
/// it stores nothing more.
class CachingShoppingRepository implements ShoppingRepository {
  CachingShoppingRepository(this._remote, this._cache) : _epoch = _cache.epoch;

  final ShoppingRepository _remote;
  final ShoppingCache _cache;

  /// [ShoppingCache.epoch] when this session started.
  final int _epoch;

  var _closed = false;
  Future<void> _writes = Future.value();

  /// Counts reads started and changes accepted, to order them.
  var _clock = 0;

  /// For each entry, when what is stored of it was last set: the [_clock]
  /// of a change made here, or of the start of the read it comes from.
  final _setAt = <int, int>{};

  /// For each entry, when the food stored with it last came from the
  /// server: the [_clock] of the start of the read, or of a change whose
  /// answer had it. Check-offs don't count: they keep the stored food.
  final _foodAt = <int, int>{};

  void _foodFrom(Iterable<int> ids, int at) {
    for (final id in ids) {
      if ((_foodAt[id] ?? -1) < at) _foodAt[id] = at;
    }
  }

  /// The supermarket categories set here, by food id, with the [_clock] of
  /// when the server had them: entries don't change on the server when
  /// their food does, so reads that started before bring the old one.
  final _categories = <int, ({SupermarketCategory? category, int at})>{};

  /// When the full read the stored list comes from started.
  var _storedFullRead = -1;

  /// When the newest read stored started, so `syncedAt` doesn't go back.
  var _storedRead = -1;

  /// The ids of the entries set by something newer than [start].
  Set<int> _setSince(int start) => {
    for (final MapEntry(key: id, value: at) in _setAt.entries)
      if (at > start) id,
  };

  void _set(Iterable<int> ids, int at) {
    for (final id in ids) {
      if ((_setAt[id] ?? -1) < at) _setAt[id] = at;
    }
  }

  /// Notes that the entries with [ids] were just changed here.
  void _changed(Iterable<int> ids) => _set(ids, ++_clock);

  /// Stops storing: the session ended, and logout clears the cache.
  void close() => _closed = true;

  /// Runs [write] after the earlier ones; failures are ignored.
  void _store(Future<void> Function() write) {
    if (_closed) return;
    _writes = _writes.then((_) async {
      if (_closed) return;
      try {
        await write();
      } on Object {
        // The cache is a convenience; the next read stores the list again.
      }
    });
  }

  @override
  Future<ShoppingListSnapshot> fetch({DateTime? updatedAfter}) async {
    final start = ++_clock;
    final ShoppingListSnapshot snapshot;
    try {
      snapshot = await _remote.fetch(updatedAfter: updatedAfter);
    } on OfflineFailure {
      // Only a full read can stand in for the list.
      if (updatedAfter != null) rethrow;
      // With the changes the server accepted so far.
      await _writes;
      return await _read(_cache.list) ?? (throw const OfflineFailure());
    }
    _store(() async {
      // A newer full read is stored already.
      if (start < _storedFullRead) return;
      final keep = _setSince(start);
      final newest = start > _storedRead;
      if (updatedAfter == null) {
        await _cache.putList(
          snapshot,
          keep: keep,
          keepSyncedAt: !newest,
          epoch: _epoch,
        );
      } else {
        await _cache.merge(
          snapshot,
          keep: keep,
          keepSyncedAt: !newest,
          epoch: _epoch,
        );
      }
      if (updatedAfter == null) _storedFullRead = start;
      if (newest) _storedRead = start;
      _set([for (final entry in snapshot.entries) entry.id], start);
      _foodFrom([
        for (final entry in snapshot.entries)
          if (!keep.contains(entry.id)) entry.id,
      ], start);
      // Last: the read is stored even if this fails.
      await _storeCategories(start);
      // The server had them when the read started.
      if (updatedAfter == null) {
        _categories.removeWhere((_, change) => change.at < start);
      }
    });
    return snapshot;
  }

  @override
  Future<void> setChecked(Set<int> ids, {required bool checked}) async {
    await _remote.setChecked(ids, checked: checked);
    _changed(ids);
    _store(() => _cache.setChecked(ids, checked: checked, epoch: _epoch));
  }

  @override
  Future<List<Supermarket>> supermarkets() async {
    final List<Supermarket> supermarkets;
    try {
      supermarkets = await _remote.supermarkets();
    } on OfflineFailure {
      return await _read(_cache.supermarkets) ?? (throw const OfflineFailure());
    }
    _store(() => _cache.putSupermarkets(supermarkets, epoch: _epoch));
    return supermarkets;
  }

  @override
  Future<List<SupermarketCategory>> categories() => _remote.categories();

  @override
  Future<SupermarketCategory> createCategory(String name) =>
      _remote.createCategory(name);

  /// The stored entries of the food move into [category], too, so the list
  /// shown offline groups them there, also when a read that started before
  /// is stored later.
  @override
  Future<void> setFoodCategory(
    int foodId,
    SupermarketCategory? category,
  ) async {
    await _remote.setFoodCategory(foodId, category);
    final at = ++_clock;
    _categories[foodId] = (category: category, at: at);
    _store(() => _storeCategories(at - 1));
  }

  /// Moves the stored entries of the foods whose category was set here
  /// after [start] into it, except entries whose food came from the server
  /// later ([_foodAt]), which may bring a category set again since.
  Future<void> _storeCategories(int start) async {
    final newer = {
      for (final MapEntry(key: foodId, value: change) in _categories.entries)
        if (change.at > start) foodId: change,
    };
    if (newer.isEmpty) return;
    final stored = await _cache.list();
    if (stored == null) return;
    final moved = [
      for (final entry in stored.entries)
        if (newer[entry.food.id] case (:final category, :final at)
            when (_foodAt[entry.id] ?? -1) < at)
          entry.copyWith(food: entry.food.copyWith(category: category)),
    ];
    if (moved.isNotEmpty) await _cache.replace(moved, epoch: _epoch);
  }

  @override
  Future<RecipeShopping> addRecipe(
    Recipe recipe,
    double servings, {
    int? mealPlanId,
    Set<int>? ingredientIds,
    Object? attempt,
  }) => _remote.addRecipe(
    recipe,
    servings,
    mealPlanId: mealPlanId,
    ingredientIds: ingredientIds,
    attempt: attempt,
  );

  @override
  Future<ShoppingEntry> addItem(
    int foodId,
    double amount, {
    int? unitId,
    String note = '',
  }) async {
    final entry = await _remote.addItem(
      foodId,
      amount,
      unitId: unitId,
      note: note,
    );
    _changed([entry.id]);
    _foodFrom([entry.id], _clock);
    _store(() => _cache.add(entry, epoch: _epoch));
    return entry;
  }

  @override
  Future<List<ShoppingEntry>> editEntries(
    Iterable<ShoppingEntryEdit> edits,
  ) async {
    final edited = await _remote.editEntries(edits);
    _changed([for (final entry in edited) entry.id]);
    _foodFrom([for (final entry in edited) entry.id], _clock);
    _store(() => _cache.replace(edited, epoch: _epoch));
    return edited;
  }

  @override
  Future<void> deleteEntries(Iterable<ShoppingEntry> entries) async {
    final list = entries.toList();
    await _remote.deleteEntries(list);
    final ids = {for (final entry in list) entry.id};
    _changed(ids);
    _store(() => _cache.remove(ids, epoch: _epoch));
  }

  Future<T?> _read<T>(Future<T?> Function() read) async {
    try {
      return await read();
    } on Object {
      return null;
    }
  }
}
