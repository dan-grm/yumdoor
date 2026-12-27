// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'food_diets_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The foods in the space's recipes, to classify them as vegan or vegetarian.
/// Foods no recipe uses don't matter for the search and are left out.

@ProviderFor(FoodDiets)
final foodDietsProvider = FoodDietsProvider._();

/// The foods in the space's recipes, to classify them as vegan or vegetarian.
/// Foods no recipe uses don't matter for the search and are left out.
final class FoodDietsProvider
    extends $AsyncNotifierProvider<FoodDiets, FoodDietList> {
  /// The foods in the space's recipes, to classify them as vegan or vegetarian.
  /// Foods no recipe uses don't matter for the search and are left out.
  FoodDietsProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'foodDietsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$foodDietsHash();

  @$internal
  @override
  FoodDiets create() => FoodDiets();
}

String _$foodDietsHash() => r'db79eb5644a5f7ee15618d9d3e93cb58313a08a1';

/// The foods in the space's recipes, to classify them as vegan or vegetarian.
/// Foods no recipe uses don't matter for the search and are left out.

abstract class _$FoodDiets extends $AsyncNotifier<FoodDietList> {
  FutureOr<FoodDietList> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<FoodDietList>, FoodDietList>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<FoodDietList>, FoodDietList>,
              AsyncValue<FoodDietList>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
