import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/domain/models/meal_type.dart';
import 'package:yumdoor/domain/services/meal_kind.dart';

void main() {
  test('knows the usual meals by their names', () {
    for (final (name, kind) in [
      ('Frühstück', MealKind.breakfast),
      (' FRÜHSTÜCK ', MealKind.breakfast),
      ('Mittagessen', MealKind.lunch),
      ('Lunch', MealKind.lunch),
      ('Abend', MealKind.dinner),
      ('abendessen', MealKind.dinner),
      ('Snacks', MealKind.snack),
      ('Zweites Frühstück', null),
      ('Dessert', null),
      ('', null),
    ]) {
      expect(mealKindOf(name), kind, reason: name);
    }
  });

  String nameOf(MealKind kind) => switch (kind) {
    MealKind.breakfast => 'Frühstück',
    MealKind.lunch => 'Mittag',
    MealKind.dinner => 'Abend',
    MealKind.snack => 'Snack',
  };

  test('offers the usual meals first, those missing without duplicates', () {
    final options = mealTypeOptions(const [
      MealType(id: 7, name: 'Brunch', order: 0),
      MealType(id: 8, name: 'abendessen', order: 1),
      MealType(id: 9, name: 'Dessert', order: 2),
    ], nameOf: nameOf);

    expect(options.map((type) => type.name), [
      'Frühstück',
      'Mittag',
      'abendessen',
      'Snack',
      'Brunch',
      'Dessert',
    ]);
    expect(options.where(isUnsavedMealType).map((type) => type.name), [
      'Frühstück',
      'Mittag',
      'Snack',
    ]);
    expect({for (final type in options) type.id}, hasLength(6));
  });

  test('keeps every type of the same meal', () {
    final options = mealTypeOptions(const [
      MealType(id: 1, name: 'Abend', order: 4),
      MealType(id: 2, name: 'Dinner', order: 3),
    ], nameOf: nameOf);
    expect(options.map((type) => type.name), [
      'Frühstück',
      'Mittag',
      'Dinner',
      'Abend',
      'Snack',
    ]);
  });

  group('starts with', () {
    String? suggested(List<String> names, [String? last]) => suggestedMealType(
      mealTypeOptions([
        for (final (i, name) in names.indexed) MealType(id: i + 1, name: name),
      ], nameOf: nameOf),
      last,
    )?.name;

    test('the one used last, else the same meal, else dinner', () {
      expect(suggested(['Frühstück', 'Dinner', 'Brunch'], 'brunch'), 'Brunch');
      expect(suggested(['Breakfast', 'Dinner'], 'Frühstück'), 'Breakfast');
      expect(suggested(['Frühstück', 'Dinner', 'Brunch']), 'Dinner');
      expect(suggested(['Frühstück', 'Dinner'], 'Gone'), 'Dinner');
    });

    test('a missing dinner only if no other type could be it', () {
      expect(suggested([]), 'Abend');
      expect(suggested(['Frühstück']), 'Abend');
      expect(suggested(['Dîner', 'Déjeuner']), isNot('Abend'));
    });
  });
}
