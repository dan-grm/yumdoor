import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/data/cache/cache_database.dart';
import 'package:yumdoor/data/cache/caching_cook_log_repository.dart';
import 'package:yumdoor/data/cache/cook_log_cache.dart';
import 'package:yumdoor/data/cache/recipe_cache.dart';
import 'package:yumdoor/domain/models/cook_log.dart';
import 'package:yumdoor/domain/models/recipe_summary.dart';
import 'package:yumdoor/domain/models/user_ref.dart';

import '../../../fakes/fake_book_user_repositories.dart';
import '../../../fakes/fake_cook_log_repository.dart';
import '../../../fixtures/recipes.dart';

const _anna = UserRef(id: 2, name: 'Anna', username: 'anna');

final _soup = RecipeSummary(
  id: 7,
  name: 'Ofenkarotten mit Feta',
  image: Uri.parse('https://tandoor.example.com/media/7.jpg'),
  servings: 2,
  updatedAt: DateTime.utc(2026, 11, 2, 8, 15),
);

final _rated = CookLog(
  id: 3,
  recipeId: 7,
  servings: 2,
  rating: 4,
  comment: 'Mit Thymian',
  createdBy: _anna,
  createdAt: DateTime.utc(2026, 11, 17, 18, 30),
);

final _plain = CookLog(
  id: 2,
  recipeId: 7,
  createdAt: DateTime.utc(2026, 11, 10, 12),
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late CacheDatabase db;
  late CookLogCache cache;
  late RecipeCache recipes;
  late DateTime now;

  setUp(() {
    db = CacheDatabase(NativeDatabase.memory());
    now = DateTime(2026, 11, 18, 12);
    cache = CookLogCache(db, clock: () => now);
    recipes = RecipeCache(db);
  });

  tearDown(() => db.close());

  group('CookLogCache', () {
    test('stores the feed with all fields and reads it back', () async {
      final items = [
        RecentCookLog(entry: _rated, recipe: _soup),
        RecentCookLog(entry: _plain, recipe: _soup),
      ];
      await cache.putFeed(items, epoch: cache.epoch);

      final stored = await cache.feed();
      expect(stored?.items, items);
      expect(stored?.cachedAt, now);
      expect(stored?.next, isNull);
    });

    test('has no feed before one was read', () async {
      expect(await cache.feed(), isNull);
    });

    test('reads a history back only while its recipe is stored', () async {
      await cache.putHistory(7, [_rated, _plain], epoch: cache.epoch);
      expect(await cache.history(7), isNull);

      await recipes.put(ofenkarotten);
      final stored = await cache.history(7);
      expect(stored?.entries, [_rated, _plain]);
      expect(stored?.cachedAt, now);
    });

    test('drops the histories of recipes no longer stored', () async {
      await recipes.put(ofenkarotten);
      await cache.putHistory(7, [_rated], epoch: cache.epoch);
      // Recipe 8 isn't stored (yet): kept for a minute, as it may be soon.
      await cache.putHistory(8, const [], epoch: cache.epoch);
      await recipes.remove(7);
      now = now.add(const Duration(seconds: 59));
      await cache.putHistory(9, const [], epoch: cache.epoch);
      expect(await db.select(db.cachedCookHistories).get(), hasLength(3));

      now = now.add(const Duration(seconds: 2));
      await cache.putHistory(9, const [], epoch: cache.epoch);
      expect(
        [
          for (final row in await db.select(db.cachedCookHistories).get())
            row.recipeId,
        ],
        [9],
      );
    });

    test('applies edited and deleted entries to feed and history', () async {
      await recipes.put(ofenkarotten);
      await cache.putFeed([
        RecentCookLog(entry: _rated, recipe: _soup),
        RecentCookLog(entry: _plain, recipe: _soup),
      ], epoch: cache.epoch);
      await cache.putHistory(7, [_rated, _plain], epoch: cache.epoch);

      // Moved back in time behind the other entry.
      final edited = _rated.copyWith(
        rating: 5,
        createdAt: DateTime.utc(2026, 11, 1),
      );
      now = DateTime(2026, 11, 19);
      await cache.putEntry(edited, epoch: cache.epoch);

      expect((await cache.feed())?.items.map((i) => i.entry), [_plain, edited]);
      expect((await cache.feed())?.cachedAt, DateTime(2026, 11, 18, 12));
      expect((await cache.history(7))?.entries, [_plain, edited]);

      await cache.removeEntry(_plain.id, epoch: cache.epoch);
      expect((await cache.feed())?.items.map((i) => i.entry), [edited]);
      expect((await cache.history(7))?.entries, [edited]);
    });

    test('adds a new entry to its recipe\'s history', () async {
      await recipes.put(ofenkarotten);
      await cache.putHistory(7, [_plain], epoch: cache.epoch);

      await cache.putEntry(_rated, epoch: cache.epoch);

      expect((await cache.history(7))?.entries, [_rated, _plain]);
    });

    test('stores the current user', () async {
      expect(await cache.userId(), isNull);
      await cache.putUserId(4, epoch: cache.epoch);
      expect(await cache.userId(), 4);
    });

    test('stores nothing read before the cache was cleared', () async {
      await recipes.put(ofenkarotten);
      final epoch = cache.epoch;
      await recipes.clear();

      await cache.putFeed([
        RecentCookLog(entry: _rated, recipe: _soup),
      ], epoch: epoch);
      await recipes.put(ofenkarotten);
      await cache.putHistory(7, [_rated], epoch: epoch);
      await cache.putUserId(4, epoch: epoch);

      expect(await cache.feed(), isNull);
      expect(await cache.history(7), isNull);
      expect(await cache.userId(), isNull);
    });

    test('logout clears what was stored', () async {
      await recipes.put(ofenkarotten);
      await cache.putFeed([
        RecentCookLog(entry: _rated, recipe: _soup),
      ], epoch: cache.epoch);
      await cache.putHistory(7, [_rated], epoch: cache.epoch);
      await cache.putUserId(4, epoch: cache.epoch);

      await recipes.clear();

      expect(await cache.feed(), isNull);
      expect(await db.select(db.cachedCookHistories).get(), isEmpty);
      expect(await cache.userId(), isNull);
    });
  });

  group('CachingCookLogRepository', () {
    late FakeCookLogRepository remote;
    late CachingCookLogRepository repository;

    setUp(() async {
      remote = FakeCookLogRepository()
        ..recipes[7] = _soup
        ..entries.addAll([_plain, _rated])
        ..feedPageSize = 1;
      repository = CachingCookLogRepository(remote, cache);
      await recipes.put(ofenkarotten);
    });

    test(
      'stores the first page of the feed, offline answers with it',
      () async {
        final page = await repository.feed();
        expect(page.cachedAt, isNull);
        await pumpEventQueue();

        remote.failure = const OfflineFailure();
        final offline = await repository.feed();
        expect(offline.items, [RecentCookLog(entry: _rated, recipe: _soup)]);
        expect(offline.cachedAt, now);
        expect(offline.next, isNull);
      },
    );

    test('doesn\'t store later pages of the feed', () async {
      final first = await repository.feed();
      await pumpEventQueue();
      await repository.feed(cursor: first.next);
      await pumpEventQueue();

      expect((await cache.feed())?.items.single.entry, _rated);

      remote.failure = const OfflineFailure();
      await expectLater(
        repository.feed(cursor: first.next),
        throwsA(isA<OfflineFailure>()),
      );
    });

    test('an empty first page with more after it isn\'t stored', () async {
      await repository.feed();
      await pumpEventQueue();
      final repository2 = CachingCookLogRepository(_EmptyFirstPage(), cache);

      final empty = await repository2.feed();
      expect(empty.items, isEmpty);
      expect(empty.next, isNotNull);
      await pumpEventQueue();

      expect((await cache.feed())?.items.single.entry, _rated);
    });

    test('a read that started before a change isn\'t stored', () async {
      await repository.history(7);
      await pumpEventQueue();
      final gate = Completer<void>();
      final slow = _SlowHistory(remote, gate.future);
      final repository2 = CachingCookLogRepository(slow, cache);

      final read = repository2.history(7);
      await repository2.delete(_plain.id);
      gate.complete();
      // Still with the deleted entry, as the server read it before.
      expect((await read).entries, hasLength(2));
      await pumpEventQueue();

      expect((await cache.history(7))?.entries, [_rated]);
    });

    test('stores the newest entries read without a date', () async {
      // Before anything else is stored, the feed's first page answers.
      expect(await repository.storedRecent(), isNull);
      await repository.feed();
      await pumpEventQueue();
      expect((await repository.storedRecent())?.items, hasLength(1));

      await repository.recent(limit: 30, since: DateTime.utc(2026, 11, 1));
      await pumpEventQueue();
      expect((await repository.storedRecent())?.items, hasLength(1));

      now = DateTime(2026, 11, 18, 13);
      final logs = await repository.recent(limit: 30);
      await pumpEventQueue();
      final stored = await repository.storedRecent();
      expect(stored?.items, logs);
      expect(stored?.items, hasLength(2));
      expect(stored?.cachedAt, now);
      // The feed's page is a list of its own; the newer one answers.
      expect((await cache.feed())?.items, hasLength(1));

      now = DateTime(2026, 11, 19);
      await repository.feed();
      await pumpEventQueue();
      expect((await repository.storedRecent())?.cachedAt, now);
      remote.failure = const OfflineFailure();
      // `recent` itself is online only.
      await expectLater(repository.recent(), throwsA(isA<OfflineFailure>()));
    });

    test('an empty list of the newest entries isn\'t stored', () async {
      await repository.recent(limit: 30);
      await pumpEventQueue();
      remote.recipes.clear();

      expect(await repository.recent(limit: 30), isEmpty);
      await pumpEventQueue();

      expect((await repository.storedRecent())?.items, hasLength(2));
    });

    test('an entry already deleted elsewhere goes from the cache', () async {
      await repository.history(7);
      await pumpEventQueue();
      remote.entries.removeWhere((e) => e.id == _plain.id);

      await expectLater(
        repository.delete(_plain.id),
        throwsA(isA<NotFoundFailure>()),
      );
      await pumpEventQueue();

      expect((await cache.history(7))?.entries, [_rated]);
    });

    test('offline without a stored feed, the failure stands', () async {
      remote.failure = const OfflineFailure();
      await expectLater(repository.feed(), throwsA(isA<OfflineFailure>()));
    });

    test('stores histories, offline answers with them', () async {
      final history = await repository.history(7);
      expect(history.cachedAt, isNull);
      await pumpEventQueue();

      remote.failure = const OfflineFailure();
      final offline = await repository.history(7);
      expect(offline.entries, [_rated, _plain]);
      expect(offline.cachedAt, now);
      // Never read.
      await expectLater(repository.history(8), throwsA(isA<OfflineFailure>()));
    });

    test(
      'a failure other than offline isn\'t answered from the cache',
      () async {
        await repository.history(7);
        await pumpEventQueue();

        remote.failure = const ServerFailure();
        await expectLater(repository.history(7), throwsA(isA<ServerFailure>()));
      },
    );

    test('applies edits and deletions the server accepted', () async {
      await repository.history(7);
      await repository.feed();
      await pumpEventQueue();

      await repository.update(
        _rated.id,
        CookLogEdit(
          servings: 2,
          rating: 1,
          comment: null,
          cookedAt: _rated.createdAt,
        ),
      );
      await repository.delete(_plain.id);
      await pumpEventQueue();

      final edited = _rated.copyWith(rating: 1, comment: null);
      expect((await cache.history(7))?.entries, [edited]);
      expect((await cache.feed())?.items.single.entry, edited);
    });

    test('stores nothing once closed (logout)', () async {
      repository.close();
      await repository.history(7);
      await repository.feed();
      await pumpEventQueue();

      expect(await cache.feed(), isNull);
      expect(await cache.history(7), isNull);
    });

    test('stores nothing read before logout cleared the cache', () async {
      final read = repository.history(7);
      await recipes.clear();
      await recipes.put(ofenkarotten);
      await read;
      await pumpEventQueue();

      expect(await cache.history(7), isNull);
    });
  });

  group('CachingUserRepository', () {
    test('stores the current user, offline answers with it', () async {
      final remote = FakeUserRepository(const [], 4);
      final users = CachingUserRepository(remote, cache);

      expect(await users.currentUserId(), 4);
      await pumpEventQueue();

      remote.failure = const OfflineFailure();
      expect(await users.currentUserId(), 4);
    });

    test('online, the server answers, not a stored user', () async {
      // E.g. a cache restored from a backup, without a logout.
      await cache.putUserId(4, epoch: cache.epoch);
      final users = CachingUserRepository(
        FakeUserRepository(const [], 5),
        cache,
      );

      expect(await users.currentUserId(), 5);
      await pumpEventQueue();
      expect(await cache.userId(), 5);
    });

    test('offline without a stored user, the failure stands', () async {
      final remote = FakeUserRepository()..failure = const OfflineFailure();
      final users = CachingUserRepository(remote, cache);

      await expectLater(users.currentUserId(), throwsA(isA<OfflineFailure>()));
    });
  });
}

/// [remote], with a history read that answers once [answerAfter] completes, as it
/// was when the read started.
class _SlowHistory extends FakeCookLogRepository {
  _SlowHistory(this.remote, this.answerAfter);

  final FakeCookLogRepository remote;
  final Future<void> answerAfter;

  @override
  Future<CookLogHistory> history(int recipeId) async {
    final history = await remote.history(recipeId);
    await answerAfter;
    return history;
  }

  @override
  Future<void> delete(int id) => remote.delete(id);
}

/// A feed whose first page is empty, with more after it.
class _EmptyFirstPage extends FakeCookLogRepository {
  @override
  Future<CookLogFeedPage> feed({CookLogFeedCursor? cursor}) async =>
      const CookLogFeedPage(
        items: [],
        next: CookLogFeedCursor(page: 3, beforeId: 40),
      );
}
