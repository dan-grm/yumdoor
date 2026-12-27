// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'book_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The books the user owns or that are shared with them, in the order
/// Tandoor gives; offline, as last read, if they were
/// ([RecipeBookList.cachedAt]).
///
/// Failures are shown with a retry button instead of retrying on their own.

@ProviderFor(books)
final booksProvider = BooksProvider._();

/// The books the user owns or that are shared with them, in the order
/// Tandoor gives; offline, as last read, if they were
/// ([RecipeBookList.cachedAt]).
///
/// Failures are shown with a retry button instead of retrying on their own.

final class BooksProvider
    extends
        $FunctionalProvider<
          AsyncValue<RecipeBookList>,
          RecipeBookList,
          FutureOr<RecipeBookList>
        >
    with $FutureModifier<RecipeBookList>, $FutureProvider<RecipeBookList> {
  /// The books the user owns or that are shared with them, in the order
  /// Tandoor gives; offline, as last read, if they were
  /// ([RecipeBookList.cachedAt]).
  ///
  /// Failures are shown with a retry button instead of retrying on their own.
  BooksProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'booksProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$booksHash();

  @$internal
  @override
  $FutureProviderElement<RecipeBookList> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<RecipeBookList> create(Ref ref) {
    return books(ref);
  }
}

String _$booksHash() => r'a7f277d267b8c44e610a54fc64b664aa9335ffb6';

/// The ids of the recipes stored for offline use, to tell which recipes of
/// a book shown from the offline cache open. Read when such a book is shown.

@ProviderFor(storedRecipeIds)
final storedRecipeIdsProvider = StoredRecipeIdsProvider._();

/// The ids of the recipes stored for offline use, to tell which recipes of
/// a book shown from the offline cache open. Read when such a book is shown.

final class StoredRecipeIdsProvider
    extends
        $FunctionalProvider<AsyncValue<Set<int>>, Set<int>, FutureOr<Set<int>>>
    with $FutureModifier<Set<int>>, $FutureProvider<Set<int>> {
  /// The ids of the recipes stored for offline use, to tell which recipes of
  /// a book shown from the offline cache open. Read when such a book is shown.
  StoredRecipeIdsProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'storedRecipeIdsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$storedRecipeIdsHash();

  @$internal
  @override
  $FutureProviderElement<Set<int>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Set<int>> create(Ref ref) {
    return storedRecipeIds(ref);
  }
}

String _$storedRecipeIdsHash() => r'97a508b2731d6ca94412f16306d75ea148688661';

/// How many recipes [book] holds. Read per tile, when it is built, so a
/// long list of books doesn't start all its counts at once; kept while the
/// tile scrolls out of view, and read again by pull to refresh.

@ProviderFor(bookRecipeCount)
final bookRecipeCountProvider = BookRecipeCountFamily._();

/// How many recipes [book] holds. Read per tile, when it is built, so a
/// long list of books doesn't start all its counts at once; kept while the
/// tile scrolls out of view, and read again by pull to refresh.

final class BookRecipeCountProvider
    extends $FunctionalProvider<AsyncValue<int>, int, FutureOr<int>>
    with $FutureModifier<int>, $FutureProvider<int> {
  /// How many recipes [book] holds. Read per tile, when it is built, so a
  /// long list of books doesn't start all its counts at once; kept while the
  /// tile scrolls out of view, and read again by pull to refresh.
  BookRecipeCountProvider._({
    required BookRecipeCountFamily super.from,
    required RecipeBook super.argument,
  }) : super(
         retry: _noRetry,
         name: r'bookRecipeCountProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$bookRecipeCountHash();

  @override
  String toString() {
    return r'bookRecipeCountProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<int> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<int> create(Ref ref) {
    final argument = this.argument as RecipeBook;
    return bookRecipeCount(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is BookRecipeCountProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$bookRecipeCountHash() => r'1858014abfc8178e88722aec7b88850715c24cbe';

/// How many recipes [book] holds. Read per tile, when it is built, so a
/// long list of books doesn't start all its counts at once; kept while the
/// tile scrolls out of view, and read again by pull to refresh.

final class BookRecipeCountFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<int>, RecipeBook> {
  BookRecipeCountFamily._()
    : super(
        retry: _noRetry,
        name: r'bookRecipeCountProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// How many recipes [book] holds. Read per tile, when it is built, so a
  /// long list of books doesn't start all its counts at once; kept while the
  /// tile scrolls out of view, and read again by pull to refresh.

  BookRecipeCountProvider call(RecipeBook book) =>
      BookRecipeCountProvider._(argument: book, from: this);

  @override
  String toString() => r'bookRecipeCountProvider';
}

/// The books the recipe [recipeId] was added to; offline, as last read, if
/// they were ([RecipeBookList.cachedAt]). Not the dynamic books whose saved
/// search finds it.

@ProviderFor(booksOfRecipe)
final booksOfRecipeProvider = BooksOfRecipeFamily._();

/// The books the recipe [recipeId] was added to; offline, as last read, if
/// they were ([RecipeBookList.cachedAt]). Not the dynamic books whose saved
/// search finds it.

final class BooksOfRecipeProvider
    extends
        $FunctionalProvider<
          AsyncValue<RecipeBookList>,
          RecipeBookList,
          FutureOr<RecipeBookList>
        >
    with $FutureModifier<RecipeBookList>, $FutureProvider<RecipeBookList> {
  /// The books the recipe [recipeId] was added to; offline, as last read, if
  /// they were ([RecipeBookList.cachedAt]). Not the dynamic books whose saved
  /// search finds it.
  BooksOfRecipeProvider._({
    required BooksOfRecipeFamily super.from,
    required int super.argument,
  }) : super(
         retry: _noRetry,
         name: r'booksOfRecipeProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$booksOfRecipeHash();

  @override
  String toString() {
    return r'booksOfRecipeProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<RecipeBookList> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<RecipeBookList> create(Ref ref) {
    final argument = this.argument as int;
    return booksOfRecipe(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is BooksOfRecipeProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$booksOfRecipeHash() => r'ee864732643eace37e58c41ed2738bb17c3ca507';

/// The books the recipe [recipeId] was added to; offline, as last read, if
/// they were ([RecipeBookList.cachedAt]). Not the dynamic books whose saved
/// search finds it.

final class BooksOfRecipeFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<RecipeBookList>, int> {
  BooksOfRecipeFamily._()
    : super(
        retry: _noRetry,
        name: r'booksOfRecipeProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The books the recipe [recipeId] was added to; offline, as last read, if
  /// they were ([RecipeBookList.cachedAt]). Not the dynamic books whose saved
  /// search finds it.

  BooksOfRecipeProvider call(int recipeId) =>
      BooksOfRecipeProvider._(argument: recipeId, from: this);

  @override
  String toString() => r'booksOfRecipeProvider';
}

/// Pictures of the first recipes of [book] that have one, up to
/// [bookCoverCount]. Reads the pages the book's screen reads, so they come
/// from its offline copy, too.

@ProviderFor(bookCovers)
final bookCoversProvider = BookCoversFamily._();

/// Pictures of the first recipes of [book] that have one, up to
/// [bookCoverCount]. Reads the pages the book's screen reads, so they come
/// from its offline copy, too.

final class BookCoversProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Uri>>,
          List<Uri>,
          FutureOr<List<Uri>>
        >
    with $FutureModifier<List<Uri>>, $FutureProvider<List<Uri>> {
  /// Pictures of the first recipes of [book] that have one, up to
  /// [bookCoverCount]. Reads the pages the book's screen reads, so they come
  /// from its offline copy, too.
  BookCoversProvider._({
    required BookCoversFamily super.from,
    required RecipeBook super.argument,
  }) : super(
         retry: _noRetry,
         name: r'bookCoversProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$bookCoversHash();

  @override
  String toString() {
    return r'bookCoversProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<Uri>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<List<Uri>> create(Ref ref) {
    final argument = this.argument as RecipeBook;
    return bookCovers(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is BookCoversProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$bookCoversHash() => r'4bf80cfc7678a273f4e55ad0ba349163d2349617';

/// Pictures of the first recipes of [book] that have one, up to
/// [bookCoverCount]. Reads the pages the book's screen reads, so they come
/// from its offline copy, too.

final class BookCoversFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<Uri>>, RecipeBook> {
  BookCoversFamily._()
    : super(
        retry: _noRetry,
        name: r'bookCoversProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// Pictures of the first recipes of [book] that have one, up to
  /// [bookCoverCount]. Reads the pages the book's screen reads, so they come
  /// from its offline copy, too.

  BookCoversProvider call(RecipeBook book) =>
      BookCoversProvider._(argument: book, from: this);

  @override
  String toString() => r'bookCoversProvider';
}

/// The ids of all recipes added to the book [bookId], as opposed to those only
/// its saved search finds. For recipes found by a search, which doesn't say.

@ProviderFor(bookEntryIds)
final bookEntryIdsProvider = BookEntryIdsFamily._();

/// The ids of all recipes added to the book [bookId], as opposed to those only
/// its saved search finds. For recipes found by a search, which doesn't say.

final class BookEntryIdsProvider
    extends
        $FunctionalProvider<AsyncValue<Set<int>>, Set<int>, FutureOr<Set<int>>>
    with $FutureModifier<Set<int>>, $FutureProvider<Set<int>> {
  /// The ids of all recipes added to the book [bookId], as opposed to those only
  /// its saved search finds. For recipes found by a search, which doesn't say.
  BookEntryIdsProvider._({
    required BookEntryIdsFamily super.from,
    required int super.argument,
  }) : super(
         retry: _noRetry,
         name: r'bookEntryIdsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$bookEntryIdsHash();

  @override
  String toString() {
    return r'bookEntryIdsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Set<int>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Set<int>> create(Ref ref) {
    final argument = this.argument as int;
    return bookEntryIds(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is BookEntryIdsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$bookEntryIdsHash() => r'462930716083d23df8ca81000dd2f22390146a66';

/// The ids of all recipes added to the book [bookId], as opposed to those only
/// its saved search finds. For recipes found by a search, which doesn't say.

final class BookEntryIdsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Set<int>>, int> {
  BookEntryIdsFamily._()
    : super(
        retry: _noRetry,
        name: r'bookEntryIdsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The ids of all recipes added to the book [bookId], as opposed to those only
  /// its saved search finds. For recipes found by a search, which doesn't say.

  BookEntryIdsProvider call(int bookId) =>
      BookEntryIdsProvider._(argument: bookId, from: this);

  @override
  String toString() => r'bookEntryIdsProvider';
}

/// The ids of all recipes the saved search of the book [bookId] finds, added
/// to it or not; none for a book without one.

@ProviderFor(bookFoundIds)
final bookFoundIdsProvider = BookFoundIdsFamily._();

/// The ids of all recipes the saved search of the book [bookId] finds, added
/// to it or not; none for a book without one.

final class BookFoundIdsProvider
    extends
        $FunctionalProvider<AsyncValue<Set<int>>, Set<int>, FutureOr<Set<int>>>
    with $FutureModifier<Set<int>>, $FutureProvider<Set<int>> {
  /// The ids of all recipes the saved search of the book [bookId] finds, added
  /// to it or not; none for a book without one.
  BookFoundIdsProvider._({
    required BookFoundIdsFamily super.from,
    required int super.argument,
  }) : super(
         retry: _noRetry,
         name: r'bookFoundIdsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$bookFoundIdsHash();

  @override
  String toString() {
    return r'bookFoundIdsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Set<int>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Set<int>> create(Ref ref) {
    final argument = this.argument as int;
    return bookFoundIds(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is BookFoundIdsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$bookFoundIdsHash() => r'46ef98df9005d60824873737bf7bb91713385507';

/// The ids of all recipes the saved search of the book [bookId] finds, added
/// to it or not; none for a book without one.

final class BookFoundIdsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Set<int>>, int> {
  BookFoundIdsFamily._()
    : super(
        retry: _noRetry,
        name: r'bookFoundIdsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The ids of all recipes the saved search of the book [bookId] finds, added
  /// to it or not; none for a book without one.

  BookFoundIdsProvider call(int bookId) =>
      BookFoundIdsProvider._(argument: bookId, from: this);

  @override
  String toString() => r'bookFoundIdsProvider';
}

/// The recipes of [book], one page at a time: first the ones added to it, in
/// the order they were added, then, for a dynamic book, those its saved
/// search finds (by name) that weren't added.
///
/// A page is [searchPageSize] recipes or a little more; where the saved
/// search finds recipes that were added too, those are left out.

@ProviderFor(BookRecipes)
final bookRecipesProvider = BookRecipesFamily._();

/// The recipes of [book], one page at a time: first the ones added to it, in
/// the order they were added, then, for a dynamic book, those its saved
/// search finds (by name) that weren't added.
///
/// A page is [searchPageSize] recipes or a little more; where the saved
/// search finds recipes that were added too, those are left out.
final class BookRecipesProvider
    extends $AsyncNotifierProvider<BookRecipes, BookRecipesState> {
  /// The recipes of [book], one page at a time: first the ones added to it, in
  /// the order they were added, then, for a dynamic book, those its saved
  /// search finds (by name) that weren't added.
  ///
  /// A page is [searchPageSize] recipes or a little more; where the saved
  /// search finds recipes that were added too, those are left out.
  BookRecipesProvider._({
    required BookRecipesFamily super.from,
    required RecipeBook super.argument,
  }) : super(
         retry: _noRetry,
         name: r'bookRecipesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$bookRecipesHash();

  @override
  String toString() {
    return r'bookRecipesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  BookRecipes create() => BookRecipes();

  @override
  bool operator ==(Object other) {
    return other is BookRecipesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$bookRecipesHash() => r'45ad76def54f188b6a766a42d7f93363a5c3d502';

/// The recipes of [book], one page at a time: first the ones added to it, in
/// the order they were added, then, for a dynamic book, those its saved
/// search finds (by name) that weren't added.
///
/// A page is [searchPageSize] recipes or a little more; where the saved
/// search finds recipes that were added too, those are left out.

final class BookRecipesFamily extends $Family
    with
        $ClassFamilyOverride<
          BookRecipes,
          AsyncValue<BookRecipesState>,
          BookRecipesState,
          FutureOr<BookRecipesState>,
          RecipeBook
        > {
  BookRecipesFamily._()
    : super(
        retry: _noRetry,
        name: r'bookRecipesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The recipes of [book], one page at a time: first the ones added to it, in
  /// the order they were added, then, for a dynamic book, those its saved
  /// search finds (by name) that weren't added.
  ///
  /// A page is [searchPageSize] recipes or a little more; where the saved
  /// search finds recipes that were added too, those are left out.

  BookRecipesProvider call(RecipeBook book) =>
      BookRecipesProvider._(argument: book, from: this);

  @override
  String toString() => r'bookRecipesProvider';
}

/// The recipes of [book], one page at a time: first the ones added to it, in
/// the order they were added, then, for a dynamic book, those its saved
/// search finds (by name) that weren't added.
///
/// A page is [searchPageSize] recipes or a little more; where the saved
/// search finds recipes that were added too, those are left out.

abstract class _$BookRecipes extends $AsyncNotifier<BookRecipesState> {
  late final _$args = ref.$arg as RecipeBook;
  RecipeBook get book => _$args;

  FutureOr<BookRecipesState> build(RecipeBook book);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<BookRecipesState>, BookRecipesState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<BookRecipesState>, BookRecipesState>,
              AsyncValue<BookRecipesState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
