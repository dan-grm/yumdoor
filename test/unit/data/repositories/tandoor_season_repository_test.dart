import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandoor_api/tandoor_api.dart' as api;
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/data/api/tandoor_dio.dart';
import 'package:yumdoor/data/repositories/tandoor_saved_filter_repository.dart';
import 'package:yumdoor/data/repositories/tandoor_season_repository.dart';
import 'package:yumdoor/domain/models/season_settings.dart';

import '../../../fakes/fake_http_adapter.dart';

// Season settings against a small stand-in for `/api/custom-filter/`.
// Against a real Tandoor: test/integration/season_repository_test.dart.
void main() {
  late List<Map<String, Object?>> stored;
  // Saved by another device just before a create.
  Map<String, Object?>? faster;

  final settings = const SeasonSettings().add(
    4,
    SeasonItemKind.food,
    1,
    name: 'Bärlauch',
  );

  Map<String, Object?> filter(
    int id,
    String name,
    Object search, {
    int by = 2,
  }) => {
    'id': id,
    'name': name,
    'search': jsonEncode(search),
    'shared': <Object>[],
    'created_by': by,
  };

  api.ApiApi client() => api.TandoorApi(
    dio: createTandoorDio(Uri.parse('https://example.com'), token: 'tda_test')
      ..httpClientAdapter = FakeHttpAdapter((request) {
        final path = request.uri.path;
        if (path == '/api/user-preference/') {
          return jsonResponse([
            {
              'user': {'id': 2, 'username': 'anna', 'display_name': 'Anna '},
            },
          ]);
        }
        Map<String, Object?> body() => switch (request.data) {
          final String data => jsonDecode(data) as Map<String, Object?>,
          final data => data! as Map<String, Object?>,
        };
        switch (request.method) {
          case 'GET':
            return jsonResponse({
              'count': stored.length,
              'next': null,
              'previous': null,
              'results': stored,
            });
          case 'PATCH':
            final id = int.parse(path.split('/')[3]);
            final it = stored.singleWhere((f) => f['id'] == id);
            it.addAll(body());
            return jsonResponse(it);
          case 'POST':
            if (faster case final other?) {
              stored.add(other);
              faster = null;
            }
            final data = body();
            if (stored.any((f) => f['name'] == data['name'])) {
              return ResponseBody.fromString('IntegrityError', 500);
            }
            final created = {
              ...filter(stored.length + 10, '${data['name']}', ''),
              'search': data['search'],
            };
            stored.add(created);
            return jsonResponse(created, status: 201);
        }
        return jsonResponse({}, status: 404);
      }),
    interceptors: const [],
  ).getApiApi();

  setUp(() {
    stored = [];
    faster = null;
  });

  test('loads nothing before the first save', () async {
    stored = [
      filter(1, 'Schnell', {'query': 'x'}),
      filter(2, 'von Ben', {'yumdoor_season': settings.toJson()}, by: 3),
    ];
    expect(await TandoorSeasonRepository(client()).load(), isNull);
  });

  test('creates one saved search, then updates it', () async {
    final repository = TandoorSeasonRepository(client());
    await repository.save(settings);
    expect(stored.single['name'], 'Yumdoor Saison #2');
    expect(await repository.load(), settings);

    await repository.save(const SeasonSettings());
    expect(stored, hasLength(1));
    expect((await repository.load())!.isEmpty, isTrue);
  });

  test('it is not among the saved searches', () async {
    stored = [
      filter(1, 'Schnell', {'query': 'x'}),
    ];
    await TandoorSeasonRepository(client()).save(settings);
    final filters = await TandoorSavedFilterRepository(client()).savedFilters();
    expect([for (final f in filters) f.name], ['Schnell']);
  });

  test('leaves a search saved over it in Tandoor alone', () async {
    stored = [
      filter(1, 'Yumdoor Saison #2', {'query': 'Suppe'}),
    ];
    final repository = TandoorSeasonRepository(client());
    await repository.save(settings);
    expect(stored.first['search'], '{"query":"Suppe"}');
    expect(stored.last['name'], 'Yumdoor Saison #2 (2)');
    expect(await repository.load(), settings);
  });

  test('updates the one another device created meanwhile', () async {
    faster = filter(5, 'Yumdoor Saison #2', {
      'yumdoor_season': <String, Object>{},
    });
    final repository = TandoorSeasonRepository(client());
    await repository.save(settings);
    expect(stored, hasLength(1));
    expect(await repository.load(), settings);
  });

  test('says so if it cannot be created', () async {
    faster = filter(5, 'Yumdoor Saison #2', {'query': 'x'}, by: 3);
    await expectLater(
      TandoorSeasonRepository(client()).save(settings),
      throwsA(isA<ServerFailure>()),
    );
  });
}
