// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'book_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The books the user owns or that are shared with them, in the order
/// Tandoor gives.
///
/// Failures are shown with a retry button instead of retrying on their own.

@ProviderFor(books)
final booksProvider = BooksProvider._();

/// The books the user owns or that are shared with them, in the order
/// Tandoor gives.
///
/// Failures are shown with a retry button instead of retrying on their own.

final class BooksProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<RecipeBook>>,
          List<RecipeBook>,
          FutureOr<List<RecipeBook>>
        >
    with $FutureModifier<List<RecipeBook>>, $FutureProvider<List<RecipeBook>> {
  /// The books the user owns or that are shared with them, in the order
  /// Tandoor gives.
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
  $FutureProviderElement<List<RecipeBook>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<RecipeBook>> create(Ref ref) {
    return books(ref);
  }
}

String _$booksHash() => r'503a1f2d0d1b9971dfa71586bcd39d1d0459018b';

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

String _$bookRecipeCountHash() => r'482d8a25b60b8cd43d7dd72ddb53a787a4785cc3';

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

String _$bookRecipesHash() => r'590855374ee0144f20ddebecb995b7c7838c8644';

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
