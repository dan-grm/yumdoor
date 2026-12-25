import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/models/keyword.dart';
import 'package:yumdoor/domain/models/recipe.dart';
import 'package:yumdoor/domain/models/recipe_draft.dart';
import 'package:yumdoor/domain/models/unit.dart';
import 'package:yumdoor/domain/repositories/recipe_page_reader.dart';
import 'package:yumdoor/domain/services/recipe_importer.dart';
import 'package:yumdoor/domain/services/recipe_json_ld.dart';

import '../../fakes/fake_food_keyword_repositories.dart';
import '../../fakes/fake_recipe_page_reader.dart';
import '../../fakes/fake_recipe_repository.dart';

void main() {
  late FakeFoodRepository foods;
  late FakeUnitRepository units;
  late FakeKeywordRepository keywords;
  late FakeRecipeRepository recipes;
  late FakeRecipePageReader pages;
  late RecipeImporter importer;

  setUp(() {
    foods = FakeFoodRepository(const [
      Food(id: 1, name: 'Marone'),
      Food(id: 2, name: 'Zwiebel'),
    ]);
    units = FakeUnitRepository(const [Unit(id: 5, name: 'g')]);
    keywords = FakeKeywordRepository(const [Keyword(id: 9, name: 'Suppe')]);
    recipes = FakeRecipeRepository(const []);
    pages = FakeRecipePageReader();
    importer = RecipeImporter(
      foods: foods,
      units: units,
      keywords: keywords,
      recipes: recipes,
      pages: pages,
    );
  });

  Future<RecipeDraft> import(Map<String, Object?> fields) async =>
      (await importer.fromJsonLd(jsonEncode({'@type': 'Recipe', ...fields})))
          .draft;

  test('uses what the space has and creates nothing', () async {
    final draft = await import({
      'name': 'Maronensuppe',
      'keywords': 'suppe, Herbst',
      'recipeIngredient': [
        '400g geschälte und gegarte Maronen',
        '1 Zwiebel',
        '1 Bund Petersilie',
      ],
      'recipeInstructions': ['Kochen.', 'Pürieren.'],
    });

    expect(draft.name, 'Maronensuppe');
    expect(draft.keywords, const [
      NamedRef(id: 9, name: 'Suppe'),
      NamedRef(name: 'Herbst'),
    ]);
    expect(draft.steps.map((s) => s.instruction), ['Kochen.', 'Pürieren.']);
    expect(draft.steps[1].ingredients, isEmpty);
    expect(draft.steps[0].ingredients, const [
      IngredientDraft(
        food: NamedRef(id: 1, name: 'Marone'),
        unit: NamedRef(id: 5, name: 'g'),
        amount: 400,
        note: 'geschälte und gegarte',
        originalText: '400g geschälte und gegarte Maronen',
      ),
      IngredientDraft(
        food: NamedRef(id: 2, name: 'Zwiebel'),
        amount: 1,
        originalText: '1 Zwiebel',
      ),
      IngredientDraft(
        food: NamedRef(name: 'Petersilie'),
        unit: NamedRef(name: 'Bund'),
        amount: 1,
        originalText: '1 Bund Petersilie',
      ),
    ]);
    expect(foods.created, isEmpty);
    expect(units.created, isEmpty);
    expect(keywords.created, isEmpty);
  });

  test('one new unit and food for different spellings', () async {
    final draft = await import({
      'recipeIngredient': ['1 cup Reis', '2 cups Karotten', '1 Karotte'],
    });
    final ingredients = draft.steps.single.ingredients;
    expect(ingredients.map((i) => i.unit?.name), ['cup', 'cup', null]);
    expect(ingredients.map((i) => i.food?.name), [
      'Reis',
      'Karotten',
      'Karotten',
    ]);
  });

  test('ingredients without instructions get a step', () async {
    final draft = await import({
      'recipeIngredient': ['Salz'],
    });
    expect(draft.steps.single.ingredients.single.food?.name, 'Salz');
  });

  test('asks once per food', () async {
    await import({
      'recipeIngredient': ['1 Zwiebel', '2 rote Zwiebeln', 'Salz'],
    });
    expect(foods.queries, hasLength(2));
  });

  test('a failed request fails the import', () {
    foods.failure = const OfflineFailure();
    expect(
      import({
        'recipeIngredient': ['Salz'],
      }),
      throwsA(isA<OfflineFailure>()),
    );
  });

  group('from a page', () {
    final url = Uri.parse('https://example.org/suppe');

    test('splits lines the same and keeps source and photo', () async {
      pages.page = RecipePage(
        recipe: const JsonLdRecipe(
          name: 'Maronensuppe',
          sourceUrl: 'https://example.org/canonical',
          ingredients: ['400g geschälte und gegarte Maronen'],
        ),
        image: Uri.parse('https://example.org/a.jpg'),
      );
      final imported = await importer.fromPage(url);
      final ingredient = imported.draft.steps.single.ingredients.single;
      expect(ingredient.amount, 400);
      expect(ingredient.food, const NamedRef(id: 1, name: 'Marone'));
      expect(ingredient.note, 'geschälte und gegarte');
      expect(imported.draft.sourceUrl, '$url');
      expect(imported.draft.imageUrls, ['https://example.org/a.jpg']);
      expect(imported.draft.imported, isTrue);
      expect(imported.duplicate, isNull);
      expect(pages.urls, [url]);
    });

    test('knows a recipe from the same address, or with the name', () async {
      recipes.recipes[4] = const Recipe(id: 4, name: 'maronensuppe');
      recipes.recipes[5] = const Recipe(id: 5, name: 'Maronensuppe mit Speck');
      pages.page = const RecipePage(recipe: JsonLdRecipe(name: 'Maronensuppe'));
      expect((await importer.fromPage(url)).duplicate?.id, 4);

      pages.page = const RecipePage(
        recipe: JsonLdRecipe(name: 'Maronensuppe'),
        duplicates: [(id: 9, name: 'Omas Suppe')],
      );
      expect((await importer.fromPage(url)).duplicate?.id, 9);
    });

    test('takes the keywords there are, whole', () async {
      keywords.keywords.addAll(const [Keyword(id: 12, name: 'Süßspeise')]);
      pages.page = const RecipePage(
        recipe: JsonLdRecipe(name: 'Suppe'),
        keywords: [
          NamedRef(id: 11, name: 'Obst, Gemüse'),
          NamedRef(name: 'süssspeise'),
          NamedRef(name: 'example.org'),
        ],
      );
      expect((await importer.fromPage(url)).draft.keywords, const [
        NamedRef(id: 11, name: 'Obst, Gemüse'),
        NamedRef(id: 12, name: 'Süßspeise'),
      ]);
    });

    test('a failed look for duplicates does not stop the import', () async {
      recipes.failure = const ServerFailure();
      pages.page = const RecipePage(recipe: JsonLdRecipe(name: 'Suppe'));
      expect((await importer.fromPage(url)).draft.name, 'Suppe');
    });
  });
}
