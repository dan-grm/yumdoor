import 'package:freezed_annotation/freezed_annotation.dart';

import 'recipe_query.dart';

part 'result_page.freezed.dart';

/// One page of a paginated result.
@freezed
abstract class ResultPage<T> with _$ResultPage<T> {
  const factory ResultPage({
    required List<T> items,

    /// The number of results over all pages.
    required int totalCount,

    /// Whether there is a next page. Requesting a page past the end fails.
    required bool hasMore,

    /// The server couldn't be reached, so these come from the offline cache:
    /// only recipes opened before, matched less precisely than the server
    /// would.
    @Default(false) bool fromCache,

    /// When the page was read from the server, if it is a page stored for
    /// offline use that answers because the server can't be reached; `null`
    /// for a page read just now. Unlike [fromCache], the page is as the
    /// server sent it.
    DateTime? cachedAt,

    /// The ids of the recipes that aren't in the results because it isn't
    /// known whether they suit [RecipeQuery.diet]: not every food of theirs
    /// is classified. Also those of the pages before.
    @Default({}) Set<int> unclear,
  }) = _ResultPage<T>;
}
