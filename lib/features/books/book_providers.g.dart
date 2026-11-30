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
