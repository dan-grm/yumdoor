// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'staples_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// All foods of the space, to manage the ones the household usually has at
/// home: those with [Food.onHand], which recipes don't put on the shopping
/// list by themselves. It is a tag, not a stock: nothing on the shopping list
/// changes it, and it changes nothing there.

@ProviderFor(Staples)
final staplesProvider = StaplesProvider._();

/// All foods of the space, to manage the ones the household usually has at
/// home: those with [Food.onHand], which recipes don't put on the shopping
/// list by themselves. It is a tag, not a stock: nothing on the shopping list
/// changes it, and it changes nothing there.
final class StaplesProvider
    extends $AsyncNotifierProvider<Staples, List<Food>> {
  /// All foods of the space, to manage the ones the household usually has at
  /// home: those with [Food.onHand], which recipes don't put on the shopping
  /// list by themselves. It is a tag, not a stock: nothing on the shopping list
  /// changes it, and it changes nothing there.
  StaplesProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'staplesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$staplesHash();

  @$internal
  @override
  Staples create() => Staples();
}

String _$staplesHash() => r'3d985991e3daee042368a21bf26ba66c56790291';

/// All foods of the space, to manage the ones the household usually has at
/// home: those with [Food.onHand], which recipes don't put on the shopping
/// list by themselves. It is a tag, not a stock: nothing on the shopping list
/// changes it, and it changes nothing there.

abstract class _$Staples extends $AsyncNotifier<List<Food>> {
  FutureOr<List<Food>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<List<Food>>, List<Food>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<Food>>, List<Food>>,
              AsyncValue<List<Food>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Whether the household usually has the food [id] at home, read fresh for
/// the menu of its row on the shopping list.

@ProviderFor(foodOnHand)
final foodOnHandProvider = FoodOnHandFamily._();

/// Whether the household usually has the food [id] at home, read fresh for
/// the menu of its row on the shopping list.

final class FoodOnHandProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  /// Whether the household usually has the food [id] at home, read fresh for
  /// the menu of its row on the shopping list.
  FoodOnHandProvider._({
    required FoodOnHandFamily super.from,
    required int super.argument,
  }) : super(
         retry: _noRetry,
         name: r'foodOnHandProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$foodOnHandHash();

  @override
  String toString() {
    return r'foodOnHandProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    final argument = this.argument as int;
    return foodOnHand(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is FoodOnHandProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$foodOnHandHash() => r'a98abe9c1046adfb49edf85df511b04d2e16f419';

/// Whether the household usually has the food [id] at home, read fresh for
/// the menu of its row on the shopping list.

final class FoodOnHandFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<bool>, int> {
  FoodOnHandFamily._()
    : super(
        retry: _noRetry,
        name: r'foodOnHandProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Whether the household usually has the food [id] at home, read fresh for
  /// the menu of its row on the shopping list.

  FoodOnHandProvider call(int id) =>
      FoodOnHandProvider._(argument: id, from: this);

  @override
  String toString() => r'foodOnHandProvider';
}
