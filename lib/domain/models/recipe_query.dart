import 'package:freezed_annotation/freezed_annotation.dart';

import 'diet.dart';
import 'recipe_sort.dart';
import 'saved_filter.dart';

part 'recipe_query.freezed.dart';

/// The longest a quick recipe takes, working and waiting time together.
const quickRecipeLimit = Duration(minutes: 30);

/// Whether a recipe is quick ([RecipeQuery.quick]). One without any time
/// isn't: how long it takes isn't known.
bool isQuickRecipe({required Duration working, required Duration waiting}) {
  final total = working + waiting;
  return total > Duration.zero && total <= quickRecipeLimit;
}

/// A recipe search. All parts must match.
@freezed
abstract class RecipeQuery with _$RecipeQuery {
  const factory RecipeQuery({
    /// Free text. Which fields it searches is the user's Tandoor search
    /// preference; by default only recipe names.
    @Default('') String text,

    /// The recipe contains each of these foods, or one of its child foods.
    @Default({}) Set<int> foodIds,

    /// The recipe has each of these keywords.
    @Default({}) Set<int> keywordIds,

    /// The recipe contains at least one of these foods, or one of their child
    /// foods. Empty means no restriction.
    @Default({}) Set<int> anyFoodIds,

    /// The recipe has at least one of these keywords, or one of their child
    /// keywords. Empty means no restriction.
    @Default({}) Set<int> anyKeywordIds,

    /// The current user rated it at least this, 1 to 5. Tandoor only counts
    /// the user's own cook logs.
    int? minRating,

    /// The current user last cooked it on or before this day (the date part
    /// counts). Tandoor only counts the user's own cook logs.
    DateTime? lastCookedBefore,

    /// The current user never cooked it (no cook log of their own). Wins over
    /// [minTimesCooked].
    @Default(false) bool neverCooked,

    /// The current user cooked it at least this many times, 1 or more.
    int? minTimesCooked,

    /// At most this many of its foods are missing at home, 0 or more: `0` is
    /// "cookable now". Tandoor counts what anyone in the household has on
    /// hand, and substitutes.
    int? maxMissingFoods,

    /// The recipe is in at least one of these books. Empty means no
    /// restriction.
    ///
    /// `RecipeRepository.search` only finds the recipes added to a book; the
    /// `UniversalSearch` also finds those a dynamic book's saved search
    /// finds, with [savedSearchOfBook].
    @Default({}) Set<int> bookIds,

    /// The recipe is found by the saved search of this (dynamic) book,
    /// whether or not it was added to it. Nothing matches if the book has no
    /// saved search. Set by the `UniversalSearch`, not part of a search link.
    int? savedSearchOfBook,

    /// It is a quick recipe ([isQuickRecipe]). Tandoor can't search by time,
    /// so this reads everything the rest of the search finds. Not part of a
    /// saved search.
    @Default(false) bool quick,

    /// It is certainly [Diet.vegan] or [Diet.vegetarian] (vegan recipes are
    /// both), going by how its foods are classified ([dietMatch]). Tandoor
    /// can't search for it, so like [quick] this reads everything the rest of
    /// the search finds. Not part of a saved search.
    Diet? diet,

    /// The user who created the recipe.
    int? createdBy,

    /// The recipe was added on or after this day (the date part counts; on
    /// Tandoor, the day in the server's time zone). Used by the
    /// recommendations; not part of a search link or a saved search.
    DateTime? createdAfter,

    /// The recipe is found by this saved search (a Tandoor `CustomFilter`)
    /// as well. Only for saved searches the filter chips can't show
    /// ([SavedFilter.query] is `null`); the others set the chips instead.
    int? savedFilter,

    /// The order the user chose, `null` for the default ([effectiveSort]).
    /// Doesn't narrow the search.
    RecipeSort? sort,
  }) = _RecipeQuery;

  const RecipeQuery._();

  /// The order of the results: [sort], by default relevance when there is
  /// text and name otherwise. Relevance without text is by name.
  RecipeSort get effectiveSort => switch (sort) {
    null || RecipeSort.relevance when text.trim().isEmpty => RecipeSort.name,
    null => RecipeSort.relevance,
    final sort => sort,
  };

  /// Whether anything narrows the search; an empty query lists all recipes.
  bool get isEmpty =>
      text.trim().isEmpty &&
      foodIds.isEmpty &&
      keywordIds.isEmpty &&
      anyFoodIds.isEmpty &&
      anyKeywordIds.isEmpty &&
      minRating == null &&
      lastCookedBefore == null &&
      !neverCooked &&
      minTimesCooked == null &&
      maxMissingFoods == null &&
      bookIds.isEmpty &&
      savedSearchOfBook == null &&
      !quick &&
      diet == null &&
      createdBy == null &&
      createdAfter == null &&
      savedFilter == null;

  /// What of it a saved search can hold: everything Tandoor can search for,
  /// so not [quick], [diet] and the like.
  RecipeQuery get storable => copyWith(
    text: text.trim(),
    savedSearchOfBook: null,
    quick: false,
    diet: null,
    createdAfter: null,
    savedFilter: null,
  );
}
