/// How search results are ordered.
enum RecipeSort {
  /// Best match for the search text first; by name without text.
  relevance,

  /// Alphabetically.
  name,

  /// Most recently cooked by the current user first, never cooked last.
  lastCooked,

  /// Most often cooked by the current user first, never cooked last.
  mostCooked,

  /// Best rated by the current user first, unrated last.
  rating,

  /// Most recently created first.
  newest,

  /// Most recently viewed by the current user first, never viewed last.
  recentlyViewed,

  /// A random order.
  random,
}
