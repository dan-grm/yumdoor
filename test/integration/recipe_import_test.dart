@Tags(['integration'])
library;

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandoor_api/tandoor_api.dart' as api;
import 'package:yumdoor/data/api/tandoor_dio.dart';
import 'package:yumdoor/data/mappers/recipe_page_mapper.dart';
import 'package:yumdoor/data/repositories/tandoor_food_repository.dart';
import 'package:yumdoor/data/repositories/tandoor_keyword_repository.dart';
import 'package:yumdoor/data/repositories/tandoor_recipe_page_reader.dart';
import 'package:yumdoor/data/repositories/tandoor_recipe_repository.dart';
import 'package:yumdoor/data/repositories/tandoor_unit_repository.dart';
import 'package:yumdoor/domain/repositories/recipe_page_reader.dart';
import 'package:yumdoor/domain/services/recipe_importer.dart';

import 'seeded_tandoor.dart';

/// Importing against the seeded foods. It only reads: any other request fails
/// the test, and so does a food, unit or keyword that is there afterwards.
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
            if (options.method != 'GET' &&
                options.path != '/api/recipe-from-source/') {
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
      recipes: TandoorRecipeRepository(client, dio: dio),
      pages: TandoorRecipePageReader(dio),
    );
  });

  tearDownAll(() => dio.close());

  test('finds the foods, units and keywords there are', () async {
    final imported = await importer.fromJsonLd(
      jsonEncode({
        '@type': 'Recipe',
        'name': 'Import',
        'keywords': 'vegetarisch, $tag',
        'recipeIngredient': ['500g geschälte Karotten', '1 $tag', 'Salz'],
      }),
    );
    final draft = imported.draft;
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

  Future<int> count(String path) async =>
      (await dio.get<Map<String, dynamic>>(path)).data!['count'] as int;

  // Tandoor refuses addresses in the local network, so the page is sent
  // along instead of served; both take the same way through Tandoor.
  test('reads what Tandoor makes of a page, which writes nothing', () async {
    final before = [await count('/api/food/'), await count('/api/keyword/')];
    final recipe = jsonEncode({
      '@context': 'https://schema.org',
      '@type': 'Recipe',
      'name': '$tag Suppe',
      'image': ['https://example.org/a.jpg'],
      'author': {'@type': 'Person', 'name': tag},
      'recipeYield': '4 Portionen',
      'prepTime': 'PT15M',
      'cookTime': 'PT30M',
      'keywords': 'vegetarisch, $tag',
      'recipeIngredient': ['500g geschälte Karotten', '1 $tag'],
      'recipeInstructions': [
        {'@type': 'HowToStep', 'text': 'Kochen.'},
        {'@type': 'HowToStep', 'text': 'Pürieren.'},
      ],
    });
    final response = await dio.post<Map<String, dynamic>>(
      '/api/recipe-from-source/',
      data: {
        'data':
            '<html><head><link rel="canonical" '
            'href="https://example.org/suppe">'
            '<script type="application/ld+json">$recipe</script>'
            '</head></html>',
      },
    );
    final page = recipePageFromJson(response.data!);

    expect(page.recipe.name, '$tag Suppe');
    expect((page.recipe.servings, page.recipe.servingsText), (4, ''));
    expect(page.recipe.workingTime, const Duration(minutes: 15));
    expect(page.recipe.waitingTime, const Duration(minutes: 30));
    // The site, the author and those the space doesn't have have no id.
    expect(
      [
        for (final keyword in page.keywords)
          if (keyword.id != null) keyword.name,
      ],
      ['Vegetarisch'],
    );
    expect(page.recipe.sourceUrl, 'https://example.org/suppe');
    expect(page.recipe.ingredients, ['500g geschälte Karotten', '1 $tag']);
    expect(page.recipe.steps.map((s) => s.instruction), [
      'Kochen.',
      'Pürieren.',
    ]);
    expect(page.image, Uri.parse('https://example.org/a.jpg'));
    expect([await count('/api/food/'), await count('/api/keyword/')], before);
  });

  for (final (url, problem) in [
    ('https://yumdoor.invalid/suppe', RecipePageProblem.unreachable),
    // Tandoor doesn't open local addresses.
    ('http://127.0.0.1/suppe', RecipePageProblem.serverError),
  ]) {
    test('$url: ${problem.name}', () async {
      await expectLater(
        importer.fromPage(Uri.parse(url)),
        throwsA(
          isA<RecipePageException>().having((e) => e.problem, '', problem),
        ),
      );
    });
  }
}
