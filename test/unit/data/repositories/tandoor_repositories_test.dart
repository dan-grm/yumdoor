import 'dart:async';
import 'dart:math';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandoor_api/tandoor_api.dart' as api;
import 'package:yumdoor/core/cancellation.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/data/api/tandoor_dio.dart';
import 'package:yumdoor/data/repositories/tandoor_food_repository.dart';
import 'package:yumdoor/data/repositories/tandoor_keyword_repository.dart';
import 'package:yumdoor/data/repositories/tandoor_recipe_repository.dart';
import 'package:yumdoor/data/repositories/tandoor_server_repository.dart';
import 'package:yumdoor/data/repositories/tandoor_unit_repository.dart';
import 'package:yumdoor/data/repositories/tandoor_user_repository.dart';
import 'package:yumdoor/domain/models/diet.dart';
import 'package:yumdoor/domain/models/image_upload.dart';
import 'package:yumdoor/domain/models/recipe_query.dart';
import 'package:yumdoor/domain/models/recipe_sort.dart';
import 'package:yumdoor/domain/models/unit.dart';
import 'package:yumdoor/domain/models/user_ref.dart';

import '../../../fakes/fake_http_adapter.dart';
import '../../../fixtures/tandoor_fixtures.dart';

// The repositories against canned responses: request parameters and failure
// mapping. Behavior against a real Tandoor is in test/integration/.
void main() {
  final serverUrl = Uri.parse('https://example.com/tandoor');

  Dio fakeDio(FakeHttpAdapter adapter, {String? token = 'tda_test'}) =>
      createTandoorDio(serverUrl, token: token)..httpClientAdapter = adapter;

  api.ApiApi client(FakeHttpAdapter adapter) =>
      api.TandoorApi(dio: fakeDio(adapter), interceptors: const []).getApiApi();

  TandoorFoodRepository foodRepository(FakeHttpAdapter adapter) {
    final dio = fakeDio(adapter);
    return TandoorFoodRepository(
      api.TandoorApi(dio: dio, interceptors: const []).getApiApi(),
      dio,
    );
  }

  group('createTandoorDio', () {
    test('sends the token as a bearer token under the server path', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(tandoorFixture('keyword_list.json')),
      );

      await TandoorKeywordRepository(client(adapter)).autocomplete('Suppe');

      final request = adapter.requests.single;
      expect(request.uri.path, '/tandoor/api/keyword/');
      expect(request.headers['Authorization'], 'Bearer tda_test');
    });
  });

  group('TandoorRecipeRepository', () {
    test('searches by text, foods and keywords', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(tandoorFixture('recipe_list.json')),
      );

      final page =
          await TandoorRecipeRepository(
            client(adapter),
            dio: fakeDio(adapter),
          ).search(
            const RecipeQuery(
              text: ' Kuchen ',
              foodIds: {1, 2},
              keywordIds: {3},
            ),
            page: 2,
            pageSize: 3,
          );

      final query = adapter.requests.single.uri.queryParametersAll;
      expect(query['query'], ['Kuchen']);
      expect(query['foods_and'], ['1', '2']);
      expect(query['keywords_and'], ['3']);
      expect(query['page'], ['2']);
      expect(query['page_size'], ['3']);
      expect(page.items, hasLength(3));
      expect(page.totalCount, 25);
      expect(page.hasMore, isTrue);
    });

    test('filters by the current user\'s rating and last cooked day', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(tandoorFixture('recipe_list.json')),
      );

      await TandoorRecipeRepository(
        client(adapter),
        dio: fakeDio(adapter),
      ).search(
        RecipeQuery(minRating: 4, lastCookedBefore: DateTime(2026, 9, 1, 18)),
      );

      final query = adapter.requests.single.uri.queryParameters;
      expect(query['rating_gte'], '4');
      expect(query['cookedon_lte'], '2026-09-01');
    });

    test('maps the times cooked filters', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(tandoorFixture('recipe_list.json')),
      );
      final repository = TandoorRecipeRepository(
        client(adapter),
        dio: fakeDio(adapter),
      );

      await repository.search(const RecipeQuery(minTimesCooked: 5));
      await repository.search(const RecipeQuery(neverCooked: true));

      final [often, never] = [
        for (final r in adapter.requests) r.uri.queryParameters,
      ];
      expect(often['timescooked_gte'], '5');
      expect(often.containsKey('timescooked'), isFalse);
      // `timescooked_lte=0` would match nothing on Tandoor.
      expect(never['timescooked'], '0');
      expect(never.containsKey('timescooked_lte'), isFalse);
    });

    test('maps the cookable, book, creator and creation filters', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(tandoorFixture('recipe_list.json')),
      );
      final repository = TandoorRecipeRepository(
        client(adapter),
        dio: fakeDio(adapter),
      );

      await repository.search(
        RecipeQuery(
          maxMissingFoods: 0,
          bookIds: const {4, 7},
          createdBy: 2,
          createdAfter: DateTime(2026, 11, 4, 23),
        ),
      );
      await repository.search(const RecipeQuery(maxMissingFoods: 1));

      final [now, oneMissing] = [
        for (final r in adapter.requests) r.uri.queryParametersAll,
      ];
      // An int, although the schema says boolean (docs/TANDOOR_API.md).
      expect(now['makenow'], ['0']);
      expect(now['books_or'], ['4', '7']);
      expect(now['createdby'], ['2']);
      // The day, as for the last-cooked filter.
      expect(now['createdon_gte'], ['2026-11-04']);
      expect(oneMissing['makenow'], ['1']);
      expect(oneMissing.containsKey('books_or'), isFalse);
      expect(oneMissing.containsKey('createdby'), isFalse);
      expect(oneMissing.containsKey('createdon_gte'), isFalse);
    });

    test('reads every page for the quick recipes', () async {
      // 250 recipes that take 1, 2, … 250 minutes, half of it waiting.
      final template =
          (tandoorFixture('recipe_list.json') as Map)['results'] as List;
      final all = [
        for (var i = 0; i < 250; i++)
          {
            ...template.first as Map<String, dynamic>,
            'id': i + 1,
            'working_time': i ~/ 2,
            'waiting_time': i - i ~/ 2,
          },
      ];
      final adapter = FakeHttpAdapter((request) {
        final params = request.uri.queryParameters;
        final size = int.parse(params['page_size']!);
        final start = (int.parse(params['page']!) - 1) * size;
        final end = min(start + size, all.length);
        return jsonResponse({
          'count': all.length,
          'next': end < all.length ? 'http://localhost/next' : null,
          'previous': null,
          // The last page first, so quick ones are on every page.
          'results': [for (var i = start; i < end; i++) all[(i * 7) % 250]],
        });
      });
      final repository = TandoorRecipeRepository(
        client(adapter),
        dio: fakeDio(adapter),
      );

      final page = await repository.search(
        const RecipeQuery(quick: true, minRating: 4),
      );

      // 0 minutes is no time at all; 30 is still quick, 31 isn't.
      expect(
        {for (final r in page.items) r.id},
        {for (var minutes = 1; minutes <= 30; minutes++) minutes + 1},
      );
      expect(page.totalCount, 30);
      expect(page.hasMore, isFalse);
      expect(adapter.requests, hasLength(3));
      expect(
        adapter.requests.every(
          (r) => r.uri.queryParameters['rating_gte'] == '4',
        ),
        isTrue,
      );
    });

    test('finds quick recipes that slipped between two pages', () async {
      final template =
          (tandoorFixture('recipe_list.json') as Map)['results'] as List;
      Map<String, dynamic> recipe(int id) => {
        ...template.first as Map<String, dynamic>,
        'id': id,
        'rating': id == 101 ? 3.0 : null,
        'working_time': 10,
        'waiting_time': 0,
      };
      final adapter = FakeHttpAdapter((request) {
        final params = request.uri.queryParameters;
        final page = int.parse(params['page']!);
        final newest = params['sort_order'] == '-created_at';
        return jsonResponse({
          'count': 101,
          'next': page == 1 ? 'http://localhost/next' : null,
          'previous': null,
          'results': [
            if (newest)
              for (var i = 101; i > 0; i--)
                if ((i > 1) == (page == 1)) recipe(i),
            // By rating, 5 comes on both pages and 101 on none.
            if (!newest && page == 1)
              for (var i = 1; i <= 100; i++) recipe(i),
            if (!newest && page == 2) recipe(5),
          ],
        });
      });
      final repository = TandoorRecipeRepository(
        client(adapter),
        dio: fakeDio(adapter),
      );

      final page = await repository.search(
        const RecipeQuery(quick: true, sort: RecipeSort.rating),
      );

      expect(page.items, hasLength(101));
      // Where it belongs: the only one with a rating.
      expect(page.items.first.id, 101);
      expect(adapter.requests, hasLength(4));
    });

    group('for a diet', () {
      final food =
          ((tandoorFixture('food_list.json') as Map)['results'] as List).first
              as Map<String, dynamic>;
      final recipe =
          ((tandoorFixture('recipe_list.json') as Map)['results'] as List).first
              as Map<String, dynamic>;

      /// Food [id] with the classification [amount] (1 = vegan).
      Map<String, dynamic> classified(int id, num? amount) => {
        ...food,
        'id': id,
        'properties': [
          if (amount != null)
            {
              'id': id,
              'property_amount': amount,
              'property_type': {
                'id': 1,
                'name': 'Umbenannt',
                'description': 'egal [yumdoor:diet]',
              },
            },
        ],
      };

      /// A server with [foods] and recipes that have the foods of the same
      /// name in [recipes].
      FakeHttpAdapter server(
        List<Map<String, dynamic>> foods,
        Map<int, Set<int>> recipes,
      ) => FakeHttpAdapter((request) {
        final params = request.uri.queryParametersAll;
        final page = int.parse(params['page']!.single);
        final size = int.parse(params['page_size']!.single);
        final ids = {...?params['foods_or']?.map(int.parse)};
        final all = request.uri.path.endsWith('/food/')
            ? foods
            : [
                for (final MapEntry(:key, :value) in recipes.entries)
                  if (ids.isEmpty || value.any(ids.contains))
                    {...recipe, 'id': key},
              ];
        final start = (page - 1) * size;
        final end = min(start + size, all.length);
        return jsonResponse({
          'count': all.length,
          'next': end < all.length ? 'http://localhost/next' : null,
          'previous': null,
          'results': all.sublist(start, end),
        });
      });

      test('finds only recipes whose foods all suit', () async {
        final adapter = server(
          [
            classified(1, 1),
            classified(2, 2),
            classified(3, 3),
            classified(4, null),
            // Not a value Yumdoor writes.
            classified(5, 7),
          ],
          {
            11: {1},
            12: {1, 2},
            13: {1, 3, 4},
            14: {1, 4},
            15: {2, 4},
            16: {},
            17: {5},
          },
        );
        final repository = TandoorRecipeRepository(
          client(adapter),
          dio: fakeDio(adapter),
        );

        final vegan = await repository.search(
          const RecipeQuery(diet: Diet.vegan, minRating: 4),
        );
        expect({for (final r in vegan.items) r.id}, {11});
        expect(vegan.totalCount, 1);
        expect(vegan.hasMore, isFalse);
        expect(vegan.unclear, {14, 16, 17});
        // The filter goes with the search itself only.
        expect(
          adapter.requests.where(
            (r) => r.uri.queryParameters['rating_gte'] == '4',
          ),
          hasLength(1),
        );
        // A food's children are classified on their own.
        for (final request in adapter.requests) {
          final params = request.uri.queryParameters;
          expect(
            params['include_children'],
            params.containsKey('foods_or') ? 'false' : isNull,
          );
        }

        // What suits is remembered.
        adapter.requests.clear();
        final vegetarian = await repository.search(
          const RecipeQuery(diet: Diet.vegetarian),
        );
        expect({for (final r in vegetarian.items) r.id}, {11, 12});
        expect(vegetarian.unclear, {14, 15, 16, 17});
        expect(adapter.requests, hasLength(1));

        repository.forgetDiets();
        await repository.search(const RecipeQuery(diet: Diet.vegan));
        expect(adapter.requests.length, greaterThan(3));
      });

      test('asks for many foods in requests a server takes', () async {
        final adapter = server(
          [
            for (var id = 100001; id <= 101000; id++)
              classified(id, id.isEven ? 1 : null),
          ],
          {
            for (var id = 1; id <= 250; id++)
              id: {100000 + 2 * id, if (id > 150) 100001 + 2 * id},
          },
        );
        final repository = TandoorRecipeRepository(
          client(adapter),
          dio: fakeDio(adapter),
        );

        final page = await repository.search(
          const RecipeQuery(diet: Diet.vegan),
        );

        expect(page.items, hasLength(150));
        expect(page.unclear, hasLength(100));
        for (final request in adapter.requests) {
          expect('${request.uri}'.length, lessThan(4000));
        }
      });
    });

    test('sends the chosen sort order', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(tandoorFixture('recipe_list.json')),
      );
      final repository = TandoorRecipeRepository(
        client(adapter),
        dio: fakeDio(adapter),
      );

      await repository.search(const RecipeQuery(sort: RecipeSort.rating));
      await repository.search(const RecipeQuery(sort: RecipeSort.random));
      await repository.search(
        const RecipeQuery(text: 'Suppe', sort: RecipeSort.relevance),
      );
      await repository.search(const RecipeQuery(text: 'Suppe'));

      final [rating, random, relevance, byDefault] = [
        for (final r in adapter.requests) r.uri.queryParameters,
      ];
      expect(rating['sort_order'], '-rating');
      expect(rating.containsKey('random'), isFalse);
      expect(random['random'], 'true');
      expect(random.containsKey('sort_order'), isFalse);
      for (final params in [relevance, byDefault]) {
        expect(params.containsKey('sort_order'), isFalse);
        expect(params.containsKey('random'), isFalse);
      }
    });

    test('cancels the request with its CancelSignal', () async {
      final response = Completer<ResponseBody>();
      final adapter = FakeHttpAdapter((_) => response.future);
      final cancel = CancelSignal();

      final search = TandoorRecipeRepository(
        client(adapter),
        dio: fakeDio(adapter),
      ).search(const RecipeQuery(), cancel: cancel);
      cancel.cancel();

      await expectLater(search, throwsA(isA<CancelledFailure>()));
      response.complete(jsonResponse(tandoorFixture('recipe_list.json')));
    });

    test('leaves out empty filters', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(tandoorFixture('recipe_list.json')),
      );

      await TandoorRecipeRepository(
        client(adapter),
        dio: fakeDio(adapter),
      ).search(const RecipeQuery(text: '  '));

      expect(adapter.requests.single.uri.queryParameters.keys, {
        'page',
        'page_size',
      });
    });

    group('saved search of a dynamic book', () {
      final recipeList = tandoorFixture('recipe_list.json')! as Map;
      final overviews = [
        for (final r in recipeList['results'] as List) r as Map,
      ];

      Map<String, Object?> book(String? search) => {
        ...(tandoorFixture('recipe_book_list.json')! as Map)['results'].first
            as Map<String, dynamic>,
        'id': 5,
        'filter': search == null
            ? null
            : {
                'id': 3,
                'name': 'Gespeichert',
                'search': search,
                'shared': <Object>[],
                'created_by': 2,
              },
      };

      /// Answers the book with [search] and every recipe search with the
      /// fixture, or with [all] when the request asks for 100 at once.
      FakeHttpAdapter tandoor(String? search, {List<int> all = const []}) =>
          FakeHttpAdapter((request) {
            if (request.uri.path.endsWith('/recipe-book/5/')) {
              return jsonResponse(book(search));
            }
            if (request.uri.queryParameters['sort_order'] == 'created_at') {
              return jsonResponse({
                'count': all.length,
                'next': null,
                'previous': null,
                'results': [
                  for (final o in overviews)
                    if (all.contains(o['id'])) o,
                ],
              });
            }
            return jsonResponse(recipeList);
          });

      List<Map<String, List<String>>> recipeSearches(FakeHttpAdapter a) => [
        for (final r in a.requests)
          if (r.uri.path.endsWith('/api/recipe/')) r.uri.queryParametersAll,
      ];

      test('is sent with the other filters, without its order', () async {
        final adapter = tandoor(
          '{"keywords_or":[1,2],"rating_lte":4,"makenow":true,"query":"",'
          '"units":[{"id":6,"name":"g"}],'
          '"sort_order":"-rating","new":true,"version":"2"}',
        );

        final page =
            await TandoorRecipeRepository(
              client(adapter),
              dio: fakeDio(adapter),
            ).search(
              const RecipeQuery(
                savedSearchOfBook: 5,
                foodIds: {9},
                minRating: 2,
                sort: RecipeSort.name,
              ),
            );

        final query = recipeSearches(adapter).single;
        expect(query['keywords_or'], ['1', '2']);
        // Both bounds apply.
        expect(query['rating_gte'], ['2']);
        expect(query['rating_lte'], ['4']);
        expect(query['makenow'], ['true']);
        expect(query['units'], ['6']);
        expect(query['foods_and'], ['9']);
        expect(query['sort_order'], isNot(contains('-rating')));
        expect(query.keys, isNot(contains('new')));
        expect(query.keys, isNot(contains('version')));
        expect(query.keys, isNot(contains('query')));
        expect(query.keys, isNot(contains('books_or')));
        expect(page.items, hasLength(3));
        expect(page.totalCount, 25);
      });

      test(
        'keeps what the whole saved search finds when a parameter clashes',
        () async {
          final adapter = tandoor('{"keywords_or":[1]}', all: [58, 67]);
          final repository = TandoorRecipeRepository(
            client(adapter),
            dio: fakeDio(adapter),
          );

          final first = await repository.search(
            const RecipeQuery(savedSearchOfBook: 5, anyKeywordIds: {4}),
            pageSize: 3,
          );
          final second = await repository.search(
            const RecipeQuery(savedSearchOfBook: 5, anyKeywordIds: {4}),
            page: 2,
            pageSize: 3,
          );

          final [ours, all, ours2] = recipeSearches(adapter);
          // Ours wins in the request; the saved search's alone gives the ids.
          expect(ours['keywords_or'], ['4']);
          expect(all['keywords_or'], ['1']);
          expect(ours2['page'], ['2']);
          expect([for (final r in first.items) r.id], [58, 67]);
          expect(first.hasMore, isTrue);
          expect(first.totalCount, 2);
          expect(second.items, hasLength(2));
          // The later page reuses the book and the ids.
          expect(adapter.requests, hasLength(4));
        },
      );

      test('loads every page of the ids it finds', () async {
        final adapter = FakeHttpAdapter((request) {
          if (request.uri.path.endsWith('/recipe-book/5/')) {
            return jsonResponse(book('{"keywords_or":[1]}'));
          }
          final params = request.uri.queryParameters;
          if (params['sort_order'] == 'created_at') {
            final page = int.parse(params['page']!);
            return jsonResponse({
              'count': 250,
              'next': page < 3 ? 'next' : null,
              'previous': null,
              // Page 2 holds one of the recipes the search below finds.
              'results': [
                {...overviews[0], 'id': page == 2 ? 72 : 1000 + page},
              ],
            });
          }
          return jsonResponse(recipeList);
        });

        final page = await TandoorRecipeRepository(
          client(adapter),
          dio: fakeDio(adapter),
        ).search(const RecipeQuery(savedSearchOfBook: 5, anyKeywordIds: {4}));

        expect([for (final r in page.items) r.id], [72]);
        expect(
          [
            for (final r in adapter.requests)
              if (r.uri.queryParameters['sort_order'] == 'created_at')
                r.uri.queryParameters['page'],
          ]..sort(),
          ['1', '2', '3'],
        );
      });

      test('is checked by itself when it changes child matching', () async {
        final adapter = tandoor(
          '{"foods_or":[3],"include_children":false}',
          all: [72],
        );

        final page = await TandoorRecipeRepository(
          client(adapter),
          dio: fakeDio(adapter),
        ).search(const RecipeQuery(savedSearchOfBook: 5, foodIds: {9}));

        final [ours, all] = recipeSearches(adapter);
        expect(ours['foods_or'], ['3']);
        expect(ours.keys, isNot(contains('include_children')));
        expect(all['include_children'], ['false']);
        expect([for (final r in page.items) r.id], [72]);
      });

      test('is not checked by itself for the default child matching', () async {
        final adapter = tandoor('{"foods_or":[3],"include_children":true}');

        final page = await TandoorRecipeRepository(
          client(adapter),
          dio: fakeDio(adapter),
        ).search(const RecipeQuery(savedSearchOfBook: 5, foodIds: {9}));

        expect(recipeSearches(adapter), hasLength(1));
        expect(page.items, hasLength(3));
      });

      test('is checked by itself without the interceptor', () async {
        final adapter = tandoor('{"keywords_or":[1]}', all: [67]);
        // A Dio that doesn't send the saved search.
        final bare = api.TandoorApi(
          dio: Dio(BaseOptions(baseUrl: serverUrl.toString()))
            ..httpClientAdapter = adapter,
          interceptors: const [],
        ).getApiApi();

        final page = await TandoorRecipeRepository(
          bare,
          dio: Dio(),
        ).search(const RecipeQuery(savedSearchOfBook: 5));

        expect([for (final r in page.items) r.id], [67]);
      });

      test(
        'finds nothing for a book without one, or without the book',
        () async {
          final none = tandoor(null);
          final gone = FakeHttpAdapter(
            (_) => jsonResponse({'detail': 'Not found.'}, status: 404),
          );
          // Objects without an id, which Tandoor can't use either.
          final unreadable = tandoor('{"keywords_or":[{"name":"x"}]}');

          for (final adapter in [none, gone, unreadable]) {
            final page = await TandoorRecipeRepository(
              client(adapter),
              dio: fakeDio(adapter),
            ).search(const RecipeQuery(savedSearchOfBook: 5));

            expect(page.items, isEmpty);
            expect(page.hasMore, isFalse);
            expect(recipeSearches(adapter), isEmpty);
          }
        },
      );

      test('sees a clash under the name Tandoor reads first', () async {
        // `keywords` counts only without `keywords_or`.
        final adapter = tandoor(
          '{"keywords":[1],"foods":[2],"foods_or":[3]}',
          all: [58],
        );

        final page = await TandoorRecipeRepository(
          client(adapter),
          dio: fakeDio(adapter),
        ).search(const RecipeQuery(savedSearchOfBook: 5, anyKeywordIds: {4}));

        final [ours, all] = recipeSearches(adapter);
        expect(ours['keywords_or'], ['4']);
        expect(ours['foods_or'], ['3']);
        expect(ours.keys, isNot(contains('keywords')));
        expect(ours.keys, isNot(contains('foods')));
        expect(all['keywords_or'], ['1']);
        expect([for (final r in page.items) r.id], [58]);
      });

      test('a cancelled search stops waiting for shared ids', () async {
        final ids = Completer<ResponseBody>();
        final adapter = FakeHttpAdapter((request) {
          if (request.uri.path.endsWith('/recipe-book/5/')) {
            return jsonResponse(book('{"keywords_or":[1]}'));
          }
          if (request.uri.queryParameters['sort_order'] == 'created_at') {
            return ids.future;
          }
          return jsonResponse(recipeList);
        });
        final repository = TandoorRecipeRepository(
          client(adapter),
          dio: fakeDio(adapter),
        );
        const query = RecipeQuery(savedSearchOfBook: 5, anyKeywordIds: {4});
        final cancel = CancelSignal();

        final cancelled = repository.search(query, cancel: cancel);
        final other = repository.search(query);
        await pumpEventQueue();
        cancel.cancel();

        await expectLater(cancelled, throwsA(isA<CancelledFailure>()));
        ids.complete(
          jsonResponse({
            'count': 1,
            'next': null,
            'previous': null,
            'results': [overviews.first],
          }),
        );
        expect([for (final r in (await other).items) r.id], [58]);
        // One load of the book and the ids for both.
        expect(
          [
            for (final r in adapter.requests)
              if (r.uri.path.endsWith('/recipe-book/5/') ||
                  r.uri.queryParameters['sort_order'] == 'created_at')
                r.uri.path,
          ],
          ['/tandoor/api/recipe-book/5/', '/tandoor/api/recipe/'],
        );
      });
    });

    test('fetches a recipe', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(tandoorFixture('recipe_apfelkuchen.json')),
      );

      final recipe = await TandoorRecipeRepository(
        client(adapter),
        dio: fakeDio(adapter),
      ).fetchRecipe(58);

      expect(adapter.requests.single.uri.path, '/tandoor/api/recipe/58/');
      expect(recipe.name, 'Apfelkuchen vom Blech');
    });

    test('records a view of a recipe', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse({'id': 1, 'recipe': 58}, status: 201),
      );

      await TandoorRecipeRepository(
        client(adapter),
        dio: fakeDio(adapter),
      ).recordView(58);

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.uri.path, '/tandoor/api/view-log/');
      expect(request.data, {'recipe': 58});
    });

    group('deleting', () {
      TandoorRecipeRepository repository(FakeHttpAdapter adapter) =>
          TandoorRecipeRepository(client(adapter), dio: fakeDio(adapter));

      test('sends a DELETE', () async {
        final adapter = FakeHttpAdapter(
          (_) => ResponseBody.fromString('', 204),
        );

        await repository(adapter).deleteRecipe(58);

        final request = adapter.requests.single;
        expect(request.method, 'DELETE');
        expect(request.uri.path, '/tandoor/api/recipe/58/');
      });

      for (final (status, matcher) in [
        (403, isA<UnauthorizedFailure>()),
        (404, isA<NotFoundFailure>()),
        // A recipe that another recipe uses as a step.
        (500, isA<ServerFailure>()),
      ]) {
        test('maps $status to a Failure', () async {
          final adapter = FakeHttpAdapter(
            (_) => jsonResponse({'detail': 'no'}, status: status),
          );

          await expectLater(
            repository(adapter).deleteRecipe(58),
            throwsA(matcher),
          );
        });
      }
    });

    group('images', () {
      final upload = ImageUpload(
        bytes: Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]),
        fileName: 'apfelkuchen.png',
        mimeType: 'image/png',
      );

      /// Answers the PUT with [image] as the recipe's image path.
      FakeHttpAdapter imageAdapter({Object? image, int status = 200}) =>
          FakeHttpAdapter(
            (_) => jsonResponse({
              'image': image,
              'image_url': null,
            }, status: status),
          );

      TandoorRecipeRepository repository(FakeHttpAdapter adapter) =>
          TandoorRecipeRepository(client(adapter), dio: fakeDio(adapter));

      test('uploads an image as multipart and returns its URL', () async {
        // With MEDIA_URL set for a Tandoor under a subpath.
        final adapter = imageAdapter(image: '/tandoor/media/recipes/a_58.png');

        final url = await repository(adapter).uploadImage(58, upload);

        final put = adapter.requests.single;
        expect(put.method, 'PUT');
        expect(put.uri.path, '/tandoor/api/recipe/58/image/');
        expect(put.headers['Authorization'], 'Bearer tda_test');
        final form = put.data as FormData;
        expect(form.fields, isEmpty);
        final file = form.files.single;
        expect(file.key, 'image');
        expect(file.value.filename, 'apfelkuchen.png');
        expect(file.value.contentType.toString(), 'image/png');
        expect(file.value.length, 4);
        // Longer than the usual 30 s, for large photos on slow connections.
        expect(put.receiveTimeout, greaterThan(const Duration(minutes: 1)));
        expect(
          url,
          Uri.parse('https://example.com/tandoor/media/recipes/a_58.png'),
        );
      });

      test('keeps an absolute image URL', () async {
        final adapter = imageAdapter(
          image: 'https://media.example.com/recipes/a_58.png',
        );

        expect(
          await repository(adapter).uploadImage(58, upload),
          Uri.parse('https://media.example.com/recipes/a_58.png'),
        );
      });

      test('an upload without an image in the answer fails', () async {
        final adapter = imageAdapter();

        await expectLater(
          repository(adapter).uploadImage(58, upload),
          throwsA(isA<ServerFailure>()),
        );
      });

      test('removes the image with an empty form', () async {
        final adapter = imageAdapter();

        await repository(adapter).removeImage(58);

        final put = adapter.requests.single;
        expect(put.method, 'PUT');
        expect(put.uri.path, '/tandoor/api/recipe/58/image/');
        final form = put.data as FormData;
        expect(form.fields, isEmpty);
        expect(form.files, isEmpty);
      });

      test('removes the old photo if an import is refused', () async {
        final adapter = FakeHttpAdapter(
          (request) => (request.data as FormData).fields.isEmpty
              ? jsonResponse({'image': null, 'image_url': null})
              : jsonResponse({
                  'error': true,
                  'msg': 'Unsupported image type.',
                }, status: 400),
        );

        await expectLater(
          repository(adapter)
              .importImage(58, Uri.parse('https://example.org/a.avif')),
          throwsA(isA<ServerFailure>()),
        );
        expect(adapter.requests, hasLength(2));
      });

      test('reports why an import was refused if the cleanup fails', () async {
        final adapter = FakeHttpAdapter(
          (request) => (request.data as FormData).fields.isEmpty
              ? throw DioException.connectionError(
                  requestOptions: request,
                  reason: 'offline',
                )
              : jsonResponse({'error': true}, status: 400),
        );

        await expectLater(
          repository(adapter)
              .importImage(58, Uri.parse('https://example.org/a.avif')),
          throwsA(
            isA<ServerFailure>().having((f) => f.statusCode, 'status', 400),
          ),
        );
      });

      test('maps a refused size to a ServerFailure with 413', () async {
        final adapter = imageAdapter(status: 413);

        await expectLater(
          repository(adapter).uploadImage(58, upload),
          throwsA(
            isA<ServerFailure>().having((f) => f.statusCode, 'status', 413),
          ),
        );
      });

      for (final (type, error) in [
        // How the web reports a reset connection.
        (DioExceptionType.connectionError, null),
        // How native does: a SocketException while sending.
        (
          DioExceptionType.unknown,
          const SocketException('Connection reset by peer'),
        ),
      ]) {
        test('an upload cut off ($type) is an interrupted upload', () async {
          final adapter = FakeHttpAdapter(
            (request) => throw DioException(
              requestOptions: request,
              type: type,
              error: error,
            ),
          );

          await expectLater(
            repository(adapter).uploadImage(58, upload),
            throwsA(isA<UploadInterruptedFailure>()),
          );
          // A removal sends nothing large: it fails like any request.
          await expectLater(
            repository(adapter).removeImage(58),
            throwsA(isNot(isA<UploadInterruptedFailure>())),
          );
        });
      }
    });

    test('throws NotFoundFailure for a missing recipe', () {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse({
          'detail': 'No Recipe matches the given query.',
        }, status: 404),
      );

      expect(
        TandoorRecipeRepository(
          client(adapter),
          dio: fakeDio(adapter),
        ).fetchRecipe(1),
        throwsA(isA<NotFoundFailure>()),
      );
    });

    test('throws UnauthorizedFailure for a rejected token', () {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse({
          'detail': 'Authentication credentials were not provided.',
        }, status: 403),
      );

      expect(
        TandoorRecipeRepository(
          client(adapter),
          dio: fakeDio(adapter),
        ).search(const RecipeQuery()),
        throwsA(isA<UnauthorizedFailure>()),
      );
    });
  });

  test('TandoorFoodRepository asks for at most limit foods', () async {
    final adapter = FakeHttpAdapter(
      (_) => jsonResponse(tandoorFixture('food_list.json')),
    );

    final foods = await foodRepository(adapter)
        .autocomplete('Karotte', limit: 5);

    final query = adapter.requests.single.uri.queryParameters;
    expect(query['query'], 'Karotte');
    expect(query['page_size'], '5');
    expect(foods.single.name, 'Karotte');
  });

  Object? firstResult(String fixture) =>
      ((tandoorFixture(fixture)! as Map<String, Object?>)['results']!
              as List<Object?>)
          .first;

  test('TandoorFoodRepository fetches a food by id', () async {
    final adapter = FakeHttpAdapter(
      (_) => jsonResponse(firstResult('food_list.json')),
    );

    final food = await foodRepository(adapter).fetchFood(178);

    expect(adapter.requests.single.uri.path, '/tandoor/api/food/178/');
    expect(food.pluralName, 'Karotten');
  });

  group('TandoorFoodRepository and the food tree', () {
    test('roots lists the foods without a parent, 200 a page', () async {
      final list = tandoorFixture('food_list.json')! as Map<String, Object?>;
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse({...list, 'next': 'http://x/?page=3'}),
      );

      final page = await foodRepository(adapter).roots(page: 2);

      final query = adapter.requests.single.uri.queryParameters;
      expect(query['root'], '0');
      expect(query['page'], '2');
      expect(query['page_size'], '200');
      expect(page.items.single.name, 'Karotte');
      expect(page.hasMore, isTrue);
    });

    test('move puts a food under a parent, or at the top for null', () async {
      final adapter = FakeHttpAdapter((_) => jsonResponse({'msg': 'moved'}));
      final foods = foodRepository(adapter);

      await foods.move(7, parentId: 3);
      await foods.move(7, parentId: null);

      expect(adapter.requests.map((r) => (r.method, r.uri.path)), [
        ('PUT', '/tandoor/api/food/7/move/3/'),
        ('PUT', '/tandoor/api/food/7/move/0/'),
      ]);
    });

    test('move maps a missing food to NotFoundFailure', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse({'error': true}, status: 404),
      );

      await expectLater(
        foodRepository(adapter).move(7, parentId: 3),
        throwsA(isA<NotFoundFailure>()),
      );
    });

    test('isInRecipes searches recipes with the food', () async {
      var count = 0;
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse({
          'count': count,
          'next': null,
          'previous': null,
          'results': <Object?>[],
        }),
      );
      final foods = foodRepository(adapter);

      expect(await foods.isInRecipes(7), isFalse);
      count = 2;
      expect(await foods.isInRecipes(7), isTrue);

      final query = adapter.requests.first.uri.queryParametersAll;
      expect(adapter.requests.first.uri.path, '/tandoor/api/recipe/');
      expect(query['foods_or'], ['7']);
      expect(query['page_size'], ['1']);
    });

    test('create sends a description and a category by name', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(firstResult('food_list.json'), status: 201),
      );

      await foodRepository(adapter)
          .create('Oropax', description: 'Gruppe', category: 'Drogerie');

      expect(adapter.requests.single.data, {
        'name': 'Oropax',
        'description': 'Gruppe',
        'supermarket_category': {'name': 'Drogerie'},
      });
    });
  });

  test('TandoorKeywordRepository fetches a keyword by id', () async {
    final adapter = FakeHttpAdapter(
      (_) => jsonResponse(firstResult('keyword_list.json')),
    );

    final keyword = await TandoorKeywordRepository(client(adapter))
        .fetchKeyword(45);

    expect(adapter.requests.single.uri.path, '/tandoor/api/keyword/45/');
    expect(keyword.name, 'Suppe');
  });

  group('TandoorUnitRepository.autocomplete', () {
    test('asks for at most limit units matching the text', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(tandoorFixture('unit_list.json')),
      );

      final units = await TandoorUnitRepository(client(adapter))
          .autocomplete(' l ', limit: 4);

      final request = adapter.requests.single;
      expect(request.uri.path, '/tandoor/api/unit/');
      expect(request.uri.queryParameters['query'], 'l');
      // Room for fuzzy suggestions that get left out.
      expect(request.uri.queryParameters['page_size'], '200');
      expect(units.map((u) => u.name), ['l', 'clove', 'EL', 'ml']);
      expect(units.first.pluralName, 'l');
    });

    test('leaves out fuzzy suggestions that don\'t contain the text', () async {
      final fixture = tandoorFixture('unit_list.json')! as Map<String, Object?>;
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse({
          ...fixture,
          'results': [
            {'id': 1, 'name': 'Bund', 'plural_name': 'Bunde'},
            {'id': 2, 'name': 'Prise', 'plural_name': 'Prisen'},
            {'id': 3, 'name': 'Stück', 'plural_name': 'Stücke'},
            // Only the plural contains the text; Tandoor doesn't search it.
            {'id': 4, 'name': 'EL', 'plural_name': 'Stückchen'},
          ],
        }),
      );

      final units = await TandoorUnitRepository(client(adapter))
          .autocomplete('stuck');

      expect(units.map((u) => u.id), [3]);
    });

    test('asks for exactly limit units without a text', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(tandoorFixture('unit_list.json')),
      );

      final units = await TandoorUnitRepository(client(adapter))
          .autocomplete('', limit: 3);

      expect(adapter.requests.single.uri.queryParameters['page_size'], '3');
      expect(units, hasLength(3));
    });

    test('maps failures', () async {
      final adapter = FakeHttpAdapter((_) => jsonResponse({}, status: 403));

      expect(
        TandoorUnitRepository(client(adapter)).autocomplete('g'),
        throwsA(isA<UnauthorizedFailure>()),
      );
    });
  });

  group('create', () {
    // Tandoor answers 201 with the new or the existing object.
    FakeHttpAdapter created(Object? body) =>
        FakeHttpAdapter((_) => jsonResponse(body, status: 201));

    test('TandoorFoodRepository posts the trimmed name', () async {
      final adapter = created(firstResult('food_list.json'));

      final food = await foodRepository(adapter).create('  karotte ');

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.uri.path, '/tandoor/api/food/');
      expect(request.data, {'name': 'karotte'});
      expect(food.name, 'Karotte');
      expect(food.pluralName, 'Karotten');
    });

    test('TandoorUnitRepository posts the trimmed name', () async {
      final adapter = created(
        (tandoorFixture('unit_list.json')! as Map)['results'][2],
      );

      final unit = await TandoorUnitRepository(client(adapter)).create(' el');

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.uri.path, '/tandoor/api/unit/');
      expect(request.data, {'name': 'el'});
      expect(unit, const Unit(id: 22, name: 'EL', pluralName: 'EL'));
    });

    test('TandoorKeywordRepository posts the trimmed name', () async {
      final adapter = created(firstResult('keyword_list.json'));

      final keyword = await TandoorKeywordRepository(client(adapter))
          .create('suppe ');

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.uri.path, '/tandoor/api/keyword/');
      expect(request.data, {'name': 'suppe'});
      expect(keyword.name, 'Suppe');
    });

    test('fails a blank name without a request', () async {
      final adapter = created(null);
      final api = client(adapter);

      await expectLater(
        foodRepository(adapter).create('  '),
        throwsArgumentError,
      );
      await expectLater(
        TandoorUnitRepository(api).create(''),
        throwsArgumentError,
      );
      await expectLater(
        TandoorKeywordRepository(api).create('\n'),
        throwsArgumentError,
      );
      expect(adapter.requests, isEmpty);
    });

    test('maps a rejected name to a ServerFailure', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse({
          'name': ['Ensure this field has no more than 64 characters.'],
        }, status: 400),
      );

      await expectLater(
        TandoorKeywordRepository(client(adapter)).create('x' * 65),
        throwsA(isA<ServerFailure>()),
      );
    });
  });

  test('TandoorUserRepository reads the current user id', () async {
    final adapter = FakeHttpAdapter(
      (_) => jsonResponse([
        {
          'user': {'id': 7, 'username': 'anna', 'display_name': 'Anna'},
        },
      ]),
    );

    final id = await TandoorUserRepository(client(adapter)).currentUserId();

    expect(adapter.requests.single.uri.path, '/tandoor/api/user-preference/');
    expect(id, 7);
  });

  test('TandoorUserRepository lists the space members', () async {
    final adapter = FakeHttpAdapter(
      (_) => jsonResponse(tandoorFixture('user_list.json')),
    );

    final users = await TandoorUserRepository(client(adapter)).users();

    expect(adapter.requests.single.uri.path, '/tandoor/api/user/');
    expect(users, const [
      UserRef(id: 1, name: 'Admin', username: 'admin'),
      UserRef(id: 2, name: 'Anna', username: 'anna'),
      UserRef(id: 3, name: 'Ben', username: 'ben'),
    ]);
  });

  group('TandoorServerRepository', () {
    TandoorServerRepository repository(FakeHttpAdapter adapter) =>
        TandoorServerRepository(
          dioFor: (url) => createTandoorDio(url)..httpClientAdapter = adapter,
        );

    test('reads the version without a token', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(tandoorFixture('server_settings.json')),
      );

      final info = await repository(adapter).fetchServerInfo(serverUrl);

      expect(info.version, '2.7.12');
      final request = adapter.requests.single;
      expect(request.uri.path, '/tandoor/api/server-settings/current/');
      expect(request.headers, isNot(contains('Authorization')));
    });

    test('reads the version of an older server', () async {
      final adapter = FakeHttpAdapter(
        // Without `email` and `enable_signup`, which the schema requires.
        (_) => jsonResponse({'version': '2.6.15', 'hosted': false}),
      );

      final info = await repository(adapter).fetchServerInfo(serverUrl);

      expect(info.version, '2.6.15');
      expect(info.isSupported, isFalse);
    });

    test('throws IncompatibleServerFailure for a 404', () {
      final adapter = FakeHttpAdapter(
        (_) => htmlResponse('<h1>Not Found</h1>', status: 404),
      );

      expect(
        repository(adapter).fetchServerInfo(serverUrl),
        throwsA(isA<IncompatibleServerFailure>()),
      );
    });

    test('throws IncompatibleServerFailure for a page that is not Tandoor', () {
      final adapter = FakeHttpAdapter(
        (_) => htmlResponse('<html><body>Login</body></html>'),
      );

      expect(
        repository(adapter).fetchServerInfo(serverUrl),
        throwsA(isA<IncompatibleServerFailure>()),
      );
    });

    test('throws IncompatibleServerFailure for other JSON', () {
      final adapter = FakeHttpAdapter((_) => jsonResponse({'status': 'ok'}));

      expect(
        repository(adapter).fetchServerInfo(serverUrl),
        throwsA(isA<IncompatibleServerFailure>()),
      );
    });

    test('keeps server errors', () {
      final adapter = FakeHttpAdapter(
        (_) => htmlResponse('Bad Gateway', status: 502),
      );

      expect(
        repository(adapter).fetchServerInfo(serverUrl),
        throwsA(
          isA<ServerFailure>().having((f) => f.statusCode, 'statusCode', 502),
        ),
      );
    });
  });
}
