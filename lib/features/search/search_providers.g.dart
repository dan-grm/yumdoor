// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'search_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Searches names, ingredients and keywords at once.

@ProviderFor(universalSearch)
final universalSearchProvider = UniversalSearchProvider._();

/// Searches names, ingredients and keywords at once.

final class UniversalSearchProvider
    extends
        $FunctionalProvider<UniversalSearch, UniversalSearch, UniversalSearch>
    with $Provider<UniversalSearch> {
  /// Searches names, ingredients and keywords at once.
  UniversalSearchProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'universalSearchProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$universalSearchHash();

  @$internal
  @override
  $ProviderElement<UniversalSearch> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  UniversalSearch create(Ref ref) {
    return universalSearch(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UniversalSearch value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UniversalSearch>(value),
    );
  }
}

String _$universalSearchHash() => r'0043dfc16b9c91bf5baa6f90515998f9c27c6e4d';

/// Changes whenever recipes were added to or removed from a book
/// (`bookContentsChanged`), so searches in books run again.

@ProviderFor(bookContents)
final bookContentsProvider = BookContentsProvider._();

/// Changes whenever recipes were added to or removed from a book
/// (`bookContentsChanged`), so searches in books run again.

final class BookContentsProvider
    extends $FunctionalProvider<Object, Object, Object>
    with $Provider<Object> {
  /// Changes whenever recipes were added to or removed from a book
  /// (`bookContentsChanged`), so searches in books run again.
  BookContentsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'bookContentsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$bookContentsHash();

  @$internal
  @override
  $ProviderElement<Object> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Object create(Ref ref) {
    return bookContents(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Object value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Object>(value),
    );
  }
}

String _$bookContentsHash() => r'44ad08f9b05a618c914d8ca5905cfa5e8a50db40';

/// Results for [query], one page at a time.
///
/// A new query is a new provider; the old one is disposed and its requests
/// cancelled, so a slow answer to an old query can't replace a newer one.

@ProviderFor(SearchResults)
final searchResultsProvider = SearchResultsFamily._();

/// Results for [query], one page at a time.
///
/// A new query is a new provider; the old one is disposed and its requests
/// cancelled, so a slow answer to an old query can't replace a newer one.
final class SearchResultsProvider
    extends $AsyncNotifierProvider<SearchResults, RecipeResults> {
  /// Results for [query], one page at a time.
  ///
  /// A new query is a new provider; the old one is disposed and its requests
  /// cancelled, so a slow answer to an old query can't replace a newer one.
  SearchResultsProvider._({
    required SearchResultsFamily super.from,
    required (RecipeQuery, {bool forBook}) super.argument,
  }) : super(
         retry: _noRetry,
         name: r'searchResultsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$searchResultsHash();

  @override
  String toString() {
    return r'searchResultsProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  SearchResults create() => SearchResults();

  @override
  bool operator ==(Object other) {
    return other is SearchResultsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$searchResultsHash() => r'9d6116be8beaa577afd97c10afd0c6137ddd7f3c';

/// Results for [query], one page at a time.
///
/// A new query is a new provider; the old one is disposed and its requests
/// cancelled, so a slow answer to an old query can't replace a newer one.

final class SearchResultsFamily extends $Family
    with
        $ClassFamilyOverride<
          SearchResults,
          AsyncValue<RecipeResults>,
          RecipeResults,
          FutureOr<RecipeResults>,
          (RecipeQuery, {bool forBook})
        > {
  SearchResultsFamily._()
    : super(
        retry: _noRetry,
        name: r'searchResultsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Results for [query], one page at a time.
  ///
  /// A new query is a new provider; the old one is disposed and its requests
  /// cancelled, so a slow answer to an old query can't replace a newer one.

  SearchResultsProvider call(RecipeQuery query, {bool forBook = false}) =>
      SearchResultsProvider._(argument: (query, forBook: forBook), from: this);

  @override
  String toString() => r'searchResultsProvider';
}

/// Results for [query], one page at a time.
///
/// A new query is a new provider; the old one is disposed and its requests
/// cancelled, so a slow answer to an old query can't replace a newer one.

abstract class _$SearchResults extends $AsyncNotifier<RecipeResults> {
  late final _$args = ref.$arg as (RecipeQuery, {bool forBook});
  RecipeQuery get query => _$args.$1;
  bool get forBook => _$args.forBook;

  FutureOr<RecipeResults> build(RecipeQuery query, {bool forBook = false});
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<RecipeResults>, RecipeResults>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<RecipeResults>, RecipeResults>,
              AsyncValue<RecipeResults>,
              Object?,
              Object?
            >;
    return element.handleCreate(
      ref,
      () => build(_$args.$1, forBook: _$args.forBook),
    );
  }
}

/// A food by id, for the label of a filter chip opened from a link.

@ProviderFor(food)
final foodProvider = FoodFamily._();

/// A food by id, for the label of a filter chip opened from a link.

final class FoodProvider
    extends $FunctionalProvider<AsyncValue<Food>, Food, FutureOr<Food>>
    with $FutureModifier<Food>, $FutureProvider<Food> {
  /// A food by id, for the label of a filter chip opened from a link.
  FoodProvider._({required FoodFamily super.from, required int super.argument})
    : super(
        retry: _noRetry,
        name: r'foodProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$foodHash();

  @override
  String toString() {
    return r'foodProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Food> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Food> create(Ref ref) {
    final argument = this.argument as int;
    return food(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is FoodProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$foodHash() => r'762f6ecdc95c5ecaf7dc77489c78ddcb51440cb3';

/// A food by id, for the label of a filter chip opened from a link.

final class FoodFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Food>, int> {
  FoodFamily._()
    : super(
        retry: _noRetry,
        name: r'foodProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// A food by id, for the label of a filter chip opened from a link.

  FoodProvider call(int id) => FoodProvider._(argument: id, from: this);

  @override
  String toString() => r'foodProvider';
}

/// A keyword by id, for the label of a filter chip opened from a link.

@ProviderFor(keyword)
final keywordProvider = KeywordFamily._();

/// A keyword by id, for the label of a filter chip opened from a link.

final class KeywordProvider
    extends $FunctionalProvider<AsyncValue<Keyword>, Keyword, FutureOr<Keyword>>
    with $FutureModifier<Keyword>, $FutureProvider<Keyword> {
  /// A keyword by id, for the label of a filter chip opened from a link.
  KeywordProvider._({
    required KeywordFamily super.from,
    required int super.argument,
  }) : super(
         retry: _noRetry,
         name: r'keywordProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$keywordHash();

  @override
  String toString() {
    return r'keywordProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Keyword> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Keyword> create(Ref ref) {
    final argument = this.argument as int;
    return keyword(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is KeywordProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$keywordHash() => r'26ff0886636db41dd02ad49ddeba50d472dcca7a';

/// A keyword by id, for the label of a filter chip opened from a link.

final class KeywordFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Keyword>, int> {
  KeywordFamily._()
    : super(
        retry: _noRetry,
        name: r'keywordProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// A keyword by id, for the label of a filter chip opened from a link.

  KeywordProvider call(int id) => KeywordProvider._(argument: id, from: this);

  @override
  String toString() => r'keywordProvider';
}

/// All foods or keywords matching what was typed, one page at a time.

@ProviderFor(FilterOptions)
final filterOptionsProvider = FilterOptionsFamily._();

/// All foods or keywords matching what was typed, one page at a time.
final class FilterOptionsProvider
    extends $AsyncNotifierProvider<FilterOptions, FilterOptionList> {
  /// All foods or keywords matching what was typed, one page at a time.
  FilterOptionsProvider._({
    required FilterOptionsFamily super.from,
    required (FilterKind, String) super.argument,
  }) : super(
         retry: _noRetry,
         name: r'filterOptionsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$filterOptionsHash();

  @override
  String toString() {
    return r'filterOptionsProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  FilterOptions create() => FilterOptions();

  @override
  bool operator ==(Object other) {
    return other is FilterOptionsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$filterOptionsHash() => r'2e266fc77850b8d22a52961e298bb0d10f71684b';

/// All foods or keywords matching what was typed, one page at a time.

final class FilterOptionsFamily extends $Family
    with
        $ClassFamilyOverride<
          FilterOptions,
          AsyncValue<FilterOptionList>,
          FilterOptionList,
          FutureOr<FilterOptionList>,
          (FilterKind, String)
        > {
  FilterOptionsFamily._()
    : super(
        retry: _noRetry,
        name: r'filterOptionsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// All foods or keywords matching what was typed, one page at a time.

  FilterOptionsProvider call(FilterKind kind, String query) =>
      FilterOptionsProvider._(argument: (kind, query), from: this);

  @override
  String toString() => r'filterOptionsProvider';
}

/// All foods or keywords matching what was typed, one page at a time.

abstract class _$FilterOptions extends $AsyncNotifier<FilterOptionList> {
  late final _$args = ref.$arg as (FilterKind, String);
  FilterKind get kind => _$args.$1;
  String get query => _$args.$2;

  FutureOr<FilterOptionList> build(FilterKind kind, String query);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<FilterOptionList>, FilterOptionList>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<FilterOptionList>, FilterOptionList>,
              AsyncValue<FilterOptionList>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args.$1, _$args.$2));
  }
}

/// Foods matching what was typed into the food picker.

@ProviderFor(foodSuggestions)
final foodSuggestionsProvider = FoodSuggestionsFamily._();

/// Foods matching what was typed into the food picker.

final class FoodSuggestionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Food>>,
          List<Food>,
          FutureOr<List<Food>>
        >
    with $FutureModifier<List<Food>>, $FutureProvider<List<Food>> {
  /// Foods matching what was typed into the food picker.
  FoodSuggestionsProvider._({
    required FoodSuggestionsFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noRetry,
         name: r'foodSuggestionsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$foodSuggestionsHash();

  @override
  String toString() {
    return r'foodSuggestionsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<Food>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<List<Food>> create(Ref ref) {
    final argument = this.argument as String;
    return foodSuggestions(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is FoodSuggestionsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$foodSuggestionsHash() => r'1cb42b51719eeb853df8a16f046f809c9d330f9a';

/// Foods matching what was typed into the food picker.

final class FoodSuggestionsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<Food>>, String> {
  FoodSuggestionsFamily._()
    : super(
        retry: _noRetry,
        name: r'foodSuggestionsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Foods matching what was typed into the food picker.

  FoodSuggestionsProvider call(String query) =>
      FoodSuggestionsProvider._(argument: query, from: this);

  @override
  String toString() => r'foodSuggestionsProvider';
}

/// Foods and shopping items matching what was typed into the shopping
/// list's food picker, without the group of the shopping items itself.
///
/// Below those with the whole text in their name come those with one of its
/// words, the longest word first: "Dose Tomatenstücke" also finds
/// "Tomatenstücke".

@ProviderFor(itemSuggestions)
final itemSuggestionsProvider = ItemSuggestionsFamily._();

/// Foods and shopping items matching what was typed into the shopping
/// list's food picker, without the group of the shopping items itself.
///
/// Below those with the whole text in their name come those with one of its
/// words, the longest word first: "Dose Tomatenstücke" also finds
/// "Tomatenstücke".

final class ItemSuggestionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ItemFood>>,
          List<ItemFood>,
          FutureOr<List<ItemFood>>
        >
    with $FutureModifier<List<ItemFood>>, $FutureProvider<List<ItemFood>> {
  /// Foods and shopping items matching what was typed into the shopping
  /// list's food picker, without the group of the shopping items itself.
  ///
  /// Below those with the whole text in their name come those with one of its
  /// words, the longest word first: "Dose Tomatenstücke" also finds
  /// "Tomatenstücke".
  ItemSuggestionsProvider._({
    required ItemSuggestionsFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noRetry,
         name: r'itemSuggestionsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$itemSuggestionsHash();

  @override
  String toString() {
    return r'itemSuggestionsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<ItemFood>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ItemFood>> create(Ref ref) {
    final argument = this.argument as String;
    return itemSuggestions(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ItemSuggestionsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$itemSuggestionsHash() => r'ca5f68af9402bdf47d7aa1cdcca6b731f9bbd2b8';

/// Foods and shopping items matching what was typed into the shopping
/// list's food picker, without the group of the shopping items itself.
///
/// Below those with the whole text in their name come those with one of its
/// words, the longest word first: "Dose Tomatenstücke" also finds
/// "Tomatenstücke".

final class ItemSuggestionsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<ItemFood>>, String> {
  ItemSuggestionsFamily._()
    : super(
        retry: _noRetry,
        name: r'itemSuggestionsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Foods and shopping items matching what was typed into the shopping
  /// list's food picker, without the group of the shopping items itself.
  ///
  /// Below those with the whole text in their name come those with one of its
  /// words, the longest word first: "Dose Tomatenstücke" also finds
  /// "Tomatenstücke".

  ItemSuggestionsProvider call(String query) =>
      ItemSuggestionsProvider._(argument: query, from: this);

  @override
  String toString() => r'itemSuggestionsProvider';
}

/// Keywords matching what was typed into the keyword picker.

@ProviderFor(keywordSuggestions)
final keywordSuggestionsProvider = KeywordSuggestionsFamily._();

/// Keywords matching what was typed into the keyword picker.

final class KeywordSuggestionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Keyword>>,
          List<Keyword>,
          FutureOr<List<Keyword>>
        >
    with $FutureModifier<List<Keyword>>, $FutureProvider<List<Keyword>> {
  /// Keywords matching what was typed into the keyword picker.
  KeywordSuggestionsProvider._({
    required KeywordSuggestionsFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noRetry,
         name: r'keywordSuggestionsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$keywordSuggestionsHash();

  @override
  String toString() {
    return r'keywordSuggestionsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<Keyword>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Keyword>> create(Ref ref) {
    final argument = this.argument as String;
    return keywordSuggestions(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is KeywordSuggestionsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$keywordSuggestionsHash() =>
    r'a0344170a94ffec10f0b1235416cf8283c449071';

/// Keywords matching what was typed into the keyword picker.

final class KeywordSuggestionsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<Keyword>>, String> {
  KeywordSuggestionsFamily._()
    : super(
        retry: _noRetry,
        name: r'keywordSuggestionsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Keywords matching what was typed into the keyword picker.

  KeywordSuggestionsProvider call(String query) =>
      KeywordSuggestionsProvider._(argument: query, from: this);

  @override
  String toString() => r'keywordSuggestionsProvider';
}

/// Units matching what was typed into the editor's unit picker.

@ProviderFor(unitSuggestions)
final unitSuggestionsProvider = UnitSuggestionsFamily._();

/// Units matching what was typed into the editor's unit picker.

final class UnitSuggestionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Unit>>,
          List<Unit>,
          FutureOr<List<Unit>>
        >
    with $FutureModifier<List<Unit>>, $FutureProvider<List<Unit>> {
  /// Units matching what was typed into the editor's unit picker.
  UnitSuggestionsProvider._({
    required UnitSuggestionsFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noRetry,
         name: r'unitSuggestionsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$unitSuggestionsHash();

  @override
  String toString() {
    return r'unitSuggestionsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<Unit>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<List<Unit>> create(Ref ref) {
    final argument = this.argument as String;
    return unitSuggestions(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is UnitSuggestionsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$unitSuggestionsHash() => r'4b129826072be8192c131ed2352568d969ad82a2';

/// Units matching what was typed into the editor's unit picker.

final class UnitSuggestionsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<Unit>>, String> {
  UnitSuggestionsFamily._()
    : super(
        retry: _noRetry,
        name: r'unitSuggestionsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Units matching what was typed into the editor's unit picker.

  UnitSuggestionsProvider call(String query) =>
      UnitSuggestionsProvider._(argument: query, from: this);

  @override
  String toString() => r'unitSuggestionsProvider';
}

/// The user's recipe books, for the book filter and its chips; offline, as
/// last read, if they were.

@ProviderFor(recipeBooks)
final recipeBooksProvider = RecipeBooksProvider._();

/// The user's recipe books, for the book filter and its chips; offline, as
/// last read, if they were.

final class RecipeBooksProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<RecipeBook>>,
          List<RecipeBook>,
          FutureOr<List<RecipeBook>>
        >
    with $FutureModifier<List<RecipeBook>>, $FutureProvider<List<RecipeBook>> {
  /// The user's recipe books, for the book filter and its chips; offline, as
  /// last read, if they were.
  RecipeBooksProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'recipeBooksProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recipeBooksHash();

  @$internal
  @override
  $FutureProviderElement<List<RecipeBook>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<RecipeBook>> create(Ref ref) {
    return recipeBooks(ref);
  }
}

String _$recipeBooksHash() => r'fa115ebf3290bf68f0aa74b1b273ff7789694b45';

/// The members of the space, for the created-by filter and its chip.

@ProviderFor(spaceUsers)
final spaceUsersProvider = SpaceUsersProvider._();

/// The members of the space, for the created-by filter and its chip.

final class SpaceUsersProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<UserRef>>,
          List<UserRef>,
          FutureOr<List<UserRef>>
        >
    with $FutureModifier<List<UserRef>>, $FutureProvider<List<UserRef>> {
  /// The members of the space, for the created-by filter and its chip.
  SpaceUsersProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'spaceUsersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$spaceUsersHash();

  @$internal
  @override
  $FutureProviderElement<List<UserRef>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<UserRef>> create(Ref ref) {
    return spaceUsers(ref);
  }
}

String _$spaceUsersHash() => r'9b819744ad57f522af8a3e029403524f94889fc3';

/// The user's saved searches and those shared with them, by name. Offline,
/// the list as last loaded.

@ProviderFor(savedFilters)
final savedFiltersProvider = SavedFiltersProvider._();

/// The user's saved searches and those shared with them, by name. Offline,
/// the list as last loaded.

final class SavedFiltersProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<SavedFilter>>,
          List<SavedFilter>,
          FutureOr<List<SavedFilter>>
        >
    with
        $FutureModifier<List<SavedFilter>>,
        $FutureProvider<List<SavedFilter>> {
  /// The user's saved searches and those shared with them, by name. Offline,
  /// the list as last loaded.
  SavedFiltersProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'savedFiltersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$savedFiltersHash();

  @$internal
  @override
  $FutureProviderElement<List<SavedFilter>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<SavedFilter>> create(Ref ref) {
    return savedFilters(ref);
  }
}

String _$savedFiltersHash() => r'67c6b77723d8bc61fe28f4f18a111aebf3a4947f';
