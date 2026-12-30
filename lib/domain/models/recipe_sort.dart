/// How search results are ordered.
///
/// By how often a recipe was cooked isn't offered yet; Tandoor calls it
/// `favorite` (docs/TANDOOR_API.md#recipe-search).
enum RecipeSort {
  /// Best match for the search text first; by name without text.
  relevance,

  /// Alphabetically.
  name,

  /// Most recently cooked by the current user first, never cooked last.
  lastCooked,

  /// Best rated by the current user first, unrated last.
  rating,

  /// Most recently created first.
  newest,

  /// Most recently viewed by the current user first, never viewed last.
  recentlyViewed,

  /// A random order.
  random,
}
