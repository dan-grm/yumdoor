import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandoor_api/tandoor_api.dart' as api;
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/data/api/tandoor_dio.dart';
import 'package:yumdoor/data/repositories/tandoor_food_repository.dart';
import 'package:yumdoor/data/repositories/tandoor_shopping_repository.dart';
import 'package:yumdoor/domain/models/calendar_day.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/models/ingredient.dart';
import 'package:yumdoor/domain/models/meal_plan.dart';
import 'package:yumdoor/domain/models/meal_type.dart';
import 'package:yumdoor/domain/models/recipe.dart';
import 'package:yumdoor/domain/models/recipe_step.dart';
import 'package:yumdoor/domain/models/shopping.dart';
import 'package:yumdoor/domain/models/unit.dart';
import 'package:yumdoor/domain/models/user_ref.dart';
import 'package:yumdoor/domain/services/shopping_edit.dart';

import '../../../fakes/fake_http_adapter.dart';
import '../../../fixtures/tandoor_fixtures.dart';

// The shopping and food repositories against canned responses. Behavior
// against a real Tandoor is in test/integration/shopping_repository_test.dart.
void main() {
  final serverUrl = Uri.parse('https://example.com/tandoor');

  (api.ApiApi, Dio) client(FakeHttpAdapter adapter) {
    final dio = createTandoorDio(serverUrl, token: 'tda_test')
      ..httpClientAdapter = adapter;
    return (api.TandoorApi(dio: dio, interceptors: const []).getApiApi(), dio);
  }

  TandoorShoppingRepository shopping(FakeHttpAdapter adapter) {
    final (apiClient, dio) = client(adapter);
    return TandoorShoppingRepository(apiClient, dio);
  }

  Map<String, Object?> entry(int id, {bool checked = false}) => {
    'id': id,
    'list_recipe': null,
    'shopping_lists': <Object?>[],
    'food': {
      'id': 100 + id,
      'name': 'Food $id',
      'plural_name': null,
      'supermarket_category': null,
      'shopping_lists': <Object?>[],
    },
    'unit': null,
    'amount': 1.0,
    'order': 0,
    'checked': checked,
    'ingredient': null,
    'list_recipe_data': null,
    'created_by': {'id': 1, 'username': 'anna', 'display_name': 'Anna'},
    'created_at': '2026-11-20T10:00:00+01:00',
    'updated_at': '2026-11-20T10:00:00+01:00',
    'completed_at': null,
    'delay_until': null,
  };

  const timestamp = '2026-11-20T09:30:00.250000+00:00';

  Map<String, Object?> page(
    List<Object?> results, {
    bool more = false,
    int? count,
    String timestamp = timestamp,
  }) => {
    'count': count ?? results.length,
    'next': more ? 'next' : null,
    'previous': null,
    'timestamp': timestamp,
    'results': results,
  };

  group('fetch', () {
    test('reads every page, oldest entries first', () async {
      final adapter = FakeHttpAdapter((request) {
        return jsonResponse(switch (request.uri.queryParameters['page']) {
          '1' => page([entry(1), entry(2)], more: true, count: 3),
          _ => page(
            [entry(3, checked: true)],
            count: 3,
            timestamp: '2026-11-20T09:30:05+00:00',
          ),
        });
      });

      final list = await shopping(adapter).fetch();

      expect([for (final e in list.entries) e.id], [1, 2, 3]);
      expect(list.entries.last.checked, isTrue);
      expect(list.truncated, isFalse);
      // The first page's time, a minute earlier.
      expect(list.syncedAt, DateTime.utc(2026, 11, 20, 9, 29, 0, 250));
      expect(list.syncedAt.isUtc, isTrue);
      expect(adapter.requests, hasLength(2));
      final query = adapter.requests.first.uri.queryParameters;
      expect(query['page_size'], '200');
      expect(query.containsKey('updated_after'), isFalse);
    });

    test('sends updatedAfter in UTC', () async {
      final adapter = FakeHttpAdapter((_) => jsonResponse(page([entry(1)])));
      final since = DateTime.utc(2026, 11, 20, 9, 30, 1, 5);

      await shopping(adapter).fetch(updatedAfter: since.toLocal());

      final uri = adapter.requests.single.uri;
      expect(uri.queryParameters['updated_after'], '2026-11-20T09:30:01.005Z');
      // A raw `+` would be read as a space, and Tandoor then ignores the
      // filter.
      expect(uri.query, isNot(contains('+')));
    });

    test('starts over when the list changes between pages', () async {
      var reads = 0;
      final adapter = FakeHttpAdapter((request) {
        if (request.uri.queryParameters['page'] == '1') {
          reads++;
          return jsonResponse(page([entry(1), entry(2)], more: true, count: 3));
        }
        // Entry 2 was deleted before the second read's page 2.
        return jsonResponse(
          reads == 1 ? page([entry(4)], count: 2) : page([entry(3)], count: 3),
        );
      });

      final list = await shopping(adapter).fetch();

      expect([for (final e in list.entries) e.id], [1, 2, 3]);
      expect(adapter.requests, hasLength(4));
    });

    test('keeps the last read of a list that keeps changing', () async {
      var reads = 0;
      final adapter = FakeHttpAdapter((request) {
        if (request.uri.queryParameters['page'] == '1') {
          reads++;
          return jsonResponse(page([entry(reads)], more: true, count: 9));
        }
        return jsonResponse(page([entry(10 + reads)], count: 8));
      });

      final list = await shopping(adapter).fetch();

      expect([for (final e in list.entries) e.id], [3, 13]);
      expect(adapter.requests, hasLength(6));
    });

    test('reports a list cut off at the server limit', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(page([entry(1)], count: maxShoppingEntries)),
      );

      expect((await shopping(adapter).fetch()).truncated, isTrue);
    });

    test('keeps updatedAfter after a truncated incremental read', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(page([entry(1)], count: maxShoppingEntries)),
      );
      final since = DateTime.utc(2026, 11, 20, 8);

      final changes = await shopping(adapter).fetch(updatedAfter: since);

      expect(changes.truncated, isTrue);
      expect(changes.syncedAt, since);
    });

    test('maps a response without timestamp to a ServerFailure', () {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(page([entry(1)])..remove('timestamp')),
      );

      expect(shopping(adapter).fetch(), throwsA(isA<ServerFailure>()));
    });

    test('maps an error to a failure', () {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse({'detail': 'Keine Berechtigung'}, status: 403),
      );

      expect(shopping(adapter).fetch(), throwsA(isA<UnauthorizedFailure>()));
    });
  });

  group('setChecked', () {
    const user = {'id': 7, 'username': 'anna', 'display_name': 'Anna'};

    /// Tandoor with the user's `shopping_add_onhand` set to [addOnHand].
    FakeHttpAdapter tandoor({bool addOnHand = false}) => FakeHttpAdapter((
      request,
    ) {
      final preference = {'user': user, 'shopping_add_onhand': addOnHand};
      return switch ((request.method, request.uri.path)) {
        ('GET', '/tandoor/api/user-preference/') => jsonResponse([preference]),
        ('PATCH', '/tandoor/api/user-preference/7/') => jsonResponse(
          preference,
        ),
        _ => jsonResponse({
          'ids': [3, 5],
          'checked': true,
          'shopping_lists_remove_all': false,
          'timestamp': '2026-11-20T09:30:00Z',
        }),
      };
    });

    test(
      'turns off that checking off changes the on-hand flags, once',
      () async {
        final adapter = tandoor(addOnHand: true);
        final repository = shopping(adapter);

        await repository.setChecked({3}, checked: true);
        await repository.setChecked({3}, checked: false);

        final [_, patch, _, _] = adapter.requests;
        expect(patch.method, 'PATCH');
        expect(jsonDecode(jsonEncode(patch.data)), {
          'shopping_add_onhand': false,
        });
      },
    );

    test('checks off although the preference is refused', () async {
      final adapter = FakeHttpAdapter(
        (request) => request.uri.path.contains('user-preference')
            ? jsonResponse({'detail': 'no'}, status: 403)
            : jsonResponse(<String, Object?>{}),
      );

      await shopping(adapter).setChecked({3}, checked: true);

      expect(adapter.requests.last.uri.path, endsWith('/bulk/'));
    });

    test('posts the ids and the state to the bulk endpoint', () async {
      final adapter = tandoor();
      final repository = shopping(adapter);

      await repository.setChecked({3, 5}, checked: true);
      await repository.setChecked({3}, checked: false);

      final [_, check, uncheck] = adapter.requests;
      expect(check.method, 'POST');
      expect(check.uri.path, '/tandoor/api/shopping-list-entry/bulk/');
      expect(jsonDecode(jsonEncode(check.data)), {
        'ids': [3, 5],
        'checked': true,
      });
      expect(jsonDecode(jsonEncode(uncheck.data)), {
        'ids': [3],
        'checked': false,
      });
    });

    test('sends nothing for no ids', () async {
      final adapter = FakeHttpAdapter((_) => throw StateError('no request'));

      await shopping(adapter).setChecked({}, checked: true);

      expect(adapter.requests, isEmpty);
    });

    test('maps an error to a failure', () {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse({'ids': 'Required'}, status: 400),
      );

      expect(
        shopping(adapter).setChecked({1}, checked: true),
        throwsA(isA<Failure>()),
      );
    });
  });

  /// Answers the requests of a meal plan's cleanup check: [entriesLeft]
  /// entries of the plan on the list, and its list recipes [listRecipes].
  ResponseBody? planCheck(
    RequestOptions request, {
    int entriesLeft = 0,
    List<int> listRecipes = const [],
  }) {
    if (request.method != 'GET') return null;
    if (request.uri.path.endsWith('/shopping-list-entry/')) {
      return jsonResponse(
        page([for (var i = 0; i < entriesLeft; i++) entry(90 + i)]),
      );
    }
    return jsonResponse(
      page([
        for (final id in listRecipes) {'id': id, 'servings': 4.0},
      ]),
    );
  }

  String describe(RequestOptions r) =>
      '${r.method} ${r.uri.path.replaceFirst('/tandoor/api', '')}'
      '${r.uri.queryParameters.containsKey('mealplan') ? '?mealplan=${r.uri.queryParameters['mealplan']}' : ''}';

  group('addRecipe', () {
    const gram = Unit(id: 10, name: 'g');
    const salad = Recipe(
      id: 7,
      name: 'Salat',
      servings: 2,
      steps: [
        RecipeStep(
          id: 1,
          ingredients: [
            Ingredient(
              id: 100,
              food: Food(id: 1, name: 'Tomate'),
              unit: gram,
              amount: 300,
            ),
            Ingredient(
              id: 101,
              food: Food(id: 2, name: 'Olivenöl', onHand: true),
              amount: 2,
            ),
            Ingredient(
              id: 102,
              food: Food(id: 3, name: 'Salz', ignoreShopping: true),
              noAmount: true,
            ),
            Ingredient(id: 103, food: Food(id: 4, name: 'Basilikum')),
          ],
        ),
      ],
    );

    // The recipe as the server has it, which is read before adding it.
    Map<String, Object?> onServer({int basil = 4}) => {
      ...tandoorFixture('recipe_karottensuppe.json')! as Map<String, Object?>,
      'id': 7,
      'steps': [
        {
          'id': 1,
          'ingredients': [
            for (final (id, food, unit) in [
              (100, 1, 10),
              (101, 2, null),
              (102, 3, null),
              (103, basil, null),
            ])
              {
                'id': id,
                'food': {'id': food, 'name': 'Food $food'},
                'unit': unit == null ? null : {'id': unit, 'name': 'g'},
                'amount': 1.0,
              },
          ],
        },
      ],
    };

    FakeHttpAdapter recipeAdapter(
      FutureOr<ResponseBody> Function(RequestOptions request) respond, {
      int basil = 4,
    }) => FakeHttpAdapter(
      (request) => request.method == 'GET'
          ? jsonResponse(onServer(basil: basil))
          : respond(request),
    );

    test('adds nothing if an ingredient has changed on the server', () async {
      final adapter = recipeAdapter(
        (_) => throw StateError('no write'),
        basil: 5,
      );

      await expectLater(
        shopping(adapter).addRecipe(salad, 3, mealPlanId: 9),
        throwsA(isA<ServerFailure>()),
      );
      expect(describe(adapter.requests.single), 'GET /recipe/7/');
      // Not chosen, so it doesn't matter.
      adapter.requests.clear();
      await expectLater(
        shopping(adapter).addRecipe(salad, 3, ingredientIds: {100}),
        throwsA(anything),
      );
      expect(adapter.requests.last.method, 'POST');
    });

    test('creates the recipe for the plan, then its entries', () async {
      final adapter = recipeAdapter((request) {
        if (request.uri.path.endsWith('/shopping-list-recipe/')) {
          return jsonResponse({'id': 42, 'servings': 3.0}, status: 201);
        }
        return jsonResponse(request.data);
      });

      final added = await shopping(adapter).addRecipe(salad, 3, mealPlanId: 9);

      expect(added.neededCount, 2);
      expect(added.onHandCount, 1);
      expect(
        [for (final r in adapter.requests) describe(r)],
        [
          'GET /recipe/7/',
          'POST /shopping-list-recipe/',
          'POST /shopping-list-recipe/42/bulk_create_entries/',
        ],
      );
      final [_, listRecipe, entries] = adapter.requests;
      expect(jsonDecode(jsonEncode(listRecipe.data)), {
        'recipe': 7,
        'servings': 3.0,
        'mealplan': 9,
      });
      expect(jsonDecode(jsonEncode(entries.data)), {
        'entries': [
          {'amount': 450.0, 'food_id': 1, 'unit_id': 10, 'ingredient_id': 100},
          {'amount': 0.0, 'food_id': 4, 'unit_id': null, 'ingredient_id': 103},
        ],
        'shopping_lists_ids': <Object?>[],
      });
    });

    test('scales to fractional servings and sends them', () async {
      final adapter = recipeAdapter((request) {
        if (request.uri.path.endsWith('/shopping-list-recipe/')) {
          return jsonResponse({'id': 42}, status: 201);
        }
        return jsonResponse(request.data);
      });

      await shopping(adapter).addRecipe(salad, 1.5);

      final [_, listRecipe, entries] = adapter.requests;
      expect(jsonDecode(jsonEncode(listRecipe.data))['servings'], 1.5);
      expect(
        (jsonDecode(jsonEncode(entries.data))['entries'] as List).first,
        containsPair('amount', 225.0),
      );
    });

    test('sends no meal plan without one, and 1 serving for 0', () async {
      final adapter = recipeAdapter(
        (_) => jsonResponse({'id': 42}, status: 201),
      );

      await shopping(adapter).addRecipe(salad, 0);

      expect(jsonDecode(jsonEncode(adapter.requests[1].data)), {
        'recipe': 7,
        'servings': 1.0,
      });
    });

    test('creates nothing when everything is on hand', () async {
      final adapter = recipeAdapter((_) => throw StateError('no request'));
      const onHand = Recipe(
        id: 8,
        name: 'Brot',
        steps: [
          RecipeStep(
            id: 1,
            ingredients: [
              Ingredient(
                id: 1,
                food: Food(id: 5, name: 'Mehl', onHand: true),
                amount: 500,
              ),
            ],
          ),
        ],
      );

      final added = await shopping(adapter).addRecipe(onHand, 2, mealPlanId: 9);

      expect(added.isEmpty, isTrue);
      expect(added.onHandCount, 1);
      expect(adapter.requests, isEmpty);
    });

    test('deletes the recipe again when its entries fail', () async {
      final adapter = recipeAdapter((request) {
        if (request.method == 'DELETE') return jsonResponse(null, status: 204);
        if (request.uri.path.endsWith('/bulk_create_entries/')) {
          return htmlResponse('<h1>Server Error (500)</h1>', status: 500);
        }
        return jsonResponse({'id': 42}, status: 201);
      });

      await expectLater(
        shopping(adapter).addRecipe(salad, 4, mealPlanId: 9),
        throwsA(isA<ServerFailure>()),
      );

      expect(
        describe(adapter.requests.last),
        'DELETE /shopping-list-recipe/42/',
      );
    });

    test('reports the original failure when the cleanup fails, too', () async {
      final adapter = recipeAdapter((request) {
        if (request.uri.path.endsWith('/shopping-list-recipe/')) {
          return jsonResponse({'id': 42}, status: 201);
        }
        throw DioException.connectionError(
          requestOptions: request,
          reason: 'offline',
        );
      });

      await expectLater(
        shopping(adapter).addRecipe(salad, 4),
        throwsA(isA<OfflineFailure>()),
      );
      expect(adapter.requests.last.method, 'DELETE');
    });

    test('a retry first deletes what a failed cleanup left', () async {
      final attempt = Object();
      var online = false;
      var id = 41;
      final adapter = recipeAdapter((request) {
        if (request.uri.path.endsWith('/shopping-list-recipe/')) {
          return jsonResponse({'id': ++id}, status: 201);
        }
        if (!online) {
          throw DioException.connectionError(
            requestOptions: request,
            reason: 'offline',
          );
        }
        // Deleted on another device by now.
        if (request.method == 'DELETE') {
          return jsonResponse({'detail': 'Not found.'}, status: 404);
        }
        return jsonResponse(request.data);
      });
      final repository = shopping(adapter);
      await expectLater(
        repository.addRecipe(salad, 4, attempt: attempt),
        throwsA(isA<OfflineFailure>()),
      );

      online = true;
      adapter.requests.clear();
      // Something else: what may have arrived stays.
      await repository.addRecipe(salad, 4, attempt: Object());
      expect(adapter.requests.map((r) => r.method), isNot(contains('DELETE')));

      adapter.requests.clear();
      await repository.addRecipe(
        salad,
        4,
        ingredientIds: {101},
        attempt: attempt,
      );
      await repository.addRecipe(salad, 4, attempt: attempt);

      expect(
        [for (final r in adapter.requests) describe(r)],
        [
          'DELETE /shopping-list-recipe/42/',
          'GET /recipe/7/',
          'POST /shopping-list-recipe/',
          'POST /shopping-list-recipe/44/bulk_create_entries/',
          'GET /recipe/7/',
          'POST /shopping-list-recipe/',
          'POST /shopping-list-recipe/45/bulk_create_entries/',
        ],
      );
      final entries = jsonDecode(jsonEncode(adapter.requests[3].data));
      expect((entries as Map)['entries'], hasLength(1));
    });

    test('creates no entries when the recipe fails', () async {
      final adapter = recipeAdapter(
        (_) => jsonResponse({'recipe': 'Invalid'}, status: 400),
      );

      await expectLater(
        shopping(adapter).addRecipe(salad, 4),
        throwsA(isA<ServerFailure>()),
      );
      expect(adapter.requests, hasLength(2));
    });
  });

  group('addItem', () {
    test('sends food and unit as plain ids', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(entry(5), status: 201),
      );

      final added = await shopping(adapter).addItem(105, 2, unitId: 3);

      expect(added.id, 5);
      expect(added.food.name, 'Food 5');
      expect(added.source, isNull);
      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.uri.path, '/tandoor/api/shopping-list-entry/');
      expect(jsonDecode(jsonEncode(request.data)), {
        'food': 105,
        'unit': 3,
        'amount': 2.0,
      });
    });

    test('keeps a note in a recipe on the list without a recipe', () async {
      final adapter = FakeHttpAdapter(
        (request) => jsonResponse(
          request.uri.path.contains('list-recipe') ? {'id': 9} : entry(5),
          status: 201,
        ),
      );

      await shopping(adapter).addItem(105, 1, note: 'groß');

      final [recipe, item] = adapter.requests;
      expect(recipe.data, {'name': 'groß', 'recipe': null, 'servings': 1.0});
      expect(item.data, {
        'food': 105,
        'unit': null,
        'amount': 1.0,
        'list_recipe': 9,
      });
    });

    test('sends a null unit without one', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(entry(5), status: 201),
      );

      await shopping(adapter).addItem(105, 0);

      expect(jsonDecode(jsonEncode(adapter.requests.single.data)), {
        'food': 105,
        'unit': null,
        'amount': 0.0,
      });
    });

    test('maps an unexpected response to a ServerFailure', () {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse({'id': 'x'}, status: 201),
      );

      expect(shopping(adapter).addItem(105, 1), throwsA(isA<ServerFailure>()));
    });
  });

  group('editEntries', () {
    const g = Unit(id: 5, name: 'g');

    ShoppingEntry domainEntry(int id) => ShoppingEntry(
      id: id,
      food: ShoppingFood(id: 100 + id, name: 'Food $id'),
      amount: 1,
      updatedAt: DateTime.utc(2026, 11, 20),
      createdBy: const UserRef(id: 1, name: 'Anna'),
    );

    /// Moves entry [id] to food 900, or changes what is given instead.
    ShoppingEntryEdit edit(int id, {int? foodId, Unit? unit, double? amount}) =>
        ShoppingEntryEdit(
          entry: domainEntry(id),
          foodId: foodId ?? (unit == null && amount == null ? 900 : 100 + id),
          unit: unit,
          amount: amount ?? 1,
        );

    Map<String, Object?> renamedEntry(int id, int foodId) => {
      ...entry(id),
      'food': {
        'id': foodId,
        'name': 'Bio-Karotten',
        'plural_name': null,
        'supermarket_category': null,
        'shopping_lists': <Object?>[],
      },
    };

    /// Tandoor for a move to food 900: [onHand] foods are on hand, the
    /// entries in [checked] are checked off, those in [gone] deleted, and
    /// moving the entries in [failing] there fails.
    FakeHttpAdapter tandoor({
      Set<int> onHand = const {},
      Set<int> checked = const {},
      Set<int> gone = const {},
      Set<int> failing = const {},
    }) => FakeHttpAdapter((request) {
      final path = request.uri.path;
      final id = int.parse(path.split('/')[4]);
      if (path.startsWith('/tandoor/api/food/')) {
        return jsonResponse({'id': id, 'food_onhand': onHand.contains(id)});
      }
      if (request.method == 'GET') {
        return gone.contains(id)
            ? jsonResponse({'detail': 'Not found.'}, status: 404)
            : jsonResponse(entry(id, checked: checked.contains(id)));
      }
      if (request.data case {'food': 900} when failing.contains(id)) {
        return jsonResponse({'detail': 'boom'}, status: 500);
      }
      return jsonResponse(renamedEntry(id, 900));
    });

    /// The requests [adapter] got, as `METHOD path body`.
    List<String> calls(FakeHttpAdapter adapter) => [
      for (final r in adapter.requests)
        '${r.method} ${r.uri.path.replaceFirst('/tandoor/api/', '')} '
                '${r.data == null ? '' : jsonEncode(r.data)}'
            .trimRight(),
    ];

    test('moves each entry to the food by id', () async {
      final adapter = tandoor();

      final edited = await shopping(adapter).editEntries([edit(1), edit(2)]);

      expect([for (final e in edited) (e.id, e.food.id)], [(1, 900), (2, 900)]);
      expect(calls(adapter), [
        // Each entry as it is now, and the on-hand flags of its food and the
        // new one, to set again what a move clears; checked goes along, or
        // Tandoor clears the food's on-hand flag.
        'GET shopping-list-entry/1/',
        'GET food/900/',
        'GET food/101/',
        'PATCH shopping-list-entry/1/ {"food":900,"checked":false}',
        'GET shopping-list-entry/2/',
        'GET food/102/',
        'PATCH shopping-list-entry/2/ {"food":900,"checked":false}',
      ]);
    });

    test('a new note moves the entry, keeping recipe and plan', () async {
      Map<String, Object?> listed(int listRecipe, String name) => {
        ...entry(1),
        'list_recipe': listRecipe,
        'list_recipe_data': {
          'id': listRecipe,
          'name': name,
          'recipe': 7,
          'recipe_data': null,
          'mealplan': 9,
          // Can't be mapped; the link stays all the same.
          'meal_plan_data': null,
          'servings': 4.0,
          'created_by': {'id': 1, 'username': 'anna', 'display_name': 'Anna'},
        },
      };
      final adapter = FakeHttpAdapter(
        (request) => jsonResponse(switch ((request.method, request.uri.path)) {
          ('POST', _) => {'id': 43},
          ('PATCH', _) => listed(43, 'reif'),
          (_, final path) when path.contains('/food/') => {
            'id': 101,
            'food_onhand': false,
          },
          _ => listed(42, ''),
        }),
      );

      final [edited] = await shopping(adapter).editEntries([
        ShoppingEntryEdit(
          entry: domainEntry(1),
          foodId: 101,
          unit: null,
          amount: 1,
          note: 'reif',
        ),
      ]);

      expect((edited.note, edited.source?.recipeId), ('reif', 7));
      expect(calls(adapter), [
        'GET shopping-list-entry/1/',
        'GET food/101/',
        'POST shopping-list-recipe/ '
            '{"name":"reif","recipe":7,"mealplan":9,"servings":4.0}',
        'PATCH shopping-list-entry/1/ {"list_recipe":43,"checked":false}',
      ]);
    });

    test('sends only the unit and amount that change', () async {
      final adapter = tandoor(onHand: {101});

      await shopping(adapter).editEntries([edit(1, unit: g, amount: 2.5)]);

      expect(calls(adapter), [
        'GET shopping-list-entry/1/',
        'GET food/101/',
        'PATCH shopping-list-entry/1/ {"unit":5,"amount":2.5,"checked":false}',
        // Any change of an open entry may clear it.
        'PATCH food/101/ {"food_onhand":true}',
      ]);
    });

    test('sends nothing for an entry that is so already', () async {
      final adapter = tandoor();

      final edited = await shopping(adapter)
          .editEntries([edit(1, foodId: 101)]);

      expect(edited.single.id, 1);
      expect(calls(adapter), ['GET shopping-list-entry/1/']);
    });

    test('leaves entries ticked off or deleted meanwhile alone', () async {
      final adapter = tandoor(checked: {1}, gone: {2}, onHand: {101});

      final edited = await shopping(adapter).editEntries([edit(1), edit(2)]);

      expect(edited, isEmpty);
      expect(calls(adapter).where((c) => c.startsWith('PATCH')), isEmpty);
    });

    test('sets an on-hand flag the move may have cleared', () async {
      final adapter = tandoor(onHand: {101});

      await shopping(adapter).editEntries([edit(1)]);

      expect(calls(adapter).last, 'PATCH food/101/ {"food_onhand":true}');
    });

    test(
      'changes the entries back when one fails, and keeps on-hand flags',
      () async {
        final adapter = tandoor(failing: {2}, onHand: {900});

        await expectLater(
          shopping(adapter).editEntries([edit(1), edit(2)]),
          throwsA(isA<ServerFailure>()),
        );

        expect(calls(adapter).where((c) => !c.startsWith('GET')), [
          'PATCH shopping-list-entry/1/ {"food":900,"checked":false}',
          'PATCH shopping-list-entry/2/ {"food":900,"checked":false}',
          // Also the one that failed: it may have gone through.
          'PATCH shopping-list-entry/1/ {"food":101,"checked":false}',
          'PATCH shopping-list-entry/2/ {"food":102,"checked":false}',
          'PATCH food/900/ {"food_onhand":true}',
        ]);
      },
    );
  });

  group('deleteEntries', () {
    final plan = MealPlan(
      id: 9,
      servings: 4,
      fromDay: CalendarDay(2026, 11, 23),
      toDay: CalendarDay(2026, 11, 23),
      mealType: const MealType(id: 1, name: 'Mittagessen'),
      onShoppingList: true,
      createdBy: 1,
    );

    ShoppingEntry domainEntry(int id, {MealPlan? mealPlan, int? listRecipe}) =>
        ShoppingEntry(
          id: id,
          food: ShoppingFood(id: 100 + id, name: 'Food $id'),
          amount: 1,
          updatedAt: DateTime.utc(2026, 11, 20),
          createdBy: const UserRef(id: 1, name: 'Anna'),
          source: listRecipe == null
              ? null
              : ShoppingEntrySource(
                  listRecipeId: listRecipe,
                  servings: 4,
                  mealPlan: mealPlan,
                ),
        );

    test('deletes each entry and ignores ones already gone', () async {
      final adapter = FakeHttpAdapter(
        (request) => request.uri.path.endsWith('/2/')
            ? jsonResponse({'detail': 'Not found.'}, status: 404)
            : jsonResponse(null, status: 204),
      );

      await shopping(adapter)
          .deleteEntries([domainEntry(1), domainEntry(2, listRecipe: 42)]);

      expect(
        [for (final r in adapter.requests) describe(r)],
        ['DELETE /shopping-list-entry/1/', 'DELETE /shopping-list-entry/2/'],
      );
    });

    test('deletes a few at a time and tries them all', () async {
      var running = 0;
      var most = 0;
      final adapter = FakeHttpAdapter((request) async {
        running++;
        most = running > most ? running : most;
        await Future<void>.delayed(Duration.zero);
        running--;
        return request.uri.path.endsWith('/3/')
            ? jsonResponse({'detail': 'Fehler'}, status: 500)
            : jsonResponse(null, status: 204);
      });

      await expectLater(
        shopping(adapter)
            .deleteEntries([for (var id = 1; id <= 10; id++) domainEntry(id)]),
        throwsA(isA<ServerFailure>()),
      );

      expect(adapter.requests, hasLength(10));
      expect(most, 4);
    });

    test('sends nothing for no entries', () async {
      final adapter = FakeHttpAdapter((_) => throw StateError('no request'));

      await shopping(adapter).deleteEntries(const []);

      expect(adapter.requests, isEmpty);
    });

    test('deletes the recipes of a plan with no entries left', () async {
      final adapter = FakeHttpAdapter(
        (request) =>
            planCheck(request, listRecipes: [42, 43]) ??
            jsonResponse(null, status: 204),
      );

      await shopping(adapter).deleteEntries([
        domainEntry(1, mealPlan: plan, listRecipe: 42),
        domainEntry(2, mealPlan: plan, listRecipe: 42),
      ]);

      expect(
        [for (final r in adapter.requests) describe(r)],
        [
          'DELETE /shopping-list-entry/1/',
          'DELETE /shopping-list-entry/2/',
          'GET /shopping-list-entry/?mealplan=9',
          'GET /shopping-list-recipe/?mealplan=9',
          'DELETE /shopping-list-recipe/42/',
          'DELETE /shopping-list-recipe/43/',
        ],
      );
    });

    test('skips the cleanup for a plan whose entries failed', () async {
      final adapter = FakeHttpAdapter(
        (request) => throw DioException.connectionError(
          requestOptions: request,
          reason: 'offline',
        ),
      );

      await expectLater(
        shopping(adapter)
            .deleteEntries([domainEntry(1, mealPlan: plan, listRecipe: 42)]),
        throwsA(isA<OfflineFailure>()),
      );
      expect(adapter.requests, hasLength(1));
    });

    test("keeps a meal plan's recipes with entries left", () async {
      final adapter = FakeHttpAdapter(
        (request) =>
            planCheck(request, entriesLeft: 1, listRecipes: [42]) ??
            jsonResponse(null, status: 204),
      );

      await shopping(adapter)
          .deleteEntries([domainEntry(1, mealPlan: plan, listRecipe: 42)]);

      expect([for (final r in adapter.requests) r.method], ['DELETE', 'GET']);
    });

    test('cleans up the other plans after a failed delete', () async {
      final adapter = FakeHttpAdapter(
        (request) =>
            planCheck(request, listRecipes: [42]) ??
            (request.uri.path.endsWith('/shopping-list-entry/5/')
                ? jsonResponse({'detail': 'Fehler'}, status: 500)
                : jsonResponse(null, status: 204)),
      );

      await expectLater(
        shopping(adapter).deleteEntries([
          domainEntry(1, mealPlan: plan, listRecipe: 42),
          domainEntry(5),
        ]),
        throwsA(isA<ServerFailure>()),
      );

      expect(
        describe(adapter.requests.last),
        'DELETE /shopping-list-recipe/42/',
      );
    });

    test('reports other errors as a ServerFailure', () {
      final adapter = FakeHttpAdapter((_) => throw StateError('closed'));

      expect(
        shopping(adapter).deleteEntries([domainEntry(1)]),
        throwsA(isA<ServerFailure>()),
      );
    });

    test('succeeds when the cleanup fails', () async {
      final adapter = FakeHttpAdapter(
        (request) => request.method == 'GET'
            ? jsonResponse({'detail': 'Fehler'}, status: 500)
            : jsonResponse(null, status: 204),
      );

      await shopping(adapter)
          .deleteEntries([domainEntry(1, mealPlan: plan, listRecipe: 42)]);

      expect(adapter.requests, hasLength(2));
    });

    test('maps an error to a failure', () {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse({'detail': 'Keine Berechtigung'}, status: 403),
      );

      expect(
        shopping(adapter).deleteEntries([domainEntry(1)]),
        throwsA(isA<UnauthorizedFailure>()),
      );
    });
  });

  group('supermarkets', () {
    test('reads every page', () async {
      Map<String, Object?> market(int id) => {
        'id': id,
        'name': 'Markt $id',
        'description': null,
        'shopping_lists': <Object?>[],
        'category_to_supermarket': [
          {
            'id': id,
            'category': {'id': 10 * id, 'name': 'Kategorie'},
            'supermarket': id,
            'order': 0,
          },
        ],
        'open_data_slug': null,
      };
      final adapter = FakeHttpAdapter((request) {
        return jsonResponse(switch (request.uri.queryParameters['page']) {
          '1' => page([market(1)], more: true),
          _ => page([market(2)]),
        });
      });

      final markets = await shopping(adapter).supermarkets();

      expect(markets, const [
        Supermarket(id: 1, name: 'Markt 1', categoryIds: [10]),
        Supermarket(id: 2, name: 'Markt 2', categoryIds: [20]),
      ]);
    });
  });

  group('categories', () {
    Map<String, Object?> category(int id, String name) => {
      'id': id,
      'name': name,
      'description': null,
      'open_data_slug': null,
    };

    test('reads every page and sorts by name', () async {
      final adapter = FakeHttpAdapter((request) {
        return jsonResponse(switch (request.uri.queryParameters['page']) {
          '1' => page([category(2, 'Zucker')], more: true),
          _ => page([category(1, 'kühlregal'), category(3, 'Öle')]),
        });
      });

      final categories = await shopping(adapter).categories();

      expect(categories, const [
        SupermarketCategory(id: 1, name: 'kühlregal'),
        SupermarketCategory(id: 3, name: 'Öle'),
        SupermarketCategory(id: 2, name: 'Zucker'),
      ]);
      expect(
        adapter.requests.first.uri.path,
        '/tandoor/api/supermarket-category/',
      );
    });

    test('creates one by its trimmed name', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse(category(9, 'Käsetheke'), status: 201),
      );

      final created = await shopping(adapter).createCategory(' Käsetheke ');

      expect(created, const SupermarketCategory(id: 9, name: 'Käsetheke'));
      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.uri.path, '/tandoor/api/supermarket-category/');
      expect(jsonDecode(jsonEncode(request.data)), {'name': 'Käsetheke'});
    });

    test('a blank name is an ArgumentError, nothing is sent', () {
      final adapter = FakeHttpAdapter((_) => throw StateError('no request'));

      expect(
        shopping(adapter).createCategory('  '),
        throwsA(isA<ArgumentError>()),
      );
      expect(adapter.requests, isEmpty);
    });

    test("sets a food's category by id only, and clears it", () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse({'id': 7, 'name': 'Olivenöl'}),
      );

      await shopping(adapter).setFoodCategory(
        7,
        const SupermarketCategory(id: 3, name: 'Gewürze & Öle'),
      );
      await shopping(adapter).setFoodCategory(7, null);

      final [set, clear] = adapter.requests;
      expect(set.method, 'PATCH');
      expect(set.uri.path, '/tandoor/api/food/7/');
      expect(jsonDecode(jsonEncode(set.data)), {
        'supermarket_category': {'id': 3},
      });
      expect(jsonDecode(jsonEncode(clear.data)), {
        'supermarket_category': null,
      });
    });

    test('an unknown food is a NotFoundFailure', () {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse({'detail': 'Not found.'}, status: 404),
      );

      expect(
        shopping(adapter).setFoodCategory(7, null),
        throwsA(isA<NotFoundFailure>()),
      );
    });
  });

  group('FoodRepository.setOnHand', () {
    TandoorFoodRepository foods(FakeHttpAdapter adapter) {
      final (apiClient, dio) = client(adapter);
      return TandoorFoodRepository(apiClient, dio);
    }

    test('patches only food_onhand', () async {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse({
          'id': 7,
          'name': 'Milch',
          'food_onhand': true,
          'ignore_shopping': false,
        }),
      );

      final food = await foods(adapter).setOnHand(7, onHand: true);

      expect(food.onHand, isTrue);
      final request = adapter.requests.single;
      expect(request.method, 'PATCH');
      expect(request.uri.path, '/tandoor/api/food/7/');
      expect(jsonDecode(jsonEncode(request.data)), {'food_onhand': true});
    });

    test('fails with NotFoundFailure for an unknown food', () {
      final adapter = FakeHttpAdapter(
        (_) => jsonResponse({'detail': 'Not found.'}, status: 404),
      );

      expect(
        foods(adapter).setOnHand(7, onHand: false),
        throwsA(isA<NotFoundFailure>()),
      );
    });
  });
}
