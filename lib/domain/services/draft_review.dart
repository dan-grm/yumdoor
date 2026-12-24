import '../models/recipe_draft.dart';

/// What to check in an imported ingredient.
enum IngredientHint {
  /// No food could be read from the line.
  noFood,

  /// The line has a number, but no amount could be read from it.
  amount,

  /// The space doesn't have the food yet; saving creates it.
  newFood,

  /// The same for the unit.
  newUnit,
}

/// What an import left missing or uncertain, worth a look before saving.
class DraftReview {
  /// Nothing for a draft that wasn't imported ([RecipeDraft.imported]).
  factory DraftReview(RecipeDraft draft) {
    if (!draft.imported) return const DraftReview._(0, false, false);
    final ingredients = [
      for (final step in draft.steps)
        for (final ingredient in step.ingredients)
          if (!ingredient.isHeader) ingredient,
    ];
    return DraftReview._(
      ingredients.where((i) => hintFor(i) != null).length,
      ingredients.isEmpty,
      draft.steps.every((step) => step.instruction.trim().isEmpty),
    );
  }

  const DraftReview._(
    this.ingredients,
    this.noIngredients,
    this.noInstructions,
  );

  /// How many ingredients have an [IngredientHint].
  final int ingredients;
  final bool noIngredients;
  final bool noInstructions;

  int get count =>
      ingredients + (noIngredients ? 1 : 0) + (noInstructions ? 1 : 0);

  /// The most important one for [ingredient], `null` if it looks right.
  static IngredientHint? hintFor(IngredientDraft ingredient) {
    if (ingredient.isHeader) return null;
    final food = ingredient.food;
    if (food == null) return IngredientHint.noFood;
    if (ingredient.amount == 0 &&
        (ingredient.originalText ?? '').contains(
          RegExp(r'\p{N}', unicode: true),
        )) {
      return IngredientHint.amount;
    }
    if (food.id == null) return IngredientHint.newFood;
    if (ingredient.unit case final unit? when unit.id == null) {
      return IngredientHint.newUnit;
    }
    return null;
  }
}
