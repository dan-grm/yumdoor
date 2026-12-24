import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/core/cancellation.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/data/api/tandoor_dio.dart';
import 'package:yumdoor/data/repositories/tandoor_recipe_page_reader.dart';
import 'package:yumdoor/domain/models/recipe_draft.dart';
import 'package:yumdoor/domain/repositories/recipe_page_reader.dart';

import '../../../fakes/fake_http_adapter.dart';

/// As Tandoor 2.6.15 answers, shortened.
Map<String, Object?> _answer([Map<String, Object?> recipe = const {}]) => {
  'recipe': {
    'steps': [
      {
        'instruction': 'Zwiebel anbraten.',
        'ingredients': [
          {
            'amount': 400.0,
            'food': {'name': 'geschälte und gegarte Maronen'},
            'unit': {'name': 'g'},
            'note': '',
            'order': null,
            'original_text': '400g geschälte und gegarte Maronen',
          },
          {
            'amount': 1.0,
            'food': {'name': 'Zwiebel'},
            'unit': null,
            'note': 'fein gewürfelt',
            'order': null,
            'original_text': '1 Zwiebel, fein gewürfelt',
          },
        ],
        'show_ingredients_table': true,
      },
      {
        'instruction': 'Maronen {{ dazu }}.',
        'ingredients': <Object?>[],
        'show_ingredients_table': true,
      },
    ],
    'internal': true,
    'source_url': 'https://example.org/r/1',
    'name': 'Maronensuppe',
    'description': 'Fein & warm',
    'servings': 4,
    'servings_text': 'Portionen',
    'working_time': 15,
    'waiting_time': 30,
    'image_url': 'https://example.org/a.jpg',
    'keywords': [
      {'id': 3, 'label': 'Herbst', 'name': 'Herbst', 'import_keyword': true},
      {
        'id': null,
        'label': 'example.org',
        'name': 'example.org',
        'import_keyword': false,
      },
    ],
    'properties': <Object?>[],
    ...recipe,
  },
  'recipe_id': null,
  'images': <Object?>[],
  'error': false,
  'msg': '',
  'duplicates': [
    {'id': 7, 'name': 'Suppe'},
  ],
};

void main() {
  final url = Uri.parse('https://example.org/r/1');

  Future<RecipePage> read(
    ResponseBody Function(RequestOptions request) answer, {
    CancelSignal? cancel,
  }) => TandoorRecipePageReader(
    createTandoorDio(Uri.parse('https://example.com/tandoor'), token: 't')
      ..httpClientAdapter = FakeHttpAdapter(answer),
  ).read(url, cancel: cancel);

  Matcher throwsProblem(RecipePageProblem problem) => throwsA(
    isA<RecipePageException>().having((e) => e.problem, 'problem', problem),
  );

  test('reads the recipe', () async {
    final page = await read((request) {
      expect(request.uri.path, '/tandoor/api/recipe-from-source/');
      expect(request.data, {'url': '$url'});
      return jsonResponse(_answer());
    });
    final recipe = page.recipe;
    expect(recipe.name, 'Maronensuppe');
    expect(recipe.description, 'Fein & warm');
    expect((recipe.servings, recipe.servingsText), (4, ''));
    expect(recipe.workingTime, const Duration(minutes: 15));
    expect(recipe.waitingTime, const Duration(minutes: 30));
    expect(page.keywords, const [
      NamedRef(id: 3, name: 'Herbst'),
      NamedRef(name: 'example.org'),
    ]);
    expect(recipe.sourceUrl, '$url');
    expect(recipe.ingredients, [
      '400g geschälte und gegarte Maronen',
      '1 Zwiebel, fein gewürfelt',
    ]);
    // Not run as a template.
    expect(recipe.steps.last.instruction, 'Maronen { { dazu }}.');
    expect(page.image, Uri.parse('https://example.org/a.jpg'));
    expect(page.duplicates, [(id: 7, name: 'Suppe')]);
  });

  test('reads what a page without much gives', () async {
    final page = await read(
      (_) => jsonResponse(
        _answer({
          'servings': null,
          'servings_text': 'None',
          'image_url': '',
          'description': null,
          'keywords': null,
          'source_url': '',
        }),
      ),
    );
    expect((page.recipe.servings, page.recipe.servingsText), (1, ''));
    expect(page.recipe.sourceUrl, isNull);
    expect(page.image, isNull);
  });

  for (final text in ['4', "['4 Portionen']", '[4]']) {
    test('"$text" is no name for servings', () async {
      final page = await read(
        (_) => jsonResponse(_answer({'servings_text': text})),
      );
      expect((page.recipe.servings, page.recipe.servingsText), (4, ''));
    });
  }

  test('a step with several lines stays one', () async {
    final page = await read(
      (_) => jsonResponse(
        _answer({
          'steps': [
            {'instruction': 'Kochen.  \nRühren.', 'ingredients': <Object?>[]},
            {'instruction': 'Essen.', 'ingredients': <Object?>[]},
          ],
        }),
      ),
    );
    expect(page.recipe.steps.map((s) => s.instruction), [
      'Kochen.\nRühren.',
      'Essen.',
    ]);
  });

  test('an error in another language is asked for in English', () async {
    final languages = <Object?>[];
    await expectLater(
      read((request) {
        final language = request.headers['Accept-Language'];
        languages.add(language);
        return jsonResponse({
          'recipe': null,
          'error': true,
          'msg': language == 'en'
              ? 'No usable data could be found.'
              : "Aucune information utilisable n'a été trouvée.",
        }, status: 400);
      }),
      throwsProblem(RecipePageProblem.noRecipe),
    );
    expect(languages, [null, 'en']);
  });

  test('a long description is not a step, too', () async {
    final description = List.filled(60, 'lecker').join(' ');
    final page = await read(
      (_) => jsonResponse(
        _answer({
          'description': description,
          'steps': [
            {
              'instruction': '*$description*  \n\nKochen.',
              'ingredients': <Object?>[],
            },
          ],
        }),
      ),
    );
    expect(page.recipe.description, description);
    expect(page.recipe.steps.single.instruction, 'Kochen.');
  });

  for (final (message, problem) in [
    ('No usable data could be found.', RecipePageProblem.noRecipe),
    (
      'Es konnten keine passenden Daten gefunden werden.',
      RecipePageProblem.noRecipe,
    ),
    ('Verbindung fehlgeschlagen.', RecipePageProblem.unreachable),
    (
      'The requested page could not be loaded. The server returned 404.',
      RecipePageProblem.unreachable,
    ),
  ]) {
    test('"$message" is ${problem.name}', () async {
      await expectLater(
        read(
          (_) => jsonResponse({
            'recipe': null,
            'error': true,
            'msg': message,
          }, status: 400),
        ),
        throwsProblem(problem),
      );
    });
  }

  test('a 500 is about the page', () async {
    await expectLater(
      read((_) => htmlResponse('Server Error', status: 500)),
      throwsProblem(RecipePageProblem.serverError),
    );
  });

  test('an answer without a recipe is none', () async {
    await expectLater(
      read(
        (_) => jsonResponse(
          _answer({
            'steps': [
              {'instruction': '', 'ingredients': <Object?>[]},
            ],
          }),
        ),
      ),
      throwsProblem(RecipePageProblem.noRecipe),
    );
  });

  test('other failures stay what they are', () async {
    await expectLater(
      read((_) => jsonResponse({'detail': 'x'}, status: 429)),
      throwsA(isA<ThrottledFailure>()),
    );
  });

  test('can be cancelled', () async {
    final cancel = CancelSignal()..cancel();
    await expectLater(
      read((_) => jsonResponse(_answer()), cancel: cancel),
      throwsA(isA<CancelledFailure>()),
    );
  });
}
