import 'package:yumdoor/core/cancellation.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/domain/models/recipe_book.dart';
import 'package:yumdoor/domain/models/recipe_query.dart';
import 'package:yumdoor/domain/models/recipe_summary.dart';
import 'package:yumdoor/domain/models/result_page.dart';
import 'package:yumdoor/domain/models/saved_filter.dart';
import 'package:yumdoor/domain/models/user_ref.dart';
import 'package:yumdoor/domain/repositories/book_repository.dart';
import 'package:yumdoor/domain/repositories/user_repository.dart';
import 'package:yumdoor/domain/services/book_keyword.dart';

/// The saved search that makes the book [id] open.
SavedFilter openSearch(int id, String name) => SavedFilter(
  id: 900 + id,
  name: bookKeywordName(id, name),
  query: RecipeQuery(keywordIds: {800 + id}),
);

/// [BookRepository] for tests, in memory. Set [failure] to make it throw.
/// A dynamic book counts only its [entries]; set [savedSearchCounts] for
/// what its saved search adds.
class FakeBookRepository implements BookRepository {
  /// Holds back [recipeCount] until it completes.
  Future<void>? countGate;

  FakeBookRepository([List<RecipeBook> list = const []]) : list = [...list];

  final List<RecipeBook> list;
  Failure? failure;

  /// Recipe ids per book id.
  final Map<int, Set<int>> entries = {};

  /// Recipes a dynamic book's saved search adds to its entries, by book id.
  final Map<int, int> savedSearchCounts = {};

  /// The recipes [entries] refers to, by recipe id; what [addedRecipes] returns.
  final Map<int, RecipeSummary> summaries = {};

  /// What the saved search of a dynamic book finds, by book id, in order;
  /// what [foundRecipes] returns.
  final Map<int, List<RecipeSummary>> found = {};

  /// Set to make only [foundRecipes] throw.
  Failure? foundFailure;

  /// Set to answer reads as the offline cache would: as last read at this
  /// time.
  DateTime? cachedAt;

  /// The user that creates books.
  UserRef user = const UserRef(id: 1, name: 'Anna');

  void _check() {
    if (failure case final failure?) throw failure;
  }

  RecipeBook _book(int id) => list.firstWhere(
    (book) => book.id == id,
    orElse: () => throw const NotFoundFailure(),
  );

  @override
  Future<RecipeBookList> books() async {
    _check();
    return RecipeBookList(books: [...list], cachedAt: cachedAt);
  }

  @override
  Future<RecipeBook> create({
    required String name,
    String description = '',
    List<UserRef> sharedWith = const [],
    SavedFilter? savedSearch,
  }) async {
    _check();
    final book = RecipeBook(
      id: list.fold(0, (max, book) => book.id > max ? book.id : max) + 1,
      name: name.trim(),
      description: description.trim(),
      owner: user,
      own: true,
      sharedWith: sharedWith,
      savedSearch: savedSearch,
    );
    list.add(book);
    return book;
  }

  @override
  Future<RecipeBook> update(RecipeBook book) async {
    _check();
    final index = list.indexOf(_book(book.id));
    return list[index] = book;
  }

  /// Set to make only [setOpen] throw.
  Failure? openFailure;

  @override
  Future<RecipeBook> setOpen(RecipeBook book, bool open) async {
    _check();
    if (openFailure case final failure?) throw failure;
    final index = list.indexOf(_book(book.id));
    if (!open) {
      (entries[book.id] ??= {}).addAll([
        for (final recipe in found.remove(book.id) ?? <RecipeSummary>[])
          recipe.id,
      ]);
    }
    return list[index] = book.copyWith(
      savedSearch: open ? openSearch(book.id, book.name) : null,
    );
  }

  @override
  Future<void> delete(RecipeBook book) async {
    _check();
    list.remove(_book(book.id));
    entries.remove(book.id);
  }

  @override
  Future<void> add(RecipeBook book, int recipeId) async {
    _check();
    if (_book(book.id).isOpen) {
      (found[book.id] ??= []).add(summaries[recipeId]!);
    } else {
      (entries[book.id] ??= {}).add(recipeId);
    }
  }

  @override
  Future<void> remove(RecipeBook book, int recipeId) async {
    _check();
    if (!book.own && (entries[book.id]?.contains(recipeId) ?? false)) {
      throw const UnauthorizedFailure();
    }
    entries[book.id]?.remove(recipeId);
    if (book.isOpen) found[book.id]?.removeWhere((r) => r.id == recipeId);
  }

  @override
  Future<RecipeBookList> booksContaining(int recipeId) async {
    _check();
    return RecipeBookList(
      books: [
        for (final book in list)
          if ((entries[book.id]?.contains(recipeId) ?? false) ||
              (book.isOpen &&
                  (found[book.id]?.any((r) => r.id == recipeId) ?? false)))
            book,
      ],
      cachedAt: cachedAt,
    );
  }

  @override
  Future<ResultPage<RecipeSummary>> addedRecipes(
    int bookId, {
    int page = 1,
    int pageSize = 25,
  }) async {
    _check();
    _book(bookId);
    return _page(
      [for (final id in entries[bookId] ?? <int>{}) summaries[id]!],
      page,
      pageSize,
    );
  }

  @override
  Future<ResultPage<RecipeSummary>> foundRecipes(
    int bookId, {
    int page = 1,
    int pageSize = 25,
    CancelSignal? cancel,
  }) async {
    _check();
    if (foundFailure case final failure?) throw failure;
    final book = _book(bookId);
    return _page(book.isDynamic ? found[bookId] ?? [] : [], page, pageSize);
  }

  ResultPage<RecipeSummary> _page(
    List<RecipeSummary> all,
    int page,
    int pageSize,
  ) {
    final start = (page - 1) * pageSize;
    if (page > 1 && start >= all.length) throw const NotFoundFailure();
    final end = (start + pageSize).clamp(0, all.length);
    return ResultPage(
      items: all.sublist(start.clamp(0, all.length), end),
      totalCount: all.length,
      hasMore: end < all.length,
      cachedAt: cachedAt,
    );
  }

  @override
  Future<BookRecipeCount> recipeCount(RecipeBook book) async {
    _check();
    await countGate;
    return (
      count:
          (entries[book.id]?.length ?? 0) +
          (book.isOpen
              ? found[book.id]?.length ?? 0
              : book.isDynamic
              ? savedSearchCounts[book.id] ?? 0
              : 0),
      cachedAt: cachedAt,
    );
  }
}

/// [UserRepository] for tests. Set [failure] to make it throw.
class FakeUserRepository implements UserRepository {
  FakeUserRepository([this.list = const [], this.currentId = 1]);

  final List<UserRef> list;
  final int currentId;
  Failure? failure;

  @override
  Future<List<UserRef>> users() async {
    if (failure case final failure?) throw failure;
    return list;
  }

  @override
  Future<int> currentUserId() async {
    if (failure case final failure?) throw failure;
    return currentId;
  }
}
