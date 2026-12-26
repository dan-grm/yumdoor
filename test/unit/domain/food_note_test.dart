import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/domain/services/food_note.dart';

void main() {
  test('splits at the first ", "', () {
    expect(splitFoodNote('Burger Patties, von Vegetarian Butcher'), (
      name: 'Burger Patties',
      note: 'von Vegetarian Butcher',
    ));
    expect(splitFoodNote('Öl, kaltgepresst, bio'), (
      name: 'Öl',
      note: 'kaltgepresst, bio',
    ));
  });

  test('no note without ", " or with a name before it', () {
    expect(splitFoodNote('Zitrone'), (name: 'Zitrone', note: ''));
    expect(splitFoodNote('1,5 kg Mehl'), (name: '1,5 kg Mehl', note: ''));
    expect(splitFoodNote(', fein'), (name: ', fein', note: ''));
  });

  test('joins name and note', () {
    expect(joinFoodNote('Milch', ' laktosefrei '), 'Milch, laktosefrei');
    expect(joinFoodNote('Milch', ' '), 'Milch');
  });

  test('shows a note in the food name before the one of the entry', () {
    expect(shownItem('Zucchini', 'groß'), (name: 'Zucchini', note: 'groß'));
    expect(shownItem('Kreuzkümmel, gemahlen', ''), (
      name: 'Kreuzkümmel',
      note: 'gemahlen',
    ));
    expect(shownItem('Kreuzkümmel, gemahlen', 'bio'), (
      name: 'Kreuzkümmel',
      note: 'gemahlen, bio',
    ));
  });

  test('splits a text in every way, the longest name first', () {
    expect(noteSplits('Zucchini'), [(name: 'Zucchini', note: '')]);
    expect(noteSplits('Kreuzkümmel, gemahlen, fein'), [
      (name: 'Kreuzkümmel, gemahlen, fein', note: ''),
      (name: 'Kreuzkümmel, gemahlen', note: 'fein'),
      (name: 'Kreuzkümmel', note: 'gemahlen, fein'),
    ]);
  });
}
