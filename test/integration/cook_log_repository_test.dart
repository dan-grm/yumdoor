@Tags(['integration'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:tandoor_api/tandoor_api.dart' as api;
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/data/api/tandoor_dio.dart';
import 'package:yumdoor/data/repositories/tandoor_cook_log_repository.dart';
import 'package:yumdoor/data/repositories/tandoor_repositories.dart';
import 'package:yumdoor/domain/models/cook_log.dart';
import 'package:yumdoor/domain/models/recipe_query.dart';

import 'seeded_tandoor.dart';

void main() {
  final tandoor = SeededTandoor.load();
  late TandoorRepositories anna;
  late TandoorRepositories ben;

  /// Entries the test created, deleted again afterwards.
  final created = <int>[];

  setUp(() {
    anna = TandoorRepositories(
      TandoorConnection(tandoor.baseUrl, tandoor.token('anna')),
    );
    ben = TandoorRepositories(
      TandoorConnection(tandoor.baseUrl, tandoor.token('ben')),
    );
  });
  tearDown(() async {
    for (final id in created) {
      try {
        await anna.cookLogs.delete(id);
      } on NotFoundFailure {
        // The test deleted it itself.
      }
    }
    created.clear();
    anna.close();
    ben.close();
  });

  Future<int> recipeId(String name) async {
    final page = await anna.recipes.search(RecipeQuery(text: name));
    return page.items.firstWhere((r) => r.name == name).id;
  }

  test('creates an entry with rating and comment, and deletes it', () async {
    final id = await recipeId('Karottensuppe mit Ingwer');
    final before = DateTime.now().subtract(const Duration(minutes: 1));

    final entry = await anna.cookLogs.create(
      NewCookLog(recipeId: id, servings: 3, rating: 5, comment: ' Lecker! '),
    );
    created.add(entry.id);

    expect(entry.recipeId, id);
    expect(entry.servings, 3);
    expect(entry.rating, 5);
    expect(entry.comment, 'Lecker!');
    expect(entry.createdBy?.name, 'Anna');
    expect(entry.createdAt.isAfter(before), isTrue);

    // The recipe now shows it as Anna's last cooking.
    final recipe = await anna.recipes.fetchRecipe(id);
    expect(recipe.lastCooked, entry.createdAt);
    expect(await anna.cookLogs.lastCooked(id), entry.createdAt);
    // Ben's last cooking is his own.
    expect(await ben.cookLogs.lastCooked(id), isNot(entry.createdAt));

    await anna.cookLogs.delete(entry.id);
    expect(anna.cookLogs.delete(entry.id), throwsA(isA<NotFoundFailure>()));
  });

  test('creates an entry without rating or comment', () async {
    final id = await recipeId('Apfelkuchen vom Blech');

    final entry = await anna.cookLogs.create(
      NewCookLog(recipeId: id, servings: 1, comment: '   '),
    );
    created.add(entry.id);

    expect(entry.rating, isNull);
    expect(entry.comment, isNull);
    expect(entry.servings, 1);
  });

  test('the rating counts towards the recipe\'s rating', () async {
    final id = await recipeId('Apfelkuchen vom Blech');
    final before = (await anna.recipes.fetchRecipe(id)).rating;

    final entry = await anna.cookLogs.create(
      NewCookLog(recipeId: id, servings: 1, rating: 1),
    );
    created.add(entry.id);

    // Anna's own average, now with a 1 in it.
    final after = (await anna.recipes.fetchRecipe(id)).rating;
    expect(after, before == null || before == 1 ? 1 : lessThan(before));
  });

  test('recent lists everyone\'s entries, newest first', () async {
    final recent = await anna.cookLogs.recent(limit: 100);

    // The seed's 32 entries by Anna and Ben, over the last eight weeks.
    expect(recent.length, greaterThanOrEqualTo(32));
    for (var i = 1; i < recent.length; i++) {
      final (newer, older) = (recent[i - 1].entry, recent[i].entry);
      expect(newer.createdAt.isBefore(older.createdAt), isFalse);
    }
    final bens = recent.where((r) => r.entry.createdBy?.name == 'Ben');
    expect(bens, isNotEmpty);
    for (final cooked in recent) {
      expect(cooked.recipe.id, cooked.entry.recipeId);
      expect(cooked.recipe.name, isNotEmpty);
      expect(cooked.entry.createdBy?.name, isIn(['Anna', 'Ben']));
    }

    // limit and since.
    final few = await anna.cookLogs.recent(limit: 3);
    expect(
      [for (final r in few) r.entry.id],
      [for (final r in recent.take(3)) r.entry.id],
    );
    final since = recent[9].entry.createdAt;
    final newest = await anna.cookLogs.recent(since: since);
    expect(newest.every((r) => !r.entry.createdAt.isBefore(since)), isTrue);
    expect(newest.length, greaterThanOrEqualTo(10));
  });

  test('recent shows someone else\'s new entry first', () async {
    final id = await recipeId('Apfelkuchen vom Blech');
    final entry = await ben.cookLogs.create(
      NewCookLog(recipeId: id, servings: 2, rating: 4, comment: 'Gut'),
    );
    try {
      final newest = (await anna.cookLogs.recent(limit: 1)).single;
      expect(newest.entry.id, entry.id);
      expect(newest.entry.createdBy?.name, 'Ben');
      expect(newest.entry.rating, 4);
      expect(newest.entry.comment, 'Gut');
      expect(newest.recipe.name, 'Apfelkuchen vom Blech');
    } finally {
      await ben.cookLogs.delete(entry.id);
    }
  });

  test('the feed pages through everyone\'s entries', () async {
    // Small pages, so the seed's entries take several.
    final dio = createTandoorDio(tandoor.baseUrl, token: tandoor.token('anna'));
    addTearDown(dio.close);
    final repository = TandoorCookLogRepository(
      api.TandoorApi(dio: dio, interceptors: const []).getApiApi(),
      dio,
      feedPageSize: 5,
    );
    final items = <RecentCookLog>[];
    CookLogFeedCursor? cursor;
    var pages = 0;
    do {
      final page = await repository.feed(cursor: cursor);
      // Each page is newest first.
      for (var i = 1; i < page.items.length; i++) {
        final (newer, older) = (page.items[i - 1].entry, page.items[i].entry);
        expect(newer.createdAt.isBefore(older.createdAt), isFalse);
      }
      items.addAll(page.items);
      cursor = page.next;
      pages++;
    } while (cursor != null && pages < 100);
    expect(cursor, isNull);
    expect(pages, greaterThan(1));

    // The seed's 32 entries by Anna and Ben (hers included), each once.
    expect(items.length, greaterThanOrEqualTo(32));
    expect({for (final i in items) i.entry.id}, hasLength(items.length));
    final authors = {for (final i in items) i.entry.createdBy?.name};
    expect(authors, containsAll(['Anna', 'Ben']));
    for (final item in items) {
      expect(item.recipe.id, item.entry.recipeId);
      expect(item.recipe.name, isNotEmpty);
    }
    // Everything recent shows is in the feed.
    final recent = await anna.cookLogs.recent(limit: 100);
    expect({
      for (final i in items) i.entry.id,
    }, containsAll([for (final r in recent) r.entry.id]));
    // With the default page size, the first page has at least 20.
    expect((await anna.cookLogs.feed()).items.length, greaterThanOrEqualTo(20));
  });

  test('history has everyone\'s entries of a recipe, newest first', () async {
    // The seed logs several cookings of each recipe; find one both cooked.
    final recent = await anna.cookLogs.recent(limit: 100);
    final byRecipe = <int, Set<String?>>{};
    for (final r in recent) {
      (byRecipe[r.recipe.id] ??= {}).add(r.entry.createdBy?.name);
    }
    final recipe = byRecipe.entries
        .firstWhere((e) => e.value.containsAll(['Anna', 'Ben']))
        .key;

    final history = (await anna.cookLogs.history(recipe)).entries;

    expect(history.every((e) => e.recipeId == recipe), isTrue);
    expect({
      for (final e in history) e.createdBy?.name,
    }, containsAll(['Anna', 'Ben']));
    for (var i = 1; i < history.length; i++) {
      expect(history[i - 1].createdAt.isBefore(history[i].createdAt), isFalse);
    }
  });

  test('Anna edits and backdates her own entry', () async {
    final id = await recipeId('Apfelkuchen vom Blech');
    final cookedAt = DateTime.utc(2025, 3, 14, 18, 30);
    final entry = await anna.cookLogs.create(
      NewCookLog(recipeId: id, servings: 2, cookedAt: cookedAt),
    );
    created.add(entry.id);
    expect(entry.createdAt, cookedAt);

    final rated = await anna.cookLogs.update(
      entry.id,
      CookLogEdit(
        servings: 4,
        rating: 2,
        comment: 'Zu süß',
        cookedAt: cookedAt,
      ),
    );
    expect(rated.servings, 4);
    expect(rated.rating, 2);
    expect(rated.comment, 'Zu süß');

    final earlier = DateTime.utc(2024, 12, 24, 17);
    final cleared = await anna.cookLogs.update(
      entry.id,
      CookLogEdit(servings: 4, rating: null, comment: null, cookedAt: earlier),
    );
    expect(cleared.rating, isNull);
    expect(cleared.comment, isNull);
    expect(cleared.createdAt, earlier);

    final history = (await ben.cookLogs.history(id)).entries;
    final saved = history.firstWhere((e) => e.id == entry.id);
    expect(saved.createdAt, earlier);
    expect(saved.rating, isNull);
    // Backdated, so behind newer entries although its id is the highest.
    expect(history.last.createdAt.isAfter(earlier), isFalse);
  });

  test('editing someone else\'s entry fails', () async {
    final id = await recipeId('Apfelkuchen vom Blech');
    final entry = await ben.cookLogs.create(
      NewCookLog(recipeId: id, servings: 1, rating: 3),
    );
    try {
      await expectLater(
        anna.cookLogs.update(
          entry.id,
          CookLogEdit(
            servings: 1,
            comment: null,
            rating: 1,
            cookedAt: entry.createdAt,
          ),
        ),
        throwsA(isA<UnauthorizedFailure>()),
      );
      // The server lets an admin; Yumdoor doesn't.
      final admin = TandoorRepositories(
        TandoorConnection(tandoor.baseUrl, tandoor.token('admin')),
      );
      try {
        await expectLater(
          admin.cookLogs.update(
            entry.id,
            CookLogEdit(
              servings: 1,
              comment: null,
              rating: 1,
              cookedAt: entry.createdAt,
            ),
          ),
          throwsA(isA<UnauthorizedFailure>()),
        );
      } finally {
        admin.close();
      }
      final history = (await ben.cookLogs.history(id)).entries;
      expect(history.firstWhere((e) => e.id == entry.id).rating, 3);
    } finally {
      await ben.cookLogs.delete(entry.id);
    }
  });

  test('only the author may delete an entry', () async {
    final id = await recipeId('Apfelkuchen vom Blech');
    final entry = await anna.cookLogs.create(
      NewCookLog(recipeId: id, servings: 1),
    );
    created.add(entry.id);

    expect(ben.cookLogs.delete(entry.id), throwsA(isA<UnauthorizedFailure>()));
  });
}
