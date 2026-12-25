import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/domain/models/ingredient.dart';
import 'package:yumdoor/domain/models/recipe_step.dart';
import 'package:yumdoor/domain/services/ingredient_sections.dart';

var _id = 0;

RecipeStep _step(String name, List<String> notes) => RecipeStep(
  id: ++_id,
  name: name,
  ingredients: [for (final note in notes) Ingredient(id: ++_id, note: note)],
);

List<(String, List<String>)> _sections(List<RecipeStep> steps) => [
  for (final section in ingredientSections(steps))
    (section.heading, [for (final i in section.ingredients) i.note]),
];

void main() {
  test('without headings, everything is one section without a heading', () {
    expect(
      _sections([
        _step('', ['a', 'b']),
        _step(' ', ['c']),
      ]).map((s) => (s.$1, s.$2.join())),
      [('', 'abc')],
    );
  });

  test('a step without a heading belongs to the one above', () {
    expect(
      _sections([
        _step('', ['a']),
        _step(' Teig ', ['b']),
        _step('', ['c']),
        _step('Füllung', ['d']),
      ]).map((s) => (s.$1, s.$2.join())),
      [('', 'a'), ('Teig', 'bc'), ('Füllung', 'd')],
    );
  });

  test('the same heading twice stays two sections', () {
    expect(
      _sections([
        _step('Teig', ['a']),
        _step('Füllung', ['b']),
        _step('Teig', ['a']),
      ]).map((s) => (s.$1, s.$2.join())),
      [('Teig', 'a'), ('Füllung', 'b'), ('Teig', 'a')],
    );
  });

  test('a heading without ingredients is left out, unless those of the next '
      'step belong to it', () {
    expect(
      _sections([
        _step('Vorbereiten', []),
        _step('Teig', []),
        _step('', ['a']),
        _step('Anrichten', []),
      ]).map((s) => (s.$1, s.$2.join())),
      [('Teig', 'a')],
    );
    expect(ingredientSections([_step('Teig', [])]), isEmpty);
    expect(ingredientSections([]), isEmpty);
  });
}
