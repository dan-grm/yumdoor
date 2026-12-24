@Tags(['integration'])
library;

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandoor_api/tandoor_api.dart' as api;
import 'package:yumdoor/data/api/tandoor_dio.dart';
import 'package:yumdoor/data/repositories/tandoor_food_repository.dart';
import 'package:yumdoor/data/repositories/tandoor_keyword_repository.dart';
import 'package:yumdoor/data/repositories/tandoor_unit_repository.dart';
import 'package:yumdoor/domain/services/recipe_importer.dart';

import 'seeded_tandoor.dart';

/// Importing JSON-LD against the seeded foods. It only reads: any other
/// request fails the test.
void main() {
  final tandoor = SeededTandoor.load();
  final tag = 'Yumdoor-Test ${DateTime.now().microsecondsSinceEpoch}';
  late Dio dio;
  late RecipeImporter importer;

  setUpAll(() {
    dio = createTandoorDio(tandoor.baseUrl, token: tandoor.token('anna'))
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.method != 'GET') {
              throw StateError('${options.method} ${options.path}');
            }
            handler.next(options);
          },
        ),
      );
    final client = api.TandoorApi(dio: dio, interceptors: const []).getApiApi();
    importer = RecipeImporter(
      foods: TandoorFoodRepository(client, dio),
      units: TandoorUnitRepository(client),
      keywords: TandoorKeywordRepository(client),
    );
  });

  tearDownAll(() => dio.close());

  test('finds the foods, units and keywords there are', () async {
    final draft = await importer.import(
      jsonEncode({
        '@type': 'Recipe',
        'name': 'Import',
        'keywords': 'vegetarisch, $tag',
        'recipeIngredient': ['500g geschälte Karotten', '1 $tag', 'Salz'],
      }),
    );
    final [carrots, other, salt] = draft.steps.single.ingredients;
    expect(carrots.food?.name, 'Karotte');
    expect(carrots.food?.id, isNotNull);
    expect(carrots.unit?.id, isNotNull);
    expect((carrots.amount, carrots.note), (500, 'geschälte'));
    expect(other.food?.id, isNull);
    expect(salt.food?.id, isNotNull);
    expect(draft.keywords.first.name, 'Vegetarisch');
    expect(draft.keywords.first.id, isNotNull);
    expect(draft.keywords.last.id, isNull);
  });
}
