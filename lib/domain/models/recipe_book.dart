import 'package:freezed_annotation/freezed_annotation.dart';

import '../services/book_keyword.dart';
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

    /// Who created it. Only they can edit or delete it. The users it is
    /// shared with can see it, and change its recipes if it [isOpen].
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

  /// The keyword that puts a recipe into the book, if it is open: its saved
  /// search is then one Yumdoor made, for just this keyword.
  int? get openKeywordId => switch (savedSearch) {
    SavedFilter(:final name, :final query?)
        when bookIdOfKeyword(name) == id && query.keywordIds.length == 1 =>
      query.keywordIds.single,
    _ => null,
  };

  /// Whether not only the [owner] can add and remove recipes.
  bool get isOpen => openKeywordId != null;

  /// Whether the current user can add recipes.
  bool get canAdd => own || isOpen;

  /// The saved search the owner chose; not the one of an open book.
  SavedFilter? get chosenSearch => isOpen ? null : savedSearch;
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
