import 'package:freezed_annotation/freezed_annotation.dart';

import 'saved_filter.dart';
import 'user_ref.dart';

part 'recipe_book.freezed.dart';

/// A recipe book the current user owns or that is shared with them.
///
/// A book works like a playlist: recipes are added to it one by one (its
/// entries). A [savedSearch] makes it dynamic: it then also holds every
/// recipe the saved search finds.
@freezed
abstract class RecipeBook with _$RecipeBook {
  const factory RecipeBook({
    required int id,
    required String name,
    @Default('') String description,

    /// Who created it. Only they can edit or delete it, or remove recipes
    /// from it; the users it is shared with can see it and add recipes.
    required UserRef owner,

    /// Whether the current user is the [owner].
    required bool own,

    /// The users the owner shared it with.
    @Default([]) List<UserRef> sharedWith,

    /// The saved search that makes it dynamic, `null` for a plain book.
    SavedFilter? savedSearch,

    /// Its position among the owner's books, set on Tandoor. The same for
    /// everyone it is shared with.
    @Default(0) int order,
  }) = _RecipeBook;

  const RecipeBook._();

  /// Whether it holds what its [savedSearch] finds, next to its entries.
  bool get isDynamic => savedSearch != null;
}

/// The books the book repository lists.
@freezed
abstract class RecipeBookList with _$RecipeBookList {
  const factory RecipeBookList({
    required List<RecipeBook> books,

    /// When the books were read from the server, if they come from the
    /// offline cache because it can't be reached; `null` for books read just
    /// now.
    DateTime? cachedAt,
  }) = _RecipeBookList;
}
