import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandoor_api/tandoor_api.dart' as api;
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/data/api/tandoor_dio.dart';
import 'package:yumdoor/data/mappers/book_mapper.dart';
import 'package:yumdoor/data/repositories/tandoor_book_repository.dart';
import 'package:yumdoor/domain/models/recipe_book.dart';
import 'package:yumdoor/domain/models/recipe_query.dart';
import 'package:yumdoor/domain/models/recipe_summary.dart';
import 'package:yumdoor/domain/models/result_page.dart';
import 'package:yumdoor/domain/models/saved_filter.dart';
import 'package:yumdoor/domain/models/user_ref.dart';

import '../../../fakes/fake_http_adapter.dart';
import '../../../fixtures/tandoor_fixtures.dart';

// Recipe books against canned responses. Behavior against a real Tandoor is
// in test/integration/book_repository_test.dart.
/// Tandoor's 400 for a `filter_id` that doesn't exist (any more).
const savedSearchGone = {
  'filter_id': ['Invalid pk "999" - object does not exist.'],
};

void main() {
  final serverUrl = Uri.parse('https://example.com/tandoor');

  // Recorded as Anna (26).
  const annaId = 26;
  final fixture =
      (tandoorFixture('recipe_book_list.json')! as Map)['results']
          as List<Object?>;
  Map<String, dynamic> bookJson(int index) =>
      fixture[index]! as Map<String, dynamic>;

  RecipeBook domainBook(int index) => api.standardSerializers
      .deserializeWith(api.RecipeBook.serializer, bookJson(index))!
      .toDomain(userId: annaId);

  Map<String, Object?> page(List<Object?> results, {bool more = false}) => {
    'count': results.length,
    'next': more ? '$serverUrl/api/next/' : null,
    'previous': null,
    'results': results,
  };

  /// The recipe searches the repository made.
  final searches = <({RecipeQuery query, int page, int pageSize})>[];
  var searchResults = const <RecipeSummary>[];
  setUp(() {
    searches.clear();
    searchResults = const [];
  });

  /// Answers the current user's preferences itself; everything else from
  /// [respond].
  (TandoorBookRepository, FakeHttpAdapter) repository(
    ResponseBody Function(RequestOptions request) respond,
  ) {
    final adapter = FakeHttpAdapter(
      (request) => request.uri.path.endsWith('/api/user-preference/')
          ? jsonResponse([
              {
                'user': {'id': annaId, 'username': 'anna'},
              },
            ])
          : respond(request),
    );
    final dio = createTandoorDio(serverUrl, token: 'tda_test')
      ..httpClientAdapter = adapter;
    final client = api.TandoorApi(dio: dio, interceptors: const []).getApiApi();
    return (
      TandoorBookRepository(
        client,
        dio,
        searchRecipes: (query, {page = 1, pageSize = 25, cancel}) async {
          searches.add((query: query, page: page, pageSize: pageSize));
          final found = searchResults;
          return ResultPage(
            items: found,
            totalCount: found.length,
            hasMore: false,
          );
        },
      ),
      adapter,
    );
  }

  List<RequestOptions> apiRequests(FakeHttpAdapter adapter) => [
    for (final request in adapter.requests)
      if (!request.uri.path.endsWith('/api/user-preference/')) request,
  ];

  Object? body(RequestOptions request) => switch (request.data) {
    final String json => jsonDecode(json),
    final data => data,
  };

  test('reads every page of books', () async {
    final (books, adapter) = repository(
      (request) => jsonResponse(
        request.uri.queryParameters['page'] == '1'
            ? page([bookJson(0), bookJson(1)], more: true)
            : page([bookJson(2)]),
      ),
    );

    final result = (await books.books()).books;

    expect(
      [for (final book in result) book.name],
      ['Unsere Lieblingsrezepte', "Ben's baking", 'Schnelle Küche'],
    );
    expect([for (final book in result) book.own], [true, false, true]);
    expect(
      [for (final r in apiRequests(adapter)) r.uri.queryParameters['page']],
      ['1', '2'],
    );
  });

  group('create', () {
    test('creates a plain book', () async {
      final (books, adapter) = repository(
        (_) => jsonResponse(bookJson(0), status: 201),
      );

      final book = await books.create(
        name: ' Unsere Lieblingsrezepte ',
        description: 'Was bei uns immer wieder auf den Tisch kommt.',
        sharedWith: const [UserRef(id: 27, name: 'Ben')],
      );

      final request = apiRequests(adapter).single;
      expect(request.method, 'POST');
      expect(request.uri.path, '/tandoor/api/recipe-book/');
      expect(body(request), {
        'name': 'Unsere Lieblingsrezepte',
        'description': 'Was bei uns immer wieder auf den Tisch kommt.',
        'shared': [
          {'id': 27},
        ],
      });
      expect(book.id, 112);
    });

    test('creates nothing if the user is unknown', () async {
      final adapter = FakeHttpAdapter(
        (request) => request.method == 'GET'
            ? jsonResponse({'detail': 'x'}, status: 500)
            : jsonResponse(bookJson(0), status: 201),
      );
      final dio = createTandoorDio(serverUrl, token: 'tda_test')
        ..httpClientAdapter = adapter;
      final books = TandoorBookRepository(
        api.TandoorApi(dio: dio, interceptors: const []).getApiApi(),
        dio,
        searchRecipes: (query, {page = 1, pageSize = 25, cancel}) async =>
            const ResultPage(items: [], totalCount: 0, hasMore: false),
      );

      await expectLater(
        books.create(name: 'Neu'),
        throwsA(isA<ServerFailure>()),
      );
      expect([for (final r in adapter.requests) r.method], ['GET']);
    });

    test('sends a saved search by its id', () async {
      final (books, adapter) = repository(
        (_) => jsonResponse(bookJson(2), status: 201),
      );

      final book = await books.create(
        name: 'Schnelle Küche',
        savedSearch: const SavedFilter(id: 151, name: 'Schnell & vegetarisch'),
      );

      final request = apiRequests(adapter).single;
      expect(request.method, 'POST');
      expect((body(request)! as Map)['filter_id'], 151);
      expect(book.savedSearch?.id, 151);
    });

    test('creates a plain book if the saved search is gone', () async {
      final (books, adapter) = repository(
        (request) => (body(request)! as Map).containsKey('filter_id')
            ? jsonResponse(savedSearchGone, status: 400)
            : jsonResponse({...bookJson(2), 'filter': null}, status: 201),
      );

      final book = await books.create(
        name: 'Schnelle Küche',
        savedSearch: const SavedFilter(id: 999, name: 'x'),
      );

      expect(book.isDynamic, isFalse);
      expect(
        [for (final r in apiRequests(adapter)) r.method],
        ['POST', 'POST'],
      );
    });

    test('reports any other error without trying again', () async {
      final (books, adapter) = repository(
        (_) => jsonResponse({
          'name': ['x'],
        }, status: 400),
      );

      await expectLater(
        books.create(
          name: 'Schnelle Küche',
          savedSearch: const SavedFilter(id: 151, name: 'x'),
        ),
        throwsA(isA<ServerFailure>()),
      );
      expect(apiRequests(adapter), hasLength(1));
    });

    test('refuses a blank name', () {
      final (books, _) = repository((_) => throw StateError('no request'));

      expect(() => books.create(name: '  '), throwsArgumentError);
    });
  });

  test('update writes name, description, sharing and saved search', () async {
    final (books, adapter) = repository((_) => jsonResponse(bookJson(0)));
    final book = domainBook(0);

    await books.update(
      book.copyWith(
        name: 'Lieblinge',
        description: '',
        sharedWith: const [],
        savedSearch: const SavedFilter(id: 5, name: 'x'),
      ),
    );
    await books.update(book.copyWith(savedSearch: null));

    final [first, second] = apiRequests(adapter);
    expect(first.method, 'PATCH');
    expect(first.uri.path, '/tandoor/api/recipe-book/112/');
    expect(body(first), {
      'name': 'Lieblinge',
      'description': '',
      'shared': <Object>[],
      'filter_id': 5,
    });
    expect((body(second)! as Map)['filter_id'], isNull);
    expect((body(second)! as Map).containsKey('filter_id'), isTrue);
  });

  test('update leaves out a saved search deleted meanwhile', () async {
    final (books, adapter) = repository(
      (request) => (body(request)! as Map).containsKey('filter_id')
          ? jsonResponse(savedSearchGone, status: 400)
          : jsonResponse({...bookJson(2), 'filter': null}),
    );

    final saved = await books.update(domainBook(2).copyWith(name: 'Neu'));

    final [first, second] = apiRequests(adapter);
    expect((body(first)! as Map)['filter_id'], 151);
    expect((body(second)! as Map).containsKey('filter_id'), isFalse);
    expect((body(second)! as Map)['name'], 'Neu');
    expect(saved.isDynamic, isFalse);
  });

  group('entries', () {
    test('adds a recipe', () async {
      final (books, adapter) = repository(
        (_) => jsonResponse({'id': 1, 'book': 112, 'recipe': 7}, status: 201),
      );

      await books.add(domainBook(0), 7);

      final request = apiRequests(adapter).single;
      expect(request.uri.path, '/tandoor/api/recipe-book-entry/');
      expect(body(request), {'book': 112, 'recipe': 7});
    });

    test('adding a recipe that is in the book already is no error', () async {
      final entries = tandoorFixture('recipe_book_entry_list.json');
      final (books, adapter) = repository(
        (request) => request.method == 'POST'
            ? jsonResponse({
                'non_field_errors': [
                  'The fields recipe, book must make a unique set.',
                ],
              }, status: 400)
            : jsonResponse(entries),
      );

      await books.add(domainBook(0), 370);

      final check = apiRequests(adapter).last;
      expect(check.uri.queryParameters, containsPair('book', '112'));
      expect(check.uri.queryParameters, containsPair('recipe', '370'));
    });

    test('another 400 on add is a failure', () async {
      final (books, _) = repository(
        (request) => request.method == 'POST'
            ? jsonResponse({'recipe': 'invalid'}, status: 400)
            : jsonResponse(page([])),
      );

      await expectLater(
        books.add(domainBook(0), 1),
        throwsA(isA<ServerFailure>()),
      );
    });

    test('removes a recipe by its entry', () async {
      final entry =
          (tandoorFixture('recipe_book_entry_list.json')! as Map)['results'][0];
      final (books, adapter) = repository(
        (request) => request.method == 'GET'
            ? jsonResponse(page([entry]))
            : ResponseBody.fromString('', 204),
      );

      await books.remove(domainBook(0), 370);

      final [list, delete] = apiRequests(adapter);
      expect(list.uri.queryParameters, containsPair('book', '112'));
      expect(list.uri.queryParameters, containsPair('recipe', '370'));
      expect(delete.method, 'DELETE');
      expect(delete.uri.path, '/tandoor/api/recipe-book-entry/184/');
    });

    test('an entry removed meanwhile is no error', () async {
      final entry =
          (tandoorFixture('recipe_book_entry_list.json')! as Map)['results'][0];
      final (books, _) = repository(
        (request) => request.method == 'GET'
            ? jsonResponse(page([entry]))
            : jsonResponse({'detail': 'Not found.'}, status: 404),
      );

      await books.remove(domainBook(0), 370);
    });

    test('removing a recipe that is not in the book is no error', () async {
      final (books, adapter) = repository((_) => jsonResponse(page([])));

      await books.remove(domainBook(0), 1);

      expect(apiRequests(adapter).single.method, 'GET');
    });

    test('lists the books a recipe is in', () async {
      final (books, adapter) = repository(
        (request) => jsonResponse(
          request.uri.path.contains('/recipe-book/')
              ? page([bookJson(0), bookJson(1), bookJson(2)])
              : tandoorFixture('recipe_book_entry_list.json'),
        ),
      );

      final result = (await books.booksContaining(370)).books;

      // No open book, so the recipe isn't needed.
      final [entries, _] = apiRequests(adapter);
      expect(entries.uri.queryParameters, containsPair('recipe', '370'));
      expect(
        [for (final book in result) book.name],
        ['Unsere Lieblingsrezepte', "Ben's baking"],
      );
      expect([for (final book in result) book.own], [true, false]);
    });
  });

  group('an open book', () {
    const keyword = {'id': 77, 'name': '📖 Lieblinge #112', 'label': ''};
    const filter = {
      'id': 55,
      'name': '📖 Lieblinge #112',
      'search': '{"keywords_and": [77], "version": "2"}',
      'shared': <Object>[],
      'created_by': annaId,
    };
    final openJson = {...bookJson(0), 'name': 'Lieblinge', 'filter': filter};
    final open = api.standardSerializers
        .deserializeWith(api.RecipeBook.serializer, openJson)!
        .toDomain(userId: annaId);

    /// Method and path (without the server's) of each request.
    List<String> calls(FakeHttpAdapter adapter) => [
      for (final r in apiRequests(adapter))
        '${r.method} ${r.uri.path.replaceFirst('/tandoor/api/', '')}',
    ];

    ResponseBody answer(RequestOptions request) {
      final path = request.uri.path;
      if (request.method == 'DELETE') return ResponseBody.fromString('', 204);
      if (path.contains('/keyword/')) return jsonResponse(keyword);
      if (path.contains('/custom-filter/')) {
        return jsonResponse(request.method == 'GET' ? page(const []) : filter);
      }
      if (path.contains('/recipe-book-entry/')) {
        return jsonResponse(
          request.method == 'GET'
              ? page(const [])
              : {'id': 1, 'book': 112, 'recipe': 7},
        );
      }
      if (path.contains('/recipe-book/')) {
        return jsonResponse(
          (body(request)! as Map)['filter_id'] == null
              ? {...openJson, 'filter': null}
              : openJson,
        );
      }
      return jsonResponse(const <String, Object?>{});
    }

    test('gets a keyword and a saved search for it', () async {
      final (books, adapter) = repository(answer);

      final result = await books.setOpen(
        open.copyWith(savedSearch: null),
        true,
      );

      expect(result.openKeywordId, 77);
      expect(calls(adapter), [
        'POST keyword/',
        'GET custom-filter/',
        'POST custom-filter/',
        'PATCH recipe-book/112/',
      ]);
      final [created, _, search, patch] = apiRequests(adapter);
      expect((body(created)! as Map)['name'], '📖 Lieblinge #112');
      expect((body(search)! as Map)['name'], '📖 Lieblinge #112');
      expect(
        jsonDecode((body(search)! as Map)['search'] as String),
        containsPair('keywords_and', [77]),
      );
      expect(body(patch), {'filter_id': 55});
    });

    test('uses the saved search an earlier try left', () async {
      final (books, adapter) = repository(
        (request) =>
            request.method == 'GET' &&
                request.uri.path.contains('/custom-filter/')
            ? jsonResponse(page(const [filter]))
            : answer(request),
      );

      await books.setOpen(open.copyWith(savedSearch: null), true);

      expect(calls(adapter), contains('PATCH custom-filter/55/'));
      expect(calls(adapter), isNot(contains('POST custom-filter/')));
    });

    test('keeps its recipes as entries when it is closed', () async {
      searchResults = const [
        RecipeSummary(id: 7, name: 'A'),
        RecipeSummary(id: 8, name: 'B'),
      ];
      final (books, adapter) = repository(answer);

      final result = await books.setOpen(open, false);

      expect(result.isDynamic, isFalse);
      expect(searches.single.query, const RecipeQuery(keywordIds: {77}));
      // The keyword goes only once every recipe is an entry.
      expect(calls(adapter), [
        'POST recipe-book-entry/',
        'POST recipe-book-entry/',
        'DELETE keyword/77/',
        'PATCH recipe-book/112/',
        'DELETE custom-filter/55/',
      ]);
    });

    test('loses nothing if closing fails part way', () async {
      searchResults = const [RecipeSummary(id: 7, name: 'A')];
      final (books, adapter) = repository(
        (request) => request.uri.path.contains('/recipe-book-entry/')
            ? jsonResponse(const <String, Object?>{}, status: 500)
            : answer(request),
      );

      await expectLater(
        books.setOpen(open, false),
        throwsA(isA<ServerFailure>()),
      );
      expect(calls(adapter), ['POST recipe-book-entry/']);
    });

    test('recipes are added and removed by keyword', () async {
      final (books, adapter) = repository(answer);

      await books.add(open.copyWith(own: false), 7);
      await books.remove(open.copyWith(own: false), 7);

      expect(calls(adapter), [
        'GET keyword/77/',
        'PUT recipe/batch_update/',
        'GET recipe-book-entry/',
        'PUT recipe/batch_update/',
      ]);
      final requests = apiRequests(adapter);
      expect(body(requests[1]), {
        'recipes': [7],
        'keywords_add': [77],
      });
      expect(body(requests[3]), {
        'recipes': [7],
        'keywords_remove': [77],
      });
    });

    test('adding fails if it was closed meanwhile', () async {
      final (books, _) = repository(
        (request) => request.uri.path.contains('/keyword/')
            ? jsonResponse(const {'detail': 'Not found.'}, status: 404)
            : answer(request),
      );

      await expectLater(books.add(open, 7), throwsA(isA<NotFoundFailure>()));
    });

    test('is found by the keyword of the recipe', () async {
      final recipe = tandoorFixture('recipe_apfelkuchen.json')! as Map;
      final (books, _) = repository((request) {
        final path = request.uri.path;
        if (path.contains('/recipe-book-entry/')) return answer(request);
        if (path.contains('/recipe-book/')) {
          return jsonResponse(page([openJson, bookJson(1)]));
        }
        return jsonResponse({
          ...recipe,
          'keywords': [keyword],
        });
      });

      final found = await books.booksContaining(7);

      expect(found.books, [open]);
    });

    test('takes its keyword along when it is renamed or deleted', () async {
      final (books, adapter) = repository(
        (request) =>
            request.uri.path.contains('/recipe-book/112/') &&
                request.method == 'PATCH'
            ? jsonResponse({...openJson, 'name': 'Neu'})
            : answer(request),
      );

      await books.update(open.copyWith(name: 'Neu'));
      await books.delete(open);

      expect(calls(adapter), [
        'PATCH recipe-book/112/',
        'PATCH keyword/77/',
        'PATCH custom-filter/55/',
        'DELETE recipe-book/112/',
        'DELETE keyword/77/',
        'DELETE custom-filter/55/',
      ]);
      expect((body(apiRequests(adapter)[1])! as Map)['name'], '📖 Neu #112');
    });
  });

  test('lists the recipes added to a book, a page at a time', () async {
    final (books, adapter) = repository(
      (_) => jsonResponse(tandoorFixture('recipe_book_entry_list.json')),
    );

    final result = await books.addedRecipes(112, page: 2, pageSize: 10);

    expect(apiRequests(adapter).single.uri.queryParameters, {
      'book': '112',
      'page': '2',
      'page_size': '10',
    });
    expect(
      [for (final recipe in result.items) recipe.name],
      ['Carrot Cake', 'Carrot Cake'],
    );
    expect(result.totalCount, 2);
    expect(result.hasMore, isFalse);
  });

  test("finds a dynamic book's recipes with its saved search", () async {
    final (books, adapter) = repository((_) => jsonResponse(null));

    await books.foundRecipes(112, page: 3, pageSize: 10);

    expect(searches.single, (
      query: const RecipeQuery(savedSearchOfBook: 112),
      page: 3,
      pageSize: 10,
    ));
    expect(apiRequests(adapter), isEmpty);
  });

  group('recipeCount', () {
    test('counts the entries of a plain book', () async {
      final (books, adapter) = repository(
        (_) => jsonResponse({...page([]), 'count': 6}),
      );
      final book = domainBook(0);

      expect((await books.recipeCount(book)).count, 6);

      final request = apiRequests(adapter).single;
      expect(request.uri.path, '/tandoor/api/recipe/');
      expect(request.uri.queryParameters, containsPair('books_or', '112'));
      expect(request.uri.queryParameters, containsPair('page_size', '1'));
    });

    test('adds what the saved search finds, each recipe once', () async {
      final dynamicBook = {
        ...bookJson(2),
        'filter': {
          ...bookJson(2)['filter'] as Map<String, dynamic>,
          'search': jsonEncode({
            'keywords_and': [294, 301],
            'books_and': [9],
            'sort_order': 'name',
            'version': '2',
          }),
        },
      };
      final (books, adapter) = repository((request) {
        if (request.uri.path.endsWith('/api/recipe-book/114/')) {
          return jsonResponse(dynamicBook);
        }
        if (request.uri.path.endsWith('/api/recipe-book/')) {
          return jsonResponse(page([dynamicBook]));
        }
        final query = request.uri.queryParametersAll;
        final count = switch (query) {
          {'books_or': ['114']} => 2,
          {'books_and': final books} when books.contains('114') => 1,
          _ => 3,
        };
        return jsonResponse({...page([]), 'count': count});
      });
      final book = (await books.books()).books.single;
      adapter.requests.clear();

      expect((await books.recipeCount(book)).count, 2 + 3 - 1);

      final searches = [
        for (final request in apiRequests(adapter))
          if (request.uri.path.endsWith('/api/recipe/'))
            request.uri.queryParametersAll,
      ];
      expect(searches, hasLength(3));
      for (final query in searches) {
        expect(query['page_size'], ['1']);
        expect(query.containsKey('filter'), isFalse);
        expect(query.containsKey('sort_order'), isFalse);
      }
      expect(searches[1]['keywords_and'], ['294', '301']);
      expect(searches[1]['books_and'], ['9']);
      expect(searches[2]['keywords_and'], ['294', '301']);
      expect(searches[2]['books_and'], unorderedEquals(['114', '9']));
    });

    test('counts only the entries when the saved search is gone', () async {
      final (books, adapter) = repository((request) {
        if (request.uri.path.endsWith('/api/recipe-book/114/')) {
          return jsonResponse({...bookJson(2), 'filter': null});
        }
        if (request.uri.path.endsWith('/api/recipe-book/')) {
          return jsonResponse(page([bookJson(2)]));
        }
        return jsonResponse({...page([]), 'count': 2});
      });
      final book = (await books.books()).books.single;

      expect((await books.recipeCount(book)).count, 2);
      expect([
        for (final r in apiRequests(adapter))
          if (r.uri.path.endsWith('/api/recipe/')) r,
      ], hasLength(1));
    });
  });

  test('counting a dynamic book offline fails once', () async {
    final (books, _) = repository(
      (request) => throw DioException.connectionError(
        requestOptions: request,
        reason: 'offline',
      ),
    );

    await expectLater(
      books.recipeCount(domainBook(2)),
      throwsA(isA<OfflineFailure>()),
    );
  });

  test('maps a 403 of someone it is shared with to a failure', () async {
    final (books, _) = repository(
      (_) => jsonResponse({'detail': 'nope'}, status: 403),
    );

    await expectLater(
      books.delete(domainBook(0)),
      throwsA(isA<UnauthorizedFailure>()),
    );
  });
}
