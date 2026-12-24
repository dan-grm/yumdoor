import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/domain/models/recipe_draft.dart';
import 'package:yumdoor/domain/services/draft_review.dart';

void main() {
  const salt = NamedRef(id: 1, name: 'Salz');
  const good = IngredientDraft(food: salt, amount: 1);

  for (final (name, ingredient, hint) in [
    ('complete', good, null),
    (
      'no amount in the line',
      const IngredientDraft(food: salt, originalText: 'Salz'),
      null,
    ),
    (
      'an amount that was not read',
      const IngredientDraft(food: salt, originalText: 'Salz (2-3x)'),
      IngredientHint.amount,
    ),
    (
      'an unusual fraction',
      const IngredientDraft(food: salt, originalText: '⅞ l Salz'),
      IngredientHint.amount,
    ),
    (
      'a new food',
      const IngredientDraft(food: NamedRef(name: 'Sumach'), amount: 1),
      IngredientHint.newFood,
    ),
    (
      'a new unit',
      const IngredientDraft(
        food: salt,
        unit: NamedRef(name: 'Prise'),
        amount: 1,
      ),
      IngredientHint.newUnit,
    ),
    ('no food', const IngredientDraft(note: '???'), IngredientHint.noFood),
    ('a header', IngredientDraft.header('Teig'), null),
  ]) {
    test(name, () => expect(DraftReview.hintFor(ingredient), hint));
  }

  test('counts what is missing and uncertain', () {
    const draft = RecipeDraft(
      imported: true,
      steps: [
        StepDraft(
          ingredients: [
            good,
            IngredientDraft(food: NamedRef(name: 'Sumach')),
          ],
        ),
      ],
    );
    final review = DraftReview(draft);
    expect((review.count, review.noInstructions), (2, true));
    expect(DraftReview(const RecipeDraft(imported: true)).count, 2);
    expect(DraftReview(draft.copyWith(imported: false)).count, 0);
  });
}
