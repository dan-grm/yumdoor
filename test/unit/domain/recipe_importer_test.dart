import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/models/keyword.dart';
import 'package:yumdoor/domain/models/recipe_draft.dart';
import 'package:yumdoor/domain/models/unit.dart';
import 'package:yumdoor/domain/services/recipe_importer.dart';

import '../../fakes/fake_food_keyword_repositories.dart';

void main() {
  late FakeFoodRepository foods;
  late FakeUnitRepository units;
  late FakeKeywordRepository keywords;
  late RecipeImporter importer;

  setUp(() {
    foods = FakeFoodRepository(const [
      Food(id: 1, name: 'Marone'),
      Food(id: 2, name: 'Zwiebel'),
    ]);
    units = FakeUnitRepository(const [Unit(id: 5, name: 'g')]);
    keywords = FakeKeywordRepository(const [Keyword(id: 9, name: 'Suppe')]);
    importer = RecipeImporter(foods: foods, units: units, keywords: keywords);
  });

  Future<RecipeDraft> import(Map<String, Object?> fields) =>
      importer.import(jsonEncode({'@type': 'Recipe', ...fields}));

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
}
