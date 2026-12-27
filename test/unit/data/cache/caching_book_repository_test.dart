import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/data/cache/book_cache.dart';
import 'package:yumdoor/data/cache/cache_database.dart';
import 'package:yumdoor/data/cache/caching_book_repository.dart';
import 'package:yumdoor/data/cache/recipe_cache.dart';
import 'package:yumdoor/domain/models/recipe_book.dart';
import 'package:yumdoor/domain/models/recipe_query.dart';
import 'package:yumdoor/domain/models/recipe_summary.dart';
import 'package:yumdoor/domain/models/result_page.dart';
import 'package:yumdoor/domain/models/saved_filter.dart';
import 'package:yumdoor/domain/models/user_ref.dart';

import '../../../fakes/fake_book_user_repositories.dart';

const _anna = UserRef(id: 1, name: 'Anna', username: 'anna');
const _lena = UserRef(id: 2, name: 'Lena');

const _plain = RecipeBook(
  id: 1,
  name: 'Schnell unter der Woche',
  description: 'Alles in **30 Minuten**.',
  owner: _anna,
  own: true,
  sharedWith: [_lena],
  order: 2,
);
const _dynamic = RecipeBook(
  id: 4,
  name: 'Neu und ungekocht',
  owner: _lena,
  own: false,
  savedSearch: SavedFilter(
    id: 9,
    name: 'Neue Rezepte',
    query: RecipeQuery(text: 'Suppe', neverCooked: true),
    own: false,
  ),
);
const _madeInTandoor = RecipeBook(
  id: 5,
  name: 'Aus Tandoor',
  owner: _anna,
  own: true,
  // A saved search the filter chips can't show.
  savedSearch: SavedFilter(id: 10, name: 'Komplex'),
);

final _soup = RecipeSummary(
  id: 7,
  name: 'Linsensuppe',
  image: Uri.parse('https://tandoor.example.com/media/7.jpg'),
  workingTime: const Duration(minutes: 20),
  rating: 4.5,
  updatedAt: DateTime.utc(2026, 11, 2, 8, 15),
);
const _cake = RecipeSummary(id: 2, name: 'Apfelkuchen');
const _stew = RecipeSummary(id: 3, name: 'Bohneneintopf');

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late CacheDatabase db;
  late BookCache cache;
  late DateTime now;

  setUp(() {
    db = CacheDatabase(NativeDatabase.memory());
    now = DateTime(2026, 11, 18, 12);
    cache = BookCache(db, clock: () => now);
  });

  tearDown(() => db.close());

  ResultPage<RecipeSummary> page(
    List<RecipeSummary> items, {
    bool hasMore = false,
  }) => ResultPage(items: items, totalCount: 9, hasMore: hasMore);

  group('BookCache', () {
    test('stores books with all their fields and reads them back', () async {
      await cache.putBooks([
        _plain,
        _dynamic,
        _madeInTandoor,
      ], epoch: cache.epoch);

      final stored = await cache.books();
      expect(stored?.books, [_plain, _dynamic, _madeInTandoor]);
      expect(stored?.cachedAt, now);
    });

    test('stores a book listed twice once', () async {
      await cache.putBooks([_plain, _dynamic, _plain], epoch: cache.epoch);

      expect((await cache.books())?.books, [_plain, _dynamic]);
    });

    test('has no books before they were listed', () async {
      expect(await cache.books(), isNull);
    });

    test('stores an empty list of books', () async {
      await cache.putBooks([], epoch: cache.epoch);

      expect((await cache.books())?.books, isEmpty);
    });

    test('keeps the counts of the books still listed', () async {
      await cache.putBooks([_plain, _dynamic], epoch: cache.epoch);
      await cache.putCount(_plain.id, 3, epoch: cache.epoch);
      await cache.putCount(_dynamic.id, 5, epoch: cache.epoch);

      await cache.putBooks([_plain], epoch: cache.epoch);

      expect(await cache.count(_plain.id), (count: 3, cachedAt: now));
      expect(await cache.count(_dynamic.id), isNull);
    });

    test('drops the pages of books no longer listed', () async {
      await cache.putBooks([_plain, _dynamic], epoch: cache.epoch);
      for (final book in [_plain, _dynamic]) {
        await cache.putPage(
          book.id,
          BookPageKind.added,
          page([_soup]),
          page: 1,
          pageSize: 25,
          epoch: cache.epoch,
        );
      }

      await cache.putBooks([_dynamic], epoch: cache.epoch);

      expect(
        await cache.page(_plain.id, BookPageKind.added, page: 1, pageSize: 25),
        isNull,
      );
      expect(
        await cache.page(
          _dynamic.id,
          BookPageKind.added,
          page: 1,
          pageSize: 25,
        ),
        isNotNull,
      );
    });

    test('stores pages by book, kind, page and size', () async {
      await cache.putPage(
        1,
        BookPageKind.added,
        page([_soup, _cake], hasMore: true),
        page: 1,
        pageSize: 2,
        epoch: cache.epoch,
      );

      final stored = await cache.page(
        1,
        BookPageKind.added,
        page: 1,
        pageSize: 2,
      );
      expect(stored?.items, [_soup, _cake]);
      expect(stored?.totalCount, 9);
      expect(stored?.hasMore, isTrue);
      expect(stored?.cachedAt, now);
      expect(stored?.fromCache, isFalse);
      expect(
        await cache.page(1, BookPageKind.found, page: 1, pageSize: 2),
        isNull,
      );
      expect(
        await cache.page(1, BookPageKind.added, page: 2, pageSize: 2),
        isNull,
      );
      expect(
        await cache.page(1, BookPageKind.added, page: 1, pageSize: 25),
        isNull,
      );
    });

    test('stores only the first pages', () async {
      cache = BookCache(db, maxPages: 2, clock: () => now);
      for (var number = 1; number <= 3; number++) {
        await cache.putPage(
          1,
          BookPageKind.added,
          page([_soup], hasMore: true),
          page: number,
          pageSize: 1,
          epoch: cache.epoch,
        );
      }

      expect(
        await cache.page(1, BookPageKind.added, page: 2, pageSize: 1),
        isNotNull,
      );
      expect(
        await cache.page(1, BookPageKind.added, page: 3, pageSize: 1),
        isNull,
      );
    });

    test('a changed first page drops the later ones of its kind', () async {
      Future<void> put(
        BookPageKind kind,
        int number, [
        RecipeSummary? recipe,
      ]) => cache.putPage(
        1,
        kind,
        page([recipe ?? _soup], hasMore: true),
        page: number,
        pageSize: 1,
        epoch: cache.epoch,
      );
      await put(BookPageKind.added, 1);
      await put(BookPageKind.added, 2);
      await put(BookPageKind.found, 2);

      // The start screen reads the first page often.
      await put(BookPageKind.added, 1);
      expect(
        await cache.page(1, BookPageKind.added, page: 2, pageSize: 1),
        isNotNull,
      );

      await put(BookPageKind.added, 1, _cake);

      expect(
        await cache.page(1, BookPageKind.added, page: 2, pageSize: 1),
        isNull,
      );
      expect(
        await cache.page(1, BookPageKind.found, page: 2, pageSize: 1),
        isNotNull,
      );
    });

    test('drops pages it cannot read instead of failing', () async {
      await db
          .into(db.cachedBookPages)
          .insert(
            CachedBookPagesCompanion.insert(
              bookId: 1,
              kind: BookPageKind.added.name,
              page: 1,
              pageSize: 25,
              json: '[{"id": "not a number"}]',
              totalCount: 1,
              hasMore: false,
              storedAt: 0,
            ),
          );

      expect(
        await cache.page(1, BookPageKind.added, page: 1, pageSize: 25),
        isNull,
      );
      expect(await db.select(db.cachedBookPages).get(), isEmpty);
    });

    test('stores nothing read before the cache was cleared', () async {
      final epoch = cache.epoch;
      await RecipeCache(db).clear();

      await cache.putBooks([_plain], epoch: epoch);
      await cache.putPage(
        1,
        BookPageKind.added,
        page([_soup]),
        page: 1,
        pageSize: 25,
        epoch: epoch,
      );

      expect(await cache.books(), isNull);
      expect(
        await cache.page(1, BookPageKind.added, page: 1, pageSize: 25),
        isNull,
      );
    });

    test('logout clears the books, counts and pages', () async {
      await cache.putBooks([_plain], epoch: cache.epoch);
      await cache.putCount(_plain.id, 3, epoch: cache.epoch);
      await cache.putPage(
        1,
        BookPageKind.found,
        page([_soup]),
        page: 1,
        pageSize: 25,
        epoch: cache.epoch,
      );

      await RecipeCache(db).clear();

      expect(await cache.books(), isNull);
      expect(await cache.count(_plain.id), isNull);
      expect(await db.select(db.cachedBooks).get(), isEmpty);
      expect(await db.select(db.cachedBookPages).get(), isEmpty);
    });
  });

  group('CachingBookRepository', () {
    late FakeBookRepository remote;
    late CachingBookRepository repository;

    setUp(() {
      remote = FakeBookRepository([_plain, _dynamic]);
      remote.summaries[_soup.id] = _soup;
      remote.summaries[_cake.id] = _cake;
      remote.entries[_plain.id] = {_soup.id, _cake.id};
      remote.found[_dynamic.id] = [_cake, _stew];
      repository = CachingBookRepository(remote, cache);
    });

    test('stores what the server lists', () async {
      final books = await repository.books();
      await repository.recipeCount(_plain);
      await repository.addedRecipes(_plain.id, pageSize: 1);
      await repository.foundRecipes(_dynamic.id);
      await pumpEventQueue();

      expect(books.cachedAt, isNull);
      expect((await cache.books())?.books, [_plain, _dynamic]);
      expect((await cache.count(_plain.id))?.count, 2);
      expect(
        (await cache.page(
          _plain.id,
          BookPageKind.added,
          page: 1,
          pageSize: 1,
        ))?.items,
        [_soup],
      );
      expect(
        (await cache.page(
          _dynamic.id,
          BookPageKind.found,
          page: 1,
          pageSize: 25,
        ))?.items,
        [_cake, _stew],
      );
    });

    test('stores the books a recipe is in', () async {
      final online = await repository.booksContaining(_soup.id);
      await repository.booksContaining(_stew.id);
      await pumpEventQueue();
      remote.failure = const OfflineFailure();

      expect(online.cachedAt, isNull);
      final offline = await repository.booksContaining(_soup.id);
      expect(offline.books, [_plain]);
      expect(offline.cachedAt, now);
      expect((await repository.booksContaining(_stew.id)).books, isEmpty);
      await expectLater(
        repository.booksContaining(_cake.id),
        throwsA(isA<OfflineFailure>()),
      );
    });

    test('falls back to what it stored offline', () async {
      await repository.books();
      await repository.recipeCount(_plain);
      await repository.addedRecipes(_plain.id, pageSize: 1);
      await repository.addedRecipes(_plain.id, page: 2, pageSize: 1);
      await repository.foundRecipes(_dynamic.id);
      await pumpEventQueue();
      final readAt = now;
      now = now.add(const Duration(hours: 2));

      remote.failure = const OfflineFailure();

      final books = await repository.books();
      expect(books.books, [_plain, _dynamic]);
      expect(books.cachedAt, readAt);
      expect(await repository.recipeCount(_plain), (
        count: 2,
        cachedAt: readAt,
      ));
      final second = await repository.addedRecipes(
        _plain.id,
        page: 2,
        pageSize: 1,
      );
      expect(second.items, [_cake]);
      expect(second.hasMore, isFalse);
      expect(second.cachedAt, readAt);
      expect((await repository.foundRecipes(_dynamic.id)).items, [
        _cake,
        _stew,
      ]);
    });

    test('offline without anything stored fails as before', () async {
      remote.failure = const OfflineFailure();

      await expectLater(repository.books(), throwsA(isA<OfflineFailure>()));
      await expectLater(
        repository.recipeCount(_plain),
        throwsA(isA<OfflineFailure>()),
      );
      await expectLater(
        repository.addedRecipes(_plain.id),
        throwsA(isA<OfflineFailure>()),
      );
    });

    test('a page never read fails offline', () async {
      await repository.addedRecipes(_plain.id, pageSize: 1);
      await pumpEventQueue();
      remote.failure = const OfflineFailure();

      await expectLater(
        repository.addedRecipes(_plain.id, page: 2, pageSize: 1),
        throwsA(isA<OfflineFailure>()),
      );
    });

    test(
      'stores a later page only after a first page read before it',
      () async {
        // Page 1 came from an earlier session's cache, page 2 from the server.
        await repository.addedRecipes(_plain.id, page: 2, pageSize: 1);
        await pumpEventQueue();
        expect(await db.select(db.cachedBookPages).get(), isEmpty);

        await repository.addedRecipes(_plain.id, pageSize: 1);
        await repository.addedRecipes(_plain.id, page: 2, pageSize: 1);
        await pumpEventQueue();
        expect(await db.select(db.cachedBookPages).get(), hasLength(2));
      },
    );

    test('other failures are not covered up', () async {
      await repository.books();
      await pumpEventQueue();
      remote.failure = const ServerFailure();

      await expectLater(repository.books(), throwsA(isA<ServerFailure>()));
    });

    test('writes go to the server only', () async {
      remote.failure = const OfflineFailure();

      await expectLater(
        repository.add(_plain.id, _stew.id),
        throwsA(isA<OfflineFailure>()),
      );
      await expectLater(
        repository.create(name: 'Neu'),
        throwsA(isA<OfflineFailure>()),
      );
    });

    test('stores nothing once closed', () async {
      repository.close();

      await repository.books();
      await pumpEventQueue();

      expect(await cache.books(), isNull);
    });

    test('stores nothing once logout cleared the cache', () async {
      await RecipeCache(db).clear();

      await repository.books();
      await repository.addedRecipes(_plain.id);
      await pumpEventQueue();

      expect(await cache.books(), isNull);
      expect(await db.select(db.cachedBookPages).get(), isEmpty);
    });

    test('an older list that answers last is not stored', () async {
      final slow = _SlowBooks(remote);
      repository = CachingBookRepository(slow, cache);
      final gate = Completer<void>();
      slow.gate = gate.future;
      final older = repository.books();
      slow.gate = null;
      remote.list.removeAt(1);
      await repository.books();
      await pumpEventQueue();
      gate.complete();
      await older;
      await pumpEventQueue();

      expect((await cache.books())?.books, [_plain]);
    });
  });
}

/// Holds [books] back until [gate] completes, if set when it is called.
class _SlowBooks extends FakeBookRepository {
  _SlowBooks(this._inner);

  final FakeBookRepository _inner;
  Future<void>? gate;

  @override
  Future<RecipeBookList> books() async {
    final list = RecipeBookList(books: [..._inner.list]);
    final wait = gate;
    if (wait != null) await wait;
    return list;
  }
}
