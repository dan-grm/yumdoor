import 'dart:async';

import '../../core/failures.dart';
import '../../domain/models/cook_log.dart';
import '../../domain/models/user_ref.dart';
import '../../domain/repositories/cook_log_repository.dart';
import '../../domain/repositories/user_repository.dart';
import 'cook_log_cache.dart';

/// Reads the cook log from the server and keeps the first page of the feed
/// and the history of the recipes in the recipe cache in the
/// [CookLogCache]. When the server can't be reached ([OfflineFailure]), the
/// cache answers for those reads; the rest is online only. Entries are only
/// changed online (offline is read-only); a change the server accepted is
/// applied to what is stored.
class CachingCookLogRepository implements CookLogRepository {
  CachingCookLogRepository(this._remote, this._cache) : _epoch = _cache.epoch;

  final CookLogRepository _remote;
  final CookLogCache _cache;

  /// [CookLogCache.epoch] when this session started: once logout cleared the
  /// cache, nothing more is stored.
  final int _epoch;

  var _closed = false;

  /// Stops storing: the session ended, and logout clears the cache.
  void close() => _closed = true;

  /// Counts the reads started, to order them.
  var _clock = 0;

  /// For each thing stored, when the read stored for it started; an older
  /// read that answers later is not stored over it.
  final _storedRead = <String, int>{};

  /// When the last change was made: a read that started before it may not
  /// have it, and isn't stored over it.
  var _changed = 0;

  Future<void> _writes = Future.value();

  /// Runs [write] after the writes before it, in the background; its
  /// failures are ignored (the cache is a convenience).
  void _write(Future<void> Function() write) {
    if (_closed) return;
    _writes = _writes.then((_) async {
      if (_closed) return;
      try {
        await write();
      } on Object {
        // Ignored, as above.
      }
    });
  }

  /// Reads [remote] and stores what it returns with [store] (which says
  /// whether it stored it) unless a read started later was stored already;
  /// offline, answers from [cached] if it has something.
  Future<T> _read<T>(
    String key,
    Future<T> Function() remote,
    Future<bool> Function(T value) store,
    Future<T?> Function() cached,
  ) async {
    final start = ++_clock;
    final T value;
    try {
      value = await remote();
    } on OfflineFailure {
      T? stored;
      try {
        await _writes;
        stored = await cached();
      } on Object {
        // Without the cache, the failure stands.
      }
      return stored ?? (throw const OfflineFailure());
    }
    _write(() async {
      if ((_storedRead[key] ?? -1) > start || _changed > start) return;
      if (await store(value)) _storedRead[key] = start;
    });
    return value;
  }

  @override
  Future<CookLogFeedPage> feed({CookLogFeedCursor? cursor}) {
    // Later pages aren't stored, and can't be read offline.
    if (cursor != null) return _remote.feed(cursor: cursor);
    return _read('feed', _remote.feed, (page) async {
      // Many entries left out in a row: the feed reads on, and an empty
      // page would show offline as if nothing was cooked.
      if (page.items.isEmpty && page.next != null) return false;
      await _cache.putFeed(page.items, epoch: _epoch);
      return true;
    }, _cache.feed);
  }

  @override
  Future<CookLogHistory> history(int recipeId) => _read(
    'history $recipeId',
    () => _remote.history(recipeId),
    (history) async {
      await _cache.putHistory(recipeId, history.entries, epoch: _epoch);
      return true;
    },
    () => _cache.history(recipeId),
  );

  @override
  Future<CookLog> create(NewCookLog entry) async {
    final saved = await _remote.create(entry);
    _changed = ++_clock;
    _write(() => _cache.putEntry(saved, epoch: _epoch));
    return saved;
  }

  @override
  Future<CookLog> update(int id, CookLogEdit edit) async {
    final saved = await _remote.update(id, edit);
    _changed = ++_clock;
    _write(() => _cache.putEntry(saved, epoch: _epoch));
    return saved;
  }

  /// An entry the server doesn't have (deleted elsewhere) goes from the cache
  /// too.
  @override
  Future<void> delete(int id) async {
    try {
      await _remote.delete(id);
    } on NotFoundFailure {
      _removed(id);
      rethrow;
    }
    _removed(id);
  }

  void _removed(int id) {
    _changed = ++_clock;
    _write(() => _cache.removeEntry(id, epoch: _epoch));
  }

  /// Online only. Without [since] (the start screen's "Was andere kochen"),
  /// what it returns is stored for [storedRecent], unless it is empty: it
  /// leaves out entries whose recipe couldn't be loaded, so empty may not
  /// mean nothing was cooked.
  @override
  Future<List<RecentCookLog>> recent({int limit = 20, DateTime? since}) async {
    if (since != null) return _remote.recent(limit: limit, since: since);
    final start = ++_clock;
    final logs = await _remote.recent(limit: limit);
    _write(() async {
      if (logs.isEmpty) return;
      if ((_storedRead['recent'] ?? -1) > start || _changed > start) return;
      await _cache.putFeed(logs, list: LatestCookLogs.recent, epoch: _epoch);
      _storedRead['recent'] = start;
    });
    return logs;
  }

  /// The newer of the two lists stored.
  @override
  Future<CookLogFeedPage?> storedRecent() async {
    try {
      // After what was read before.
      await _writes;
      final recent = await _cache.feed(list: LatestCookLogs.recent);
      final feed = await _cache.feed();
      if (recent == null || feed == null) return recent ?? feed;
      return feed.cachedAt!.isAfter(recent.cachedAt!) ? feed : recent;
    } on Object {
      // The cache is a convenience.
      return null;
    }
  }

  @override
  Future<DateTime?> lastCooked(int recipeId) => _remote.lastCooked(recipeId);
}

/// Keeps the current user's id in the [CookLogCache], so what is shown
/// offline can still tell the user's own entries ("Du") from others'.
/// The list of users is online only.
class CachingUserRepository implements UserRepository {
  CachingUserRepository(this._remote, this._cache) : _epoch = _cache.epoch;

  final UserRepository _remote;
  final CookLogCache _cache;
  final int _epoch;
  var _closed = false;

  /// The id stored in this session: it is read often, and stored once.
  int? _stored;

  /// Stops storing: the session ended, and logout clears the cache.
  void close() => _closed = true;

  /// Asks the server first (which remembers the id for the session), so a
  /// cache that outlived its session without a logout (e.g. restored from a
  /// backup) can't make another user's id this one's.
  @override
  Future<int> currentUserId() async {
    final int id;
    try {
      id = await _remote.currentUserId();
    } on OfflineFailure {
      int? stored;
      try {
        stored = await _cache.userId();
      } on Object {
        // Without the cache, the failure stands.
      }
      return stored ?? (throw const OfflineFailure());
    }
    if (!_closed && _stored != id) unawaited(_store(id));
    return id;
  }

  Future<void> _store(int id) async {
    try {
      await _cache.putUserId(id, epoch: _epoch);
      if (_cache.epoch == _epoch) _stored = id;
    } on Object {
      // The cache is a convenience.
    }
  }

  @override
  Future<List<UserRef>> users() => _remote.users();
}
