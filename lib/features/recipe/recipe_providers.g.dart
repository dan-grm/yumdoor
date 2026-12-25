// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recipe_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The recipe with its steps, shared by the recipe screen and cooking mode.
/// Loading it records a view for the "recently viewed" search order, like
/// opening a recipe in Tandoor; if that fails, it just isn't recorded.
///
/// Failures are shown with a retry button instead of retrying on their own.

@ProviderFor(recipe)
final recipeProvider = RecipeFamily._();

/// The recipe with its steps, shared by the recipe screen and cooking mode.
/// Loading it records a view for the "recently viewed" search order, like
/// opening a recipe in Tandoor; if that fails, it just isn't recorded.
///
/// Failures are shown with a retry button instead of retrying on their own.

final class RecipeProvider
    extends $FunctionalProvider<AsyncValue<Recipe>, Recipe, FutureOr<Recipe>>
    with $FutureModifier<Recipe>, $FutureProvider<Recipe> {
  /// The recipe with its steps, shared by the recipe screen and cooking mode.
  /// Loading it records a view for the "recently viewed" search order, like
  /// opening a recipe in Tandoor; if that fails, it just isn't recorded.
  ///
  /// Failures are shown with a retry button instead of retrying on their own.
  RecipeProvider._({
    required RecipeFamily super.from,
    required int super.argument,
  }) : super(
         retry: _noRetry,
         name: r'recipeProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$recipeHash();

  @override
  String toString() {
    return r'recipeProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Recipe> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Recipe> create(Ref ref) {
    final argument = this.argument as int;
    return recipe(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RecipeProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$recipeHash() => r'bdef7038158a564d60a9ea0face3e121c600b657';

/// The recipe with its steps, shared by the recipe screen and cooking mode.
/// Loading it records a view for the "recently viewed" search order, like
/// opening a recipe in Tandoor; if that fails, it just isn't recorded.
///
/// Failures are shown with a retry button instead of retrying on their own.

final class RecipeFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Recipe>, int> {
  RecipeFamily._()
    : super(
        retry: _noRetry,
        name: r'recipeProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The recipe with its steps, shared by the recipe screen and cooking mode.
  /// Loading it records a view for the "recently viewed" search order, like
  /// opening a recipe in Tandoor; if that fails, it just isn't recorded.
  ///
  /// Failures are shown with a retry button instead of retrying on their own.

  RecipeProvider call(int id) => RecipeProvider._(argument: id, from: this);

  @override
  String toString() => r'recipeProvider';
}

/// The pictures of the recipe [id], the title picture first. Only that one
/// offline, for Tandoor's guests, and if the others can't be loaded.

@ProviderFor(recipePictures)
final recipePicturesProvider = RecipePicturesFamily._();

/// The pictures of the recipe [id], the title picture first. Only that one
/// offline, for Tandoor's guests, and if the others can't be loaded.

final class RecipePicturesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<RecipePicture>>,
          List<RecipePicture>,
          FutureOr<List<RecipePicture>>
        >
    with
        $FutureModifier<List<RecipePicture>>,
        $FutureProvider<List<RecipePicture>> {
  /// The pictures of the recipe [id], the title picture first. Only that one
  /// offline, for Tandoor's guests, and if the others can't be loaded.
  RecipePicturesProvider._({
    required RecipePicturesFamily super.from,
    required int super.argument,
  }) : super(
         retry: _noRetry,
         name: r'recipePicturesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$recipePicturesHash();

  @override
  String toString() {
    return r'recipePicturesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<RecipePicture>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<RecipePicture>> create(Ref ref) {
    final argument = this.argument as int;
    return recipePictures(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RecipePicturesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$recipePicturesHash() => r'f6778d962e1315dcafa58d736b9352603605c918';

/// The pictures of the recipe [id], the title picture first. Only that one
/// offline, for Tandoor's guests, and if the others can't be loaded.

final class RecipePicturesFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<RecipePicture>>, int> {
  RecipePicturesFamily._()
    : super(
        retry: _noRetry,
        name: r'recipePicturesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The pictures of the recipe [id], the title picture first. Only that one
  /// offline, for Tandoor's guests, and if the others can't be loaded.

  RecipePicturesProvider call(int id) =>
      RecipePicturesProvider._(argument: id, from: this);

  @override
  String toString() => r'recipePicturesProvider';
}
