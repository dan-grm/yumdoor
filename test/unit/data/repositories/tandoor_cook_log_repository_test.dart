import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandoor_api/tandoor_api.dart' as api;
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/data/api/tandoor_dio.dart';
import 'package:yumdoor/data/repositories/tandoor_cook_log_repository.dart';
import 'package:yumdoor/data/repositories/tandoor_recipe_repository.dart';
import 'package:yumdoor/domain/models/cook_log.dart';
import 'package:yumdoor/domain/models/recipe_summary.dart';

import '../../../fakes/fake_http_adapter.dart';
import '../../../fixtures/tandoor_fixtures.dart';

// The cook log repository against canned responses. Behavior against a real
// Tandoor is in test/integration/cook_log_repository_test.dart.
void main() {
  final serverUrl = Uri.parse('https://example.com/tandoor');

  Dio dio(FakeHttpAdapter adapter) =>
      createTandoorDio(serverUrl, token: 'tda_test')
        ..httpClientAdapter = adapter;

  api.ApiApi client(FakeHttpAdapter adapter) =>
      api.TandoorApi(dio: dio(adapter), interceptors: const []).getApiApi();

  Map<String, Object?> user(int id, String name) => {
    'id': id,
    'username': name.toLowerCase(),
    'display_name': '$name ',
  };

  Map<String, Object?> entry(int id, int userId, String createdAt) => {
    'id': id,
    'recipe': 7,
    'servings': 2,
    'rating': null,
    'comment': null,
    'created_by': user(userId, 'User $userId'),
    'created_at': createdAt,
  };

  /// The current user is Anna (2). [pages] are the recipe's cook log pages,
  /// oldest first, as the server sends them.
  FakeHttpAdapter cookLogServer(List<List<Map<String, Object?>>> pages) {
    final count = pages.fold(0, (sum, page) => sum + page.length);
    return FakeHttpAdapter((request) {
      final path = request.uri.path;
      if (path.endsWith('/api/user-preference/')) {
        return jsonResponse([
          {'user': user(2, 'Anna')},
        ]);
      }
      if (path.endsWith('/api/cook-log/')) {
        final page = int.parse(request.uri.queryParameters['page'] ?? '1');
        if (page > pages.length && page > 1) {
          return jsonResponse({'detail': 'Invalid page.'}, status: 404);
        }
        return jsonResponse({
          'count': count,
          'next': page < pages.length ? 'next' : null,
          'previous': null,
          'results': pages.isEmpty ? [] : pages[page - 1],
        });
      }
      return jsonResponse({'detail': 'Not found.'}, status: 404);
    });
  }

  group('create', () {
    test('posts the entry and returns the saved one', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(
          (tandoorFixture('cook_log_list.json')! as Map)['results'][2],
          status: 201,
        ),
      );

      final saved =
          await TandoorCookLogRepository(client(adapter), dio(adapter)).create(
            NewCookLog(
              recipeId: 25,
              servings: 2,
              rating: 2,
              comment: ' Lecker ',
            ),
          );

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.uri.path, '/tandoor/api/cook-log/');
      expect(request.data, {
        'recipe': 25,
        'servings': 2,
        'rating': 2,
        'comment': 'Lecker',
      });
      expect(saved.id, 3);
      expect(saved.recipeId, 25);
    });

    test('sends the time of an entry logged later, in UTC', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(
          (tandoorFixture('cook_log_list.json')! as Map)['results'][2],
          status: 201,
        ),
      );

      await TandoorCookLogRepository(client(adapter), dio(adapter)).create(
        NewCookLog(
          recipeId: 25,
          servings: 2,
          cookedAt: DateTime.parse('2026-11-01T19:30:00+01:00'),
        ),
      );

      expect(adapter.requests.single.data, {
        'recipe': 25,
        'servings': 2,
        'created_at': '2026-11-01T18:30:00.000Z',
      });
    });

    test('throws a ServerFailure when the server rejects it', () {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse({
          'recipe': ['Invalid pk'],
        }, status: 400),
      );

      expect(
        TandoorCookLogRepository(
          client(adapter),
          dio(adapter),
        ).create(NewCookLog(recipeId: 99, servings: 1)),
        throwsA(isA<ServerFailure>()),
      );
    });

    test('throws an OfflineFailure without a connection', () {
      final adapter = FakeHttpAdapter(
        (request) => throw DioException.connectionError(
          requestOptions: request,
          reason: 'offline',
        ),
      );

      expect(
        TandoorCookLogRepository(
          client(adapter),
          dio(adapter),
        ).create(NewCookLog(recipeId: 7, servings: 1)),
        throwsA(isA<OfflineFailure>()),
      );
    });
  });

  group('update and delete', () {
    /// A recorded entry as the server has it, with id 33, by Anna (2) or
    /// Ben (3).
    Map<String, Object?> stored({int author = 2}) =>
        Map<String, Object?>.from(
            (tandoorFixture('cook_log_list.json')! as Map)['results'][0] as Map,
          )
          ..['id'] = 33
          ..['created_by'] = user(author, author == 2 ? 'Anna' : 'Ben');

    /// Answers as Tandoor does; the current user is Anna (2).
    FakeHttpAdapter entryServer({int author = 2}) => FakeHttpAdapter((request) {
      final path = request.uri.path;
      if (path.endsWith('/api/user-preference/')) {
        return jsonResponse([
          {'user': user(2, 'Anna')},
        ]);
      }
      if (path.endsWith('/api/cook-log/33/')) {
        return switch (request.method) {
          'GET' => jsonResponse(stored(author: author)),
          'PATCH' => jsonResponse({
            ...stored(author: author),
            ...(request.data as Map).cast<String, Object?>(),
            // Tandoor answers in its own time zone.
            'created_at': '2026-11-01T19:30:00+01:00',
          }),
          'DELETE' => ResponseBody.fromString('', 204),
          _ => jsonResponse({'detail': 'Method not allowed.'}, status: 405),
        };
      }
      return jsonResponse({'detail': 'Not found.'}, status: 404);
    });

    List<String> writes(FakeHttpAdapter adapter) => [
      for (final request in adapter.requests)
        if (request.method != 'GET') '${request.method} ${request.uri.path}',
    ];

    test('update sends every field, null to clear', () async {
      final adapter = entryServer();

      final saved =
          await TandoorCookLogRepository(client(adapter), dio(adapter)).update(
            33,
            CookLogEdit(
              servings: 3,
              rating: null,
              comment: '  ',
              cookedAt: DateTime.utc(2026, 11, 1, 18, 30),
            ),
          );

      final patch = adapter.requests.last;
      expect(patch.method, 'PATCH');
      expect(patch.uri.path, '/tandoor/api/cook-log/33/');
      expect(patch.data, {
        'servings': 3,
        'rating': null,
        'comment': null,
        'created_at': '2026-11-01T18:30:00.000Z',
      });
      expect(saved.id, 33);
      expect(saved.servings, 3);
      expect(saved.rating, isNull);
      expect(saved.comment, isNull);
      expect(saved.createdAt, DateTime.utc(2026, 11, 1, 18, 30));
    });

    test('update sends a backdated time in UTC', () async {
      final adapter = entryServer();

      await TandoorCookLogRepository(client(adapter), dio(adapter)).update(
        33,
        CookLogEdit(
          servings: 2,
          rating: 5,
          comment: 'Lecker',
          cookedAt: DateTime.parse('2026-11-01T19:30:00+01:00'),
        ),
      );

      expect(adapter.requests.last.data, {
        'servings': 2,
        'rating': 5,
        'comment': 'Lecker',
        'created_at': '2026-11-01T18:30:00.000Z',
      });
    });

    test('refuses someone else\'s entry without writing', () async {
      // Admins may change any entry on the server; Yumdoor still refuses.
      final adapter = entryServer(author: 3);
      final repository = TandoorCookLogRepository(
        client(adapter),
        dio(adapter),
      );

      await expectLater(
        repository.update(
          33,
          CookLogEdit(
            servings: 1,
            rating: null,
            comment: null,
            cookedAt: DateTime.utc(2026, 11),
          ),
        ),
        throwsA(isA<UnauthorizedFailure>()),
      );
      await expectLater(
        repository.delete(33),
        throwsA(isA<UnauthorizedFailure>()),
      );
      expect(writes(adapter), isEmpty);
    });

    test('update of a missing entry throws a NotFoundFailure', () {
      final adapter = entryServer();

      expect(
        TandoorCookLogRepository(client(adapter), dio(adapter)).update(
          34,
          CookLogEdit(
            servings: 1,
            rating: null,
            comment: null,
            cookedAt: DateTime.utc(2026, 11),
          ),
        ),
        throwsA(isA<NotFoundFailure>()),
      );
    });

    test('delete sends a DELETE for the entry', () async {
      final adapter = entryServer();

      await TandoorCookLogRepository(client(adapter), dio(adapter)).delete(33);

      expect(writes(adapter), ['DELETE /tandoor/api/cook-log/33/']);
    });
  });

  group('lastCooked', () {
    test('is the current user\'s newest entry for the recipe', () async {
      final adapter = cookLogServer([
        [
          entry(1, 2, '2026-10-01T19:00:00Z'),
          // `created_at` can be set, so it isn't in id order.
          entry(2, 2, '2026-11-02T19:00:00Z'),
          entry(3, 2, '2026-10-20T19:00:00Z'),
          // Ben's is newer, but not Anna's.
          entry(4, 3, '2026-11-10T19:00:00Z'),
        ],
      ]);

      final repository = TandoorCookLogRepository(
        client(adapter),
        dio(adapter),
      );
      expect(await repository.lastCooked(7), DateTime.utc(2026, 11, 2, 19));

      final list = adapter.requests.last.uri.queryParameters;
      expect(list['recipe'], '7');
      // The user is looked up once.
      await repository.lastCooked(7);
      expect(
        adapter.requests.where(
          (r) => r.uri.path.endsWith('/api/user-preference/'),
        ),
        hasLength(1),
      );
    });

    test('looks past an entry logged later with an older date', () async {
      final adapter = cookLogServer([
        [
          for (var id = 1; id <= 99; id++) entry(id, 3, '2026-01-01T19:00:00Z'),
          entry(100, 2, '2026-11-02T19:00:00Z'),
        ],
        // Logged last, cooked last year.
        [entry(101, 2, '2025-05-01T19:00:00Z')],
      ]);

      expect(
        await TandoorCookLogRepository(
          client(adapter),
          dio(adapter),
        ).lastCooked(7),
        DateTime.utc(2026, 11, 2, 19),
      );
    });

    test('is null if the user never cooked it', () async {
      final adapter = cookLogServer([
        [entry(1, 3, '2026-10-01T19:00:00Z')],
      ]);

      expect(
        await TandoorCookLogRepository(
          client(adapter),
          dio(adapter),
        ).lastCooked(7),
        isNull,
      );
    });

    test('is null for a recipe without entries', () async {
      final adapter = cookLogServer([]);

      expect(
        await TandoorCookLogRepository(
          client(adapter),
          dio(adapter),
        ).lastCooked(7),
        isNull,
      );
    });

    test('reads the newest pages first', () async {
      final adapter = cookLogServer([
        [
          for (var id = 1; id <= 100; id++)
            entry(id, 2, '2026-01-01T19:00:00Z'),
        ],
        [
          for (var id = 101; id <= 200; id++)
            entry(id, 2, '2026-06-01T19:00:00Z'),
        ],
        [entry(201, 3, '2026-11-01T19:00:00Z')],
      ]);

      expect(
        await TandoorCookLogRepository(
          client(adapter),
          dio(adapter),
        ).lastCooked(7),
        DateTime.utc(2026, 6, 1, 19),
      );
      final pages = [
        for (final request in adapter.requests)
          if (request.uri.path.endsWith('/api/cook-log/'))
            request.uri.queryParameters['page'],
      ];
      expect(pages, ['1', '3', '2']);
    });
  });

  /// A recorded entry of the space's cook log ([tandoorFixture]) with
  /// [id], [recipe] and [createdAt]; [byBen] switches the author.
  Map<String, Object?> logEntry(
    int id,
    int recipe,
    String createdAt, {
    bool byBen = false,
  }) {
    final results =
        (tandoorFixture('cook_log_list.json')! as Map)['results'] as List;
    return Map<String, Object?>.from(results[byBen ? 1 : 0] as Map)
      ..['id'] = id
      ..['recipe'] = recipe
      ..['created_at'] = createdAt;
  }

  /// The recorded recipes, by their ids. 66 is someone else's private
  /// recipe, 77 one the server fails to send; any other id is gone.
  const recipeFixtures = {
    58: 'recipe_apfelkuchen.json',
    51: 'recipe_karottensuppe.json',
  };

  /// [pages] are the space's cook log pages, oldest first, 100 entries
  /// each (or [pageSize]) as the repository asks for. [count] is what the server says, if
  /// it changed between requests.
  FakeHttpAdapter spaceServer(
    List<List<Map<String, Object?>>> pages, {
    int? count,
    int pageSize = 100,
  }) {
    count ??= pages.fold<int>(0, (sum, page) => sum + page.length);
    return FakeHttpAdapter((request) {
      final path = request.uri.path;
      if (path.endsWith('/api/cook-log/')) {
        final query = request.uri.queryParameters;
        expect(query['page_size'], '$pageSize');
        expect(query, isNot(contains('recipe')));
        final page = int.parse(query['page'] ?? '1');
        if (page > pages.length && page > 1) {
          return jsonResponse({'detail': 'Invalid page.'}, status: 404);
        }
        return jsonResponse({
          'count': count,
          'next': page < pages.length ? 'next' : null,
          'previous': null,
          'results': pages.isEmpty ? [] : pages[page - 1],
        });
      }
      final recipe = RegExp(r'/api/recipe/(\d+)/$').firstMatch(path);
      if (recipe != null) {
        final id = int.parse(recipe[1]!);
        if (id == 66) {
          return jsonResponse({
            'detail': 'You do not have permission to perform this action.',
          }, status: 403);
        }
        if (id == 77) return jsonResponse('Server Error', status: 500);
        if (recipeFixtures[id] case final fixture?) {
          return jsonResponse(tandoorFixture(fixture));
        }
      }
      return jsonResponse({'detail': 'Not found.'}, status: 404);
    });
  }

  List<String?> cookLogPages(FakeHttpAdapter adapter) => [
    for (final request in adapter.requests)
      if (request.uri.path.endsWith('/api/cook-log/'))
        request.uri.queryParameters['page'],
  ];

  List<String> recipeRequests(FakeHttpAdapter adapter) => [
    for (final request in adapter.requests)
      if (request.uri.path.contains('/api/recipe/')) request.uri.path,
  ];

  group('recent', () {
    test('is newest first, with recipe and author', () async {
      final adapter = spaceServer([
        [
          logEntry(1, 58, '2026-10-01T19:00:00Z'),
          // `created_at` can be set, so it isn't in id order.
          logEntry(2, 51, '2026-11-02T19:00:00Z', byBen: true),
          logEntry(3, 58, '2026-10-20T19:00:00Z', byBen: true),
        ],
      ]);

      final recent = await TandoorCookLogRepository(
        client(adapter),
        dio(adapter),
      ).recent();

      expect([for (final r in recent) r.entry.id], [2, 3, 1]);
      final newest = recent.first;
      expect(newest.recipe.id, 51);
      expect(newest.recipe.name, 'Karottensuppe mit Ingwer');
      expect(newest.entry.createdBy?.name, 'Ben');
      expect(newest.entry.createdAt, DateTime.utc(2026, 11, 2, 19));
      expect(recent[1].recipe.name, 'Apfelkuchen vom Blech');
      expect(recent[2].entry.createdBy?.name, 'Anna');
      // Each recipe is loaded once.
      expect(recipeRequests(adapter), hasLength(2));
    });

    test('reads pages from the newest and stops at the limit', () async {
      final adapter = spaceServer([
        [
          for (var id = 1; id <= 100; id++)
            logEntry(id, 58, '2026-01-01T19:00:00Z'),
        ],
        [
          for (var id = 101; id <= 200; id++)
            logEntry(id, 58, '2026-06-01T19:00:00Z'),
        ],
        [
          logEntry(201, 51, '2026-11-01T19:00:00Z'),
          logEntry(202, 58, '2026-11-02T19:00:00Z'),
        ],
      ]);

      final recent = await TandoorCookLogRepository(
        client(adapter),
        dio(adapter),
      ).recent(limit: 4);

      // Equal dates go by id, newest first.
      expect([for (final r in recent) r.entry.id], [202, 201, 200, 199]);
      // Page 1 for the count, then from the end; page 2 has enough.
      expect(cookLogPages(adapter), ['1', '3', '2']);
      expect(recipeRequests(adapter), hasLength(2));
    });

    test('leaves out entries from before since', () async {
      String october(int day) => '2026-10-${'$day'.padLeft(2, '0')}T19:00:00Z';
      final adapter = spaceServer([
        [
          for (var id = 1; id <= 100; id++)
            logEntry(id, 58, '2026-01-01T19:00:00Z'),
        ],
        [
          for (var id = 101; id <= 200; id++)
            logEntry(id, 58, october(id % 28 + 1)),
        ],
        [logEntry(201, 51, '2026-11-20T19:00:00Z')],
      ]);

      final since = DateTime.utc(2026, 10, 27);
      final recent = await TandoorCookLogRepository(
        client(adapter),
        dio(adapter),
      ).recent(since: since);

      // 201, and the four entries each of October 27 and 28.
      expect(recent.first.entry.id, 201);
      expect(recent, hasLength(9));
      expect(recent.every((r) => !r.entry.createdAt.isBefore(since)), isTrue);
      // Page 1 is all before since, so nothing older would be read.
      expect(cookLogPages(adapter), ['1', '3', '2', '1']);
    });

    test('goes on past a backdated entry on a newer page', () async {
      final adapter = spaceServer([
        [
          for (var id = 1; id <= 100; id++)
            logEntry(id, 58, '2026-11-20T19:00:00Z'),
        ],
        // Logged later, with a date from long ago.
        [logEntry(101, 51, '2026-01-01T19:00:00Z')],
      ]);

      final recent = await TandoorCookLogRepository(
        client(adapter),
        dio(adapter),
      ).recent(limit: 3, since: DateTime.utc(2026, 11));

      expect([for (final r in recent) r.entry.id], [100, 99, 98]);
    });

    test('skips entries whose recipe is gone or private', () async {
      final adapter = spaceServer([
        [
          logEntry(1, 58, '2026-11-01T19:00:00Z'),
          logEntry(2, 66, '2026-11-02T19:00:00Z', byBen: true),
          logEntry(3, 99, '2026-11-03T19:00:00Z'),
          logEntry(4, 51, '2026-11-04T19:00:00Z', byBen: true),
          logEntry(5, 66, '2026-11-05T19:00:00Z', byBen: true),
        ],
      ]);

      final recent = await TandoorCookLogRepository(
        client(adapter),
        dio(adapter),
      ).recent(limit: 2);

      expect([for (final r in recent) r.entry.id], [4, 1]);
      // 66 is asked for once, although two entries need it.
      expect(
        recipeRequests(adapter).where((p) => p.endsWith('/66/')),
        hasLength(1),
      );
    });

    test('uses stored recipes instead of fetching them', () async {
      final adapter = spaceServer([
        [
          logEntry(1, 58, '2026-11-01T19:00:00Z'),
          logEntry(2, 51, '2026-11-02T19:00:00Z'),
        ],
      ]);
      const stored = RecipeSummary(id: 58, name: 'Apfelkuchen (gespeichert)');

      final recent = await TandoorCookLogRepository(
        client(adapter),
        dio(adapter),
        storedRecipe: (id) async => id == 58 ? stored : null,
      ).recent();

      expect(recent.last.recipe, stored);
      expect(recipeRequests(adapter), ['/tandoor/api/recipe/51/']);
    });

    test('reads at most the five newest pages, without a gap', () async {
      final adapter = spaceServer([
        for (var page = 0; page < 7; page++)
          [
            for (var id = 1; id <= 100; id++)
              logEntry(page * 100 + id, 66, '2026-06-01T19:00:00Z'),
          ],
      ]);
      final repository = TandoorCookLogRepository(
        client(adapter),
        dio(adapter),
      );

      expect(await repository.recent(), isEmpty);
      // Page 1 for the count, then 7 to 3; not page 1 after a gap.
      expect(cookLogPages(adapter), ['1', '7', '6', '5', '4', '3']);

      // The private recipe isn't asked for again.
      await repository.recent();
      expect(recipeRequests(adapter), hasLength(1));
    });

    test('skips an entry whose recipe the server fails to send', () async {
      final adapter = spaceServer([
        [
          logEntry(1, 58, '2026-11-01T19:00:00Z'),
          logEntry(2, 77, '2026-11-02T19:00:00Z'),
        ],
      ]);

      final recent = await TandoorCookLogRepository(
        client(adapter),
        dio(adapter),
      ).recent();

      expect([for (final r in recent) r.entry.id], [1]);
    });

    test('copes with entries deleted or added between requests', () async {
      final page = [
        for (var id = 1; id <= 100; id++)
          logEntry(id, 58, '2026-06-01T19:00:00Z'),
      ];
      // Page 1 counted 301 entries, so a fourth page, deleted since.
      final deleted = spaceServer([page, page, page], count: 301);
      expect(
        await TandoorCookLogRepository(
          client(deleted),
          dio(deleted),
        ).recent(limit: 3),
        hasLength(3),
      );
      expect(cookLogPages(deleted), ['1', '4', '3']);

      // Page 1 counted 200, so two pages; a third one was added since. The
      // pages overlap, as a deletion moves entries between them.
      final added = spaceServer([
        page,
        page,
        [
          logEntry(100, 58, '2026-06-01T19:00:00Z'),
          logEntry(201, 51, '2026-11-02T19:00:00Z'),
        ],
      ], count: 200);
      final recent = await TandoorCookLogRepository(
        client(added),
        dio(added),
      ).recent(limit: 3);
      expect([for (final r in recent) r.entry.id], [201, 100, 99]);
      expect(cookLogPages(added), ['1', '2', '3']);
    });

    test('is empty for an empty cook log or a limit of 0', () async {
      final adapter = spaceServer([]);
      final repository = TandoorCookLogRepository(
        client(adapter),
        dio(adapter),
      );

      expect(await repository.recent(), isEmpty);
      expect(await repository.recent(limit: 0), isEmpty);
    });

    test('throws an OfflineFailure without a connection', () {
      final adapter = FakeHttpAdapter(
        (request) => throw DioException.connectionError(
          requestOptions: request,
          reason: 'offline',
        ),
      );

      expect(
        TandoorCookLogRepository(client(adapter), dio(adapter)).recent(),
        throwsA(isA<OfflineFailure>()),
      );
    });
  });

  group('feed', () {
    /// A server holding [log], oldest first, sending pages of 25 entries
    /// sliced from it at the time of each request, so changing [log] between
    /// requests shifts the pages as on Tandoor. [count] overrides the count
    /// of the first request.
    FakeHttpAdapter logServer(List<Map<String, Object?>> log, {int? count}) {
      var counted = false;
      final recipes = spaceServer([]);
      return FakeHttpAdapter((request) {
        final path = request.uri.path;
        if (!path.endsWith('/api/cook-log/')) {
          return recipes.respond(request);
        }
        final query = request.uri.queryParameters;
        expect(query['page_size'], '25');
        expect(query, isNot(contains('recipe')));
        final page = int.parse(query['page'] ?? '1');
        final start = (page - 1) * 25;
        if (page > 1 && start >= log.length) {
          return jsonResponse({'detail': 'Invalid page.'}, status: 404);
        }
        final end = start + 25 < log.length ? start + 25 : log.length;
        final firstCount = counted ? null : count;
        counted = true;
        return jsonResponse({
          'count': firstCount ?? log.length,
          'next': end < log.length ? 'next' : null,
          'previous': null,
          'results': log.sublist(start, end),
        });
      });
    }

    /// [n] entries with ids 1 to [n], in date order, alternating between
    /// Anna's and Ben's and two recipes.
    List<Map<String, Object?>> entries(int n) => [
      for (var id = 1; id <= n; id++)
        logEntry(
          id,
          id.isEven ? 58 : 51,
          DateTime.utc(2026, 6).add(Duration(hours: id)).toIso8601String(),
          byBen: id.isOdd,
        ),
    ];

    List<int> ids(CookLogFeedPage page) => [
      for (final item in page.items) item.entry.id,
    ];

    test('pages from the newest with a cursor, everyone\'s entries', () async {
      final adapter = logServer(entries(60));
      final repository = TandoorCookLogRepository(
        client(adapter),
        dio(adapter),
      );

      final first = await repository.feed();

      // Page 3 has 10 entries, too few, so page 2 too.
      expect(ids(first), [for (var id = 60; id >= 26; id--) id]);
      expect(cookLogPages(adapter), ['1', '3', '2']);
      expect(first.next, const CookLogFeedCursor(page: 1, beforeId: 26));
      final authors = {for (final i in first.items) i.entry.createdBy?.name};
      expect(authors, {'Anna', 'Ben'});
      expect(first.items.first.recipe.name, 'Apfelkuchen vom Blech');

      final second = await repository.feed(cursor: first.next);

      expect(ids(second), [for (var id = 25; id >= 1; id--) id]);
      expect(second.next, isNull);
      // Each recipe is loaded once for the whole feed.
      expect(recipeRequests(adapter), hasLength(2));
    });

    test('sorts a page by date: a backdated entry goes down', () async {
      final log = entries(5)..add(logEntry(6, 58, '2025-01-01T12:00:00Z'));
      final adapter = logServer(log);

      final page = await TandoorCookLogRepository(
        client(adapter),
        dio(adapter),
      ).feed();

      expect(ids(page), [5, 4, 3, 2, 1, 6]);
      expect(page.next, isNull);
    });

    test('neither skips nor repeats when pages shift', () async {
      final log = entries(60);
      final adapter = logServer(log);
      final repository = TandoorCookLogRepository(
        client(adapter),
        dio(adapter),
      );
      final first = await repository.feed();

      // Meanwhile one entry is logged and two are deleted: one shown, one
      // not. Page 1 now ends with 26, which was shown.
      log
        ..add(entries(61).last)
        ..removeWhere((e) => e['id'] == 5 || e['id'] == 40);
      final second = await repository.feed(cursor: first.next);

      expect(ids(second), [for (var id = 25; id >= 1; id--) id]..remove(5));
      expect(second.next, isNull);
    });

    test('skips a page deleted since the count', () async {
      // Page 1 counted 51 entries, so page 3 holds one; it is gone since.
      final adapter = logServer(entries(50), count: 51);

      final page = await TandoorCookLogRepository(
        client(adapter),
        dio(adapter),
      ).feed();

      expect(ids(page), [for (var id = 50; id >= 26; id--) id]);
      expect(cookLogPages(adapter), ['1', '3', '2']);
      expect(page.next, const CookLogFeedCursor(page: 1, beforeId: 26));
    });

    test('leaves out entries the user can\'t see and reads on', () async {
      final log = [
        for (final entry in entries(50))
          // Ids 30 to 50: someone else's private recipe.
          if (entry['id']! as int >= 30) {...entry, 'recipe': 66} else entry,
      ];
      final adapter = logServer(log);

      final page = await TandoorCookLogRepository(
        client(adapter),
        dio(adapter),
      ).feed();

      expect(ids(page), [for (var id = 29; id >= 1; id--) id]);
      // Page 1 again: a deletion since the count may have moved an entry
      // onto it.
      expect(cookLogPages(adapter), ['1', '2', '1']);
      expect(page.next, isNull);
    });

    test('reads at most eight pages per call', () async {
      final log = [
        for (final entry in entries(250)) {...entry, 'recipe': 66},
      ];
      final adapter = logServer(log);
      final repository = TandoorCookLogRepository(
        client(adapter),
        dio(adapter),
      );

      final first = await repository.feed();

      expect(first.items, isEmpty);
      expect(cookLogPages(adapter), [
        '1',
        '10',
        '9',
        '8',
        '7',
        '6',
        '5',
        '4',
        '3',
      ]);
      expect(first.next, const CookLogFeedCursor(page: 2, beforeId: 51));

      final second = await repository.feed(cursor: first.next);
      expect(second.items, isEmpty);
      expect(second.next, isNull);
    });

    test('asks again for a recipe the server failed to send', () async {
      // 58 fails the first time.
      var failures = 1;
      final recipes = spaceServer([]);
      final log = [
        for (var id = 1; id <= 50; id++)
          logEntry(id, 58, '2026-06-01T19:00:00Z'),
      ];
      final adapter = FakeHttpAdapter((request) {
        if (request.uri.path.endsWith('/api/recipe/58/') && failures-- > 0) {
          return jsonResponse('Bad Gateway', status: 502);
        }
        if (request.uri.path.endsWith('/api/cook-log/')) {
          final page = int.parse(request.uri.queryParameters['page']!);
          return jsonResponse({
            'count': 50,
            'next': page < 2 ? 'next' : null,
            'previous': null,
            'results': log.sublist((page - 1) * 25, page * 25),
          });
        }
        return recipes.respond(request);
      });
      final repository = TandoorCookLogRepository(
        client(adapter),
        dio(adapter),
        feedPageSize: 25,
      );

      // Its recipe fails with page 2, and loads with page 1.
      final page = await repository.feed();

      expect(ids(page), [for (var id = 50; id >= 1; id--) id]);
      expect(recipeRequests(adapter), hasLength(2));
    });

    test('asks once more before leaving an entry out', () async {
      var failures = 1;
      final log = entries(3);
      final server = logServer(log);
      final adapter = FakeHttpAdapter((request) {
        if (request.uri.path.endsWith('/api/recipe/51/') && failures-- > 0) {
          return jsonResponse('Bad Gateway', status: 502);
        }
        return server.respond(request);
      });

      final page = await TandoorCookLogRepository(
        client(adapter),
        dio(adapter),
      ).feed();

      expect(ids(page), [3, 2, 1]);
    });

    test('rejects a page size outside 1 to 200', () {
      final adapter = logServer([]);
      for (final size in [0, 201]) {
        expect(
          () => TandoorCookLogRepository(
            client(adapter),
            dio(adapter),
            feedPageSize: size,
          ),
          throwsRangeError,
        );
      }
    });

    test('is empty for an empty cook log', () async {
      final adapter = logServer([]);

      final page = await TandoorCookLogRepository(
        client(adapter),
        dio(adapter),
      ).feed();

      expect(page.items, isEmpty);
      expect(page.next, isNull);
    });
  });

  group('history', () {
    test('is every entry of the recipe, newest first', () async {
      // Two pages of 200; dates out of id order, as `created_at` is
      // settable.
      final pages = [
        [
          for (var id = 1; id <= 200; id++)
            entry(id, id.isEven ? 2 : 3, '2026-01-01T19:00:00Z'),
        ],
        [
          entry(201, 3, '2026-11-02T19:00:00Z'),
          // Logged last, cooked long ago.
          entry(202, 2, '2025-05-01T19:00:00Z'),
        ],
      ];
      final adapter = FakeHttpAdapter((request) {
        final query = request.uri.queryParameters;
        expect(request.uri.path, '/tandoor/api/cook-log/');
        expect(query['recipe'], '7');
        expect(query['page_size'], '200');
        final page = int.parse(query['page']!);
        return jsonResponse({
          'count': 202,
          'next': page < 2 ? 'next' : null,
          'previous': null,
          'results': pages[page - 1],
        });
      });

      final history = (await TandoorCookLogRepository(
        client(adapter),
        dio(adapter),
      ).history(7)).entries;

      expect(history, hasLength(202));
      expect(history.first.id, 201);
      expect(history[1].id, 200);
      expect(history.last.id, 202);
      expect(
        {for (final e in history) e.createdBy?.name},
        {'User 2', 'User 3'},
      );
      // Page 1 for the count, then from the end.
      expect(adapter.requests, hasLength(3));
    });

    test('reads from the end and copes with deletions', () async {
      // Page 1 counted 401 entries, three pages; since then entries were
      // deleted, so page 3 is gone and page 2 moved towards page 1.
      final adapter = FakeHttpAdapter((request) {
        final page = int.parse(request.uri.queryParameters['page']!);
        Map<String, Object?> body(List<Map<String, Object?>> results) => {
          'count': 401,
          'next': page < 3 ? 'next' : null,
          'previous': null,
          'results': results,
        };
        return switch (page) {
          3 => jsonResponse({'detail': 'Invalid page.'}, status: 404),
          2 => jsonResponse(
            body([
              entry(2, 3, '2026-11-02T19:00:00Z'),
              entry(3, 2, '2026-11-03T19:00:00Z'),
            ]),
          ),
          _ => jsonResponse(
            body([
              entry(1, 2, '2026-11-01T19:00:00Z'),
              entry(2, 3, '2026-11-02T19:00:00Z'),
            ]),
          ),
        };
      });

      final history = (await TandoorCookLogRepository(
        client(adapter),
        dio(adapter),
      ).history(7)).entries;

      expect([for (final e in history) e.id], [3, 2, 1]);
      expect(
        [for (final r in adapter.requests) r.uri.queryParameters['page']],
        ['1', '3', '2', '1'],
      );
    });

    test('reads entries logged after the count', () async {
      // Page 1 counted 400 entries, two full pages; one was logged since.
      final adapter = FakeHttpAdapter((request) {
        final page = int.parse(request.uri.queryParameters['page']!);
        return jsonResponse({
          'count': 400,
          'next': page < 3 ? 'next' : null,
          'previous': null,
          'results': [entry(page, 2, '2026-11-0${page}T19:00:00Z')],
        });
      });

      final history = (await TandoorCookLogRepository(
        client(adapter),
        dio(adapter),
      ).history(7)).entries;

      expect([for (final e in history) e.id], [3, 2, 1]);
    });

    test('is empty for a recipe never cooked', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse({
          'count': 0,
          'next': null,
          'previous': null,
          'results': [],
        }),
      );

      expect(
        (await TandoorCookLogRepository(
          client(adapter),
          dio(adapter),
        ).history(7)).entries,
        isEmpty,
      );
    });
  });

  group('TandoorRecipeRepository', () {
    FakeHttpAdapter recipeServer() => FakeHttpAdapter(
      (_) => jsonResponse(tandoorFixture('recipe_apfelkuchen.json')),
    );

    test('fills in last cooked from the cook log', () async {
      final repository = TandoorRecipeRepository(
        client(recipeServer()),
        dio: Dio(),
        lastCooked: (id) async => DateTime.utc(2026, 11, 2),
      );

      final recipe = await repository.fetchRecipe(8);

      expect(recipe.lastCooked, DateTime.utc(2026, 11, 2));
    });

    test('shows the recipe if the cook log fails', () async {
      final repository = TandoorRecipeRepository(
        client(recipeServer()),
        dio: Dio(),
        lastCooked: (id) async => throw const ServerFailure(statusCode: 500),
      );

      final recipe = await repository.fetchRecipe(8);

      expect(recipe.lastCooked, isNull);
    });

    test('skips the cook log for a recipe that is not opened', () async {
      final asked = <int>[];
      final repository = TandoorRecipeRepository(
        client(recipeServer()),
        dio: Dio(),
        lastCooked: (id) async {
          asked.add(id);
          return DateTime.utc(2026, 11, 2);
        },
      );

      final recipe = await repository.fetchRecipe(8, opened: false);

      expect(recipe.name, isNotEmpty);
      expect(recipe.lastCooked, isNull);
      expect(asked, isEmpty);
    });
  });
}
