import 'food.dart';

/// How a food is classified, once for everyone in the space.
enum Diet {
  /// No animal products.
  vegan,

  /// Vegetarian, but not vegan.
  vegetarian,

  /// Neither.
  neither,
}

/// Whether a recipe suits a diet, going by the classification of its foods.
enum DietMatch {
  yes,

  /// One of its foods doesn't suit the diet.
  no,

  /// None of its foods rules it out, but one isn't classified, or it has
  /// none.
  unclear,
}

/// Whether a recipe with these [foods] suits [wanted], [Diet.vegan] or
/// [Diet.vegetarian] (which vegan recipes suit, too).
DietMatch dietMatch(Iterable<Food> foods, Diet wanted) {
  final diets = {for (final food in foods) food.diet};
  if (diets.contains(Diet.neither) ||
      (wanted == Diet.vegan && diets.contains(Diet.vegetarian))) {
    return DietMatch.no;
  }
  return diets.isEmpty || diets.contains(null)
      ? DietMatch.unclear
      : DietMatch.yes;
}

/// [Diet.vegan] or [Diet.vegetarian] if a recipe with these [foods] is
/// certainly that, `null` if it is neither or not known to be.
Diet? certainDiet(Iterable<Food> foods) => [
  Diet.vegan,
  Diet.vegetarian,
].where((diet) => dietMatch(foods, diet) == DietMatch.yes).firstOrNull;
