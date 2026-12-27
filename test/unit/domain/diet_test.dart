import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/domain/models/diet.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/services/diet_suggestion.dart';

import '../../../tool/seed/data.dart';

void main() {
  List<Food> foods(List<Diet?> diets) => [
    for (final (id, diet) in diets.indexed)
      Food(id: id, name: 'Food $id', diet: diet),
  ];

  group('a recipe', () {
    const vegan = Diet.vegan;
    const vegetarian = Diet.vegetarian;
    const neither = Diet.neither;
    const yes = DietMatch.yes;
    const no = DietMatch.no;
    const unclear = DietMatch.unclear;

    for (final (diets, asVegan, asVegetarian, certain) in [
      ([vegan, vegan], yes, yes, vegan),
      ([vegan, vegetarian], no, yes, vegetarian),
      ([vegan, vegetarian, neither], no, no, null),
      ([vegan, null], unclear, unclear, null),
      ([vegetarian, null], no, unclear, null),
      ([neither, null], no, no, null),
      ([null], unclear, unclear, null),
      (<Diet?>[], unclear, unclear, null),
    ]) {
      test('with $diets', () {
        expect(dietMatch(foods(diets), vegan), asVegan);
        expect(dietMatch(foods(diets), vegetarian), asVegetarian);
        expect(certainDiet(foods(diets)), certain);
      });
    }
  });

  group('suggests', () {
    Diet? suggest(String name) => suggestDiet(Food(id: 1, name: name));

    void all(Diet? diet, List<String> names) => expect(
      {for (final name in names) name: suggest(name)},
      {for (final name in names) name: diet},
    );

    test('neither for meat and fish', () {
      all(Diet.neither, [
        'Hähnchenbrust', 'Rinderhackfleisch', 'Speck', 'Räucherlachs', //
        'Ente', 'Fischsauce', 'Hühnerbrühe', 'Gelatine', 'Käsewurst', //
        'Chicken stock', 'Ham', 'Ground beef', 'Tuna', 'Lammkeule',
      ]);
    });

    test('vegetarian for eggs, milk and honey', () {
      all(Diet.vegetarian, [
        'Ei', 'Eier', 'Hühnerei', 'Eigelb', 'Milch', 'Butter', 'Schafskäse', //
        'Naturjoghurt', 'Crème fraîche', 'Honig', 'Buttermilch', //
        'Heavy cream', 'Eggs', 'Cheddar', 'Sour cream',
      ]);
    });

    test('vegan for plants and what is made of them', () {
      all(Diet.vegan, [
        'Karotte', 'Zwiebeln, rot', 'Kartoffeln', 'Mehl', 'Salz', 'Olivenöl', //
        'Kokosmilch', 'Hafer-Drink', 'Sojajoghurt', 'Erdnussbutter', //
        'Butternut-Kürbis', 'Milchreis', 'Zitronenrinde', 'Polenta', //
        'Eisbergsalat', 'Veganer Käse', 'Räuchertofu', 'Austernpilze', //
        'Coconut milk', 'Peanut butter', 'Eggplant', 'Garlic', 'Wasser', //
        'Fleischtomaten', 'Oat milk', 'Suppengemüse',
      ]);
    });

    test('nothing where the name does not say', () {
      all(null, ['Pesto', 'Schokolade', 'Parmesan', 'Brot', 'Flammkuchenteig']);
    });

    test('by the plural name too', () {
      expect(
        suggestDiet(const Food(id: 1, name: 'Stange', pluralName: 'Karotten')),
        Diet.vegan,
      );
    });

    test('something for most of the seeded foods', () {
      final open = [
        for (final food in seedFoods)
          if (suggest(food.name) == null) food.name,
      ];
      printOnFailure('$open');
      expect(open.length, lessThan(seedFoods.length / 4));
    });
  });
}
