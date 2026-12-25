import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/domain/services/recipe_json_ld.dart';

void main() {
  JsonLdRecipe read(Object json) => parseRecipeJsonLd(jsonEncode(json));
  JsonLdRecipe recipe(Map<String, Object?> fields) =>
      read({'@type': 'Recipe', ...fields});
  Matcher throwsProblem(JsonLdProblem problem) => throwsA(
    isA<JsonLdException>().having((e) => e.problem, 'problem', problem),
  );

  test('reads every field', () {
    final result = recipe({
      '@context': 'https://schema.org',
      'name': 'Maronensuppe &amp; Brot',
      'description': '<p>Für kalte Tage.</p><p>Schnell.</p>',
      'recipeYield': '4 Portionen',
      'prepTime': 'PT15M',
      'cookTime': 'PT1H',
      'keywords': 'Suppe, Herbst',
      'recipeCategory': ['Vorspeise', 'suppe'],
      'recipeCuisine': 'Deutsch',
      'url': 'https://example.com/suppe',
      'recipeIngredient': ['400g Maronen', ' 1 Zwiebel '],
      'recipeInstructions': [
        {'@type': 'HowToStep', 'text': 'Zwiebel schneiden.'},
        {'@type': 'HowToStep', 'name': 'Kochen', 'text': 'Alles kochen.'},
      ],
    });
    expect(result.name, 'Maronensuppe & Brot');
    expect(result.description, 'Für kalte Tage.\nSchnell.');
    expect((result.servings, result.servingsText), (4, ''));
    expect(result.workingTime, const Duration(minutes: 15));
    expect(result.waitingTime, const Duration(hours: 1));
    expect(result.keywords, ['Vorspeise', 'suppe', 'Deutsch', 'Herbst']);
    expect(result.sourceUrl, 'https://example.com/suppe');
    expect(result.ingredients, ['400g Maronen', '1 Zwiebel']);
    expect(result.steps, [
      (name: '', instruction: 'Zwiebel schneiden.'),
      (name: 'Kochen', instruction: 'Alles kochen.'),
    ]);
  });

  test('missing fields are empty', () {
    final result = recipe({});
    expect(result.name, '');
    expect(result.servings, 1);
    expect(result.sourceUrl, isNull);
    expect(result.ingredients, isEmpty);
    expect(result.steps, isEmpty);
  });

  group('finds the recipe', () {
    const soup = {'@type': 'Recipe', 'name': 'Suppe'};
    for (final (name, json) in <(String, Object)>[
      (
        'in an @graph',
        {
          '@graph': [
            {'@type': 'WebPage'},
            soup,
          ],
        },
      ),
      (
        'in an array',
        [
          {'@type': 'Organization'},
          soup,
        ],
      ),
      ('nested in a page', {'@type': 'WebPage', 'mainEntity': soup}),
      (
        'with several types',
        {
          '@type': ['NewsArticle', 'http://schema.org/Recipe'],
          'name': 'Suppe',
        },
      ),
    ]) {
      test(name, () => expect(read(json).name, 'Suppe'));
    }

    test('with content rather than a mere link to one', () {
      expect(
        read([
          {'@type': 'Recipe', 'name': 'Verwandt'},
          {
            ...soup,
            'recipeIngredient': ['Salz'],
          },
        ]).name,
        'Suppe',
      );
    });

    test('in the script tags of a page', () {
      expect(
        parseRecipeJsonLd(
          '<script>var a = 1;</script>'
          '<script type="application/ld+json">{"@type": "WebSite"}</script>'
          "<script type='application/ld+json'>\n${jsonEncode(soup)}\n</script>",
        ).name,
        'Suppe',
      );
    });

    test('despite line breaks in strings', () {
      expect(
        parseRecipeJsonLd('{"@type":"Recipe","name":"Gute\nSuppe"}').name,
        'Gute Suppe',
      );
    });
  });

  test('says what is wrong', () {
    expect(() => parseRecipeJsonLd('Hallo'), throwsProblem(.invalidJson));
    expect(() => parseRecipeJsonLd(''), throwsProblem(.invalidJson));
    expect(
      () => parseRecipeJsonLd('{"@type":"Rec'),
      throwsProblem(.invalidJson),
    );
    expect(() => parseRecipeJsonLd('"Recipe"'), throwsProblem(.noRecipe));
    expect(() => read({'@type': 'WebPage'}), throwsProblem(.noRecipe));
  });

  test('very deep JSON does not crash it', () {
    final deep = '${'[' * 5000}${']' * 5000}';
    expect(() => parseRecipeJsonLd(deep), throwsProblem(.noRecipe));
  });

  group('servings', () {
    for (final (value, expected) in <(Object, (int, String))>[
      (4, (4, '')),
      ('4 servings', (4, '')),
      ('4-6 Personen', (4, '')),
      ('Ergibt 12 Stück', (12, 'Stück')),
      (['12', '12 Muffins'], (12, 'Muffins')),
      (
        {'@type': 'QuantitativeValue', 'value': 2, 'unitText': 'Brote'},
        (2, 'Brote'),
      ),
      (['One 9-inch pie', '8 servings'], (8, '')),
      (['1 pie', '8 servings'], (8, '')),
      ('Für eine 26er Springform, 12 Stücke', (12, 'Stücke')),
      ('1 Blech 20 x 30 cm', (1, 'Blech 20 x 30 cm')),
      ('One 9-inch pie', (1, '')),
      ('500 g', (1, '')),
      ('viele', (1, '')),
      ('0', (1, '')),
      ('99999 g', (1, '')),
    ]) {
      test('$value', () {
        final result = recipe({'recipeYield': value});
        expect((result.servings, result.servingsText), expected);
      });
    }
  });

  group('times', () {
    (int, int) times(Map<String, Object?> fields) {
      final result = recipe(fields);
      return (result.workingTime.inMinutes, result.waitingTime.inMinutes);
    }

    test('the total is the working time if it is all there is', () {
      expect(times({'totalTime': 'P0DT1H30M'}), (90, 0));
    });
    test('what the total has more is waiting', () {
      expect(
        times({'prepTime': 'PT20M', 'cookTime': 'PT30M', 'totalTime': 'PT2H'}),
        (20, 100),
      );
      expect(times({'prepTime': 'PT20M', 'totalTime': 'PT50M'}), (20, 30));
    });
    test('seconds and nonsense', () {
      expect(times({'prepTime': 'PT5400S', 'cookTime': 'bald'}), (90, 0));
      expect(times({'prepTime': 'P9999Y'}), (0, 0));
    });
  });

  group('instructions', () {
    List<(String, String)> steps(Object? value) => [
      for (final step in recipe({'recipeInstructions': value}).steps)
        (step.name, step.instruction),
    ];

    test('a text with one step per line', () {
      expect(steps('1. Schneiden.\n\n2) Kochen.<br>Schritt 3: Essen.'), [
        ('', 'Schneiden.'),
        ('', 'Kochen.'),
        ('', 'Essen.'),
      ]);
    });
    test('a list of texts', () {
      expect(steps(['Schneiden.', 'Kochen.']), [
        ('', 'Schneiden.'),
        ('', 'Kochen.'),
      ]);
    });
    test('sections name their first step', () {
      expect(
        steps([
          {
            '@type': 'HowToSection',
            'name': 'Teig',
            'itemListElement': [
              {'@type': 'HowToStep', 'text': 'Kneten.'},
              {'@type': 'HowToStep', 'text': 'Ruhen.'},
            ],
          },
        ]),
        [('Teig', 'Kneten.'), ('', 'Ruhen.')],
      );
    });
    test('a name that repeats the text is left out', () {
      expect(
        steps([
          {
            '@type': 'HowToStep',
            'name': 'Zwiebel sch…',
            'text': 'Zwiebel schneiden.',
          },
          {'@type': 'HowToStep', 'name': 'Nur ein Name'},
        ]),
        [('', 'Zwiebel schneiden.'), ('', 'Nur ein Name')],
      );
    });
    test('headings of their own are no steps', () {
      expect(steps('<h3>Schritt 1</h3><p>Mixen.</p>Step 2:\nBacken.'), [
        ('', 'Mixen.'),
        ('', 'Backen.'),
      ]);
      expect(
        steps([
          {'@type': 'HowToStep', 'name': 'Schritt 1', 'text': 'Mixen.'},
        ]),
        [('', 'Mixen.')],
      );
    });
    test('the name of a section is never lost', () {
      Object section(Object step) => {
        '@type': 'HowToSection',
        'name': 'Teig',
        'itemListElement': [step],
      };
      expect(steps(section({'@type': 'HowToStep', 'text': 'Teig kneten.'})), [
        ('Teig', 'Teig kneten.'),
      ]);
      expect(
        steps(
          section({'@type': 'HowToStep', 'name': 'Kneten', 'text': 'Lange.'}),
        ),
        [('Teig: Kneten', 'Lange.')],
      );
    });
    test('steps in list items', () {
      expect(
        steps({
          '@type': 'ItemList',
          'itemListElement': [
            {
              '@type': 'ListItem',
              'item': {'@type': 'HowToStep', 'text': 'Mixen.'},
            },
          ],
        }),
        [('', 'Mixen.')],
      );
    });
    test('a long name goes to the text, no template either', () {
      final [(name, text)] = steps([
        {'@type': 'HowToStep', 'name': '{{ x }}${'a' * 130}', 'text': 'Mixen.'},
      ]);
      expect(name, '');
      expect(text, startsWith('{ { x }}'));
      expect(text, endsWith('Mixen.'));
    });
    test('directions in a step', () {
      expect(
        steps([
          {
            '@type': 'HowToStep',
            'itemListElement': [
              {'@type': 'HowToDirection', 'text': 'Rühren.'},
              {'@type': 'HowToTip', 'text': 'Langsam.'},
            ],
          },
        ]),
        [('', 'Rühren.\nLangsam.')],
      );
    });
    test('no text can become a template', () {
      expect(steps('Mit {{ ingredients[0] }} {% x %}'), [
        ('', 'Mit { { ingredients[0] }} { % x %}'),
      ]);
    });
  });

  test('only web addresses are a source', () {
    expect(recipe({'url': 'javascript:alert(1)'}).sourceUrl, isNull);
    expect(
      recipe({
        'url': '/suppe',
        'mainEntityOfPage': {'@id': 'https://example.com/a'},
      }).sourceUrl,
      'https://example.com/a',
    );
  });

  group('images', () {
    List<String> images(Object? image) => [
      ...recipe({'image': image}).images,
    ];

    test('as a string, an object or a list of both', () {
      expect(images('https://example.com/a.jpg'), [
        'https://example.com/a.jpg',
      ]);
      expect(
        images({'@type': 'ImageObject', 'url': 'https://example.com/a.jpg'}),
        ['https://example.com/a.jpg'],
      );
      expect(
        images([
          'https://example.com/a.jpg',
          {'@type': 'ImageObject', 'url': 'https://example.com/b.jpg'},
          'https://example.com/a.jpg',
        ]),
        ['https://example.com/a.jpg', 'https://example.com/b.jpg'],
      );
    });

    test('only web addresses, and not too many', () {
      expect(images(null), isEmpty);
      expect(images(['javascript:alert(1)', '/a.jpg', 7, '']), isEmpty);
      expect(
        images([for (var i = 0; i < 30; i++) 'https://example.com/$i.jpg']),
        hasLength(10),
      );
    });
  });
}
