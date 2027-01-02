import '../../core/cancellation.dart';
import '../../core/failures.dart';
import '../models/recipe_book.dart';
import '../models/recipe_summary.dart';
import '../models/result_page.dart';
import '../models/saved_filter.dart';
import '../models/user_ref.dart';

/// Recipe books of the current user. Methods throw a [Failure].
///
/// Books work like playlists: recipes are added to a book directly, as its
/// entries; a saved search only makes a book dynamic
/// (docs/TANDOOR_API.md#recipe-books).
abstract interface class BookRepository {
  /// Every book the user owns or that is shared with them, in the order the
  /// owners gave them on Tandoor. Offline, the books as last read, if they
  /// were ([RecipeBookList.cachedAt]).
  Future<RecipeBookList> books();

  /// Creates a book of the user's own. [savedSearch] makes it dynamic. If it
  /// can't be attached (deleted meanwhile, or the connection dropped and the
  /// book couldn't be deleted again), the book is returned plain.
  Future<RecipeBook> create({
    required String name,
    String description = '',
    List<UserRef> sharedWith = const [],
    SavedFilter? savedSearch,
  });

  /// Saves [book]'s name, description, users it is shared with and saved
  /// search (`null` makes it a plain book again). Only the owner can. A saved
  /// search deleted meanwhile is left out, as Tandoor did when it was
  /// deleted; the result shows what was saved.
  Future<RecipeBook> update(RecipeBook book);

  /// Opens [book], one of the user's own, for everyone it is shared with to
  /// add and remove recipes, or closes it again. Opening replaces its saved
  /// search; closing keeps its recipes, as entries.
  ///
  /// If it fails part way, trying again finishes it.
  Future<RecipeBook> setOpen(RecipeBook book, bool open);

  /// Deletes a book of the user's own, with its entries. Its saved search
  /// stays, unless it is that of an open book.
  Future<void> delete(RecipeBook book);

  /// Adds the recipe [recipeId] to [book]. Only the owner can, or for an open
  /// book everyone; a recipe already in it stays there once.
  Future<void> add(RecipeBook book, int recipeId);

  /// Removes the recipe [recipeId] from [book]. Only the owner can, or for an
  /// open book everyone; what the owner added before it was open only they
  /// can remove ([UnauthorizedFailure]). A recipe that isn't in it is no
  /// error. What a saved search the owner chose finds can't be removed.
  Future<void> remove(RecipeBook book, int recipeId);

  /// The books the recipe [recipeId] was added to, in the order of [books].
  /// Books that only a saved search the owner chose puts it in aren't
  /// included. Offline, as last read for this recipe, if they were
  /// ([RecipeBookList.cachedAt]).
  Future<RecipeBookList> booksContaining(int recipeId);

  /// The recipes added to the book [bookId], one page at a time, in the order
  /// they were added (oldest first). What a dynamic book's saved search finds
  /// isn't included. Fails with a [NotFoundFailure] for a page past the end;
  /// ask for the next page only while [ResultPage.hasMore]. Offline, a page
  /// of a book opened before as last read, if it was
  /// ([ResultPage.cachedAt]).
  Future<ResultPage<RecipeSummary>> addedRecipes(
    int bookId, {
    int page = 1,
    int pageSize = 25,
  });

  /// The recipes the saved search of the dynamic book [bookId] finds,
  /// whether or not they were added to it, one page at a time, by name.
  /// Nothing for a book without a saved search. Paged and stored for offline
  /// use like [addedRecipes].
  Future<ResultPage<RecipeSummary>> foundRecipes(
    int bookId, {
    int page = 1,
    int pageSize = 25,
    CancelSignal? cancel,
  });

  /// How many recipes [book] holds: its entries, plus for a dynamic book
  /// what its saved search finds, each recipe once. Only recipes the user
  /// can see count. Whether [book] is dynamic is taken from [book] as
  /// passed in; its saved search is read anew. Offline, the count as last
  /// read, if it was, with when that was (`cachedAt`, `null` for a count
  /// read just now).
  Future<BookRecipeCount> recipeCount(RecipeBook book);
}

/// How many recipes a book holds ([BookRepository.recipeCount]), and when
/// that was read if it comes from the offline cache.
typedef BookRecipeCount = ({int count, DateTime? cachedAt});
