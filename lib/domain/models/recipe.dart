import 'package:freezed_annotation/freezed_annotation.dart';

import '../services/book_keyword.dart';
import 'food.dart';
import 'keyword.dart';
import 'recipe_step.dart';
import 'recipe_summary.dart';
import 'user_ref.dart';

part 'recipe.freezed.dart';
part 'recipe.g.dart';

/// A recipe with its steps, as shown on the recipe screen and in cooking mode.
@freezed
abstract class Recipe with _$Recipe {
  const factory Recipe({
    required int id,
    required String name,
    @Default('') String description,
    Uri? image,
    @Default([]) List<Keyword> keywords,

    /// The servings the ingredient amounts are for.
    @Default(1) int servings,

    /// What a serving is ("Stück", "Gläser"), empty if not set.
    @Default('') String servingsText,
    @Default(Duration.zero) Duration workingTime,
    @Default(Duration.zero) Duration waitingTime,
    @Default([]) List<RecipeStep> steps,

    /// Where the recipe was imported from, if anywhere: usually a URL, but
    /// Tandoor stores any text, so it is kept as written.
    String? sourceUrl,

    /// The current user's average rating from their own cook log, 0 to 5.
    double? rating,

    /// When the current user last cooked it.
    DateTime? lastCooked,
    UserRef? createdBy,

    /// When it was added to the space.
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _Recipe;

  const Recipe._();

  /// For storing in the offline cache. The format follows the fields, so a
  /// change to this model or the ones it contains needs a new cache version.
  factory Recipe.fromJson(Map<String, dynamic> json) => _$RecipeFromJson(json);

  /// The foods of all ingredients, each once, in order of appearance.
  List<Food> get foods => {
    for (final food in [
      for (final step in steps)
        for (final ingredient in step.ingredients) ?ingredient.food,
    ])
      food.id: food,
  }.values.toList();

  /// The recipe as it appears in a list.
  RecipeSummary get summary => RecipeSummary(
    id: id,
    name: name,
    description: description,
    image: image,
    // As in the lists from the server: without those of open books.
    keywords: [
      for (final keyword in keywords)
        if (!isBookKeyword(keyword.name)) keyword,
    ],
    foods: foods,
    servings: servings,
    servingsText: servingsText,
    workingTime: workingTime,
    waitingTime: waitingTime,
    rating: rating,
    lastCooked: lastCooked,
    createdBy: createdBy,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );
}
