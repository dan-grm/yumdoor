import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/domain/models/unit.dart';
import 'package:yumdoor/domain/services/shopping_line.dart';

const _g = Unit(id: 1, name: 'g');
const _el = Unit(id: 2, name: 'EL', pluralName: 'ELs');
const _bund = Unit(id: 3, name: 'Bund', pluralName: 'Bunde');
const _units = [_g, _el, _bund];

void main() {
  var loads = 0;
  Future<ShoppingLine?> parse(String line, [List<Unit> units = _units]) {
    loads = 0;
    return parseShoppingLine(line, () async {
      loads++;
      return units;
    });
  }

  test(
    'a note stays in the food and no unit is made of the first word',
    () async {
      final result = await parse('4,0 Burger Patties, von Vegetarian Butcher');
      expect(result!.amount, 4);
      expect(result.unit, isNull);
      expect(result.food, 'Burger Patties, von Vegetarian Butcher');
    },
  );

  test('amount, existing unit and food', () async {
    final result = await parse('200 g Mehl');
    expect(result!.amount, 200);
    expect(result.unit, _g);
    expect(result.food, 'Mehl');
  });

  test('an amount glued to the unit', () async {
    final result = await parse('200g Mehl');
    expect(result!.amount, 200);
    expect(result.unit, _g);
    expect(result.food, 'Mehl');
  });

  test('a unit matches ignoring case, by name or plural name', () async {
    expect((await parse('2 el Öl'))!.unit, _el);
    expect((await parse('2 ELs Öl'))!.unit, _el);
    expect((await parse('2 EL Öl'))!.food, 'Öl');
  });

  test('a unit the space does not have is part of the food', () async {
    final result = await parse('2 EL Öl', const [_g]);
    expect(result!.unit, isNull);
    expect(result.food, 'EL Öl');
  });

  test('a glyph amount', () async {
    final result = await parse('½ Bund Petersilie');
    expect(result!.amount, 0.5);
    expect(result.unit, _bund);
    expect(result.food, 'Petersilie');
  });

  test('mixed and fraction amounts', () async {
    expect((await parse('1 ½ g Salz'))!.amount, 1.5);
    expect((await parse('1½ g Salz'))!.amount, 1.5);
    expect((await parse('1/2 g Salz'))!.amount, 0.5);
    expect((await parse('1 1/2 g Salz'))!.amount, 1.5);
    expect((await parse('1.5 g Salz'))!.amount, 1.5);
    expect((await parse('1,5 g Salz'))!.amount, 1.5);
  });

  test('no amount: the line is the food, and units are not loaded', () async {
    final result = await parse('Oropax');
    expect(result!.amount, 0);
    expect(result.unit, isNull);
    expect(result.food, 'Oropax');
    expect(loads, 0);
  });

  test('a first word is not a unit without an amount', () async {
    final result = await parse('g Mehl');
    expect(result!.unit, isNull);
    expect(result.food, 'g Mehl');
  });

  test('several words are the food', () async {
    final result = await parse('2 rote Zwiebeln');
    expect(result!.amount, 2);
    expect(result.unit, isNull);
    expect(result.food, 'rote Zwiebeln');
  });

  test('a unit with nothing after it is the food', () async {
    final result = await parse('2 g');
    expect(result!.unit, isNull);
    expect(result.food, 'g');
  });

  test('a range or a thousands separator is not cut', () async {
    expect((await parse('2-3 Zwiebeln'))!.food, '2-3 Zwiebeln');
    expect((await parse('2-3 Zwiebeln'))!.amount, 0);
    expect((await parse('1.000 Eier'))!.food, '1.000 Eier');
  });

  test('blank or amount-only lines have no food', () async {
    expect(await parse('  '), isNull);
    expect(await parse('2'), isNull);
    expect(await parse('2 '), isNull);
  });

  test('commas without a space or a note', () async {
    expect((await parse('Zucchini,groß'))!.food, 'Zucchini, groß');
    expect((await parse('2 Zucchini, '))!.food, 'Zucchini');
    expect((await parse('Milch 1,5'))!.food, 'Milch 1,5');
    expect(await parse('2 ,'), isNull);
  });
}
