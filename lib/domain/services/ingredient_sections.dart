import '../models/ingredient.dart';
import '../models/recipe_step.dart';

/// The ingredients under one [heading], empty for those before the first
/// one.
typedef IngredientSection = ({String heading, List<Ingredient> ingredients});

/// The ingredients of [steps] as an overview, in the order of the recipe: a
/// step's name is the heading for its ingredients and for those of the steps
/// after it, up to the next step with a name.
///
/// Two steps with the same name stay two sections. Sections without
/// ingredients are left out.
List<IngredientSection> ingredientSections(Iterable<RecipeStep> steps) {
  final sections = <IngredientSection>[(heading: '', ingredients: [])];
  for (final step in steps) {
    final heading = step.name.trim();
    if (heading.isNotEmpty) sections.add((heading: heading, ingredients: []));
    sections.last.ingredients.addAll(step.ingredients);
  }
  return [
    for (final section in sections)
      if (section.ingredients.isNotEmpty) section,
  ];
}
