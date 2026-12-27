// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'seasonal_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Every recipe with a keyword or food that is in season in the month of
/// [day] for the user, in an order that changes from day to day. Computed
/// once per day, and again when what is in season changes; invalidate it for
/// recipes added since.
///
/// The start screen and `/seasonal` share it; both leave out
/// [rejectedRecipesProvider].

@ProviderFor(seasonalRecipes)
final seasonalRecipesProvider = SeasonalRecipesFamily._();

/// Every recipe with a keyword or food that is in season in the month of
/// [day] for the user, in an order that changes from day to day. Computed
/// once per day, and again when what is in season changes; invalidate it for
/// recipes added since.
///
/// The start screen and `/seasonal` share it; both leave out
/// [rejectedRecipesProvider].

final class SeasonalRecipesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<RecipeSummary>>,
          List<RecipeSummary>,
          FutureOr<List<RecipeSummary>>
        >
    with
        $FutureModifier<List<RecipeSummary>>,
        $FutureProvider<List<RecipeSummary>> {
  /// Every recipe with a keyword or food that is in season in the month of
  /// [day] for the user, in an order that changes from day to day. Computed
  /// once per day, and again when what is in season changes; invalidate it for
  /// recipes added since.
  ///
  /// The start screen and `/seasonal` share it; both leave out
  /// [rejectedRecipesProvider].
  SeasonalRecipesProvider._({
    required SeasonalRecipesFamily super.from,
    required CalendarDay super.argument,
  }) : super(
         retry: _noRetry,
         name: r'seasonalRecipesProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$seasonalRecipesHash();

  @override
  String toString() {
    return r'seasonalRecipesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<RecipeSummary>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<RecipeSummary>> create(Ref ref) {
    final argument = this.argument as CalendarDay;
    return seasonalRecipes(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is SeasonalRecipesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$seasonalRecipesHash() => r'e3e97e6aa56678a25e4c8d67cf6a04a79b004c21';

/// Every recipe with a keyword or food that is in season in the month of
/// [day] for the user, in an order that changes from day to day. Computed
/// once per day, and again when what is in season changes; invalidate it for
/// recipes added since.
///
/// The start screen and `/seasonal` share it; both leave out
/// [rejectedRecipesProvider].

final class SeasonalRecipesFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<RecipeSummary>>, CalendarDay> {
  SeasonalRecipesFamily._()
    : super(
        retry: _noRetry,
        name: r'seasonalRecipesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// Every recipe with a keyword or food that is in season in the month of
  /// [day] for the user, in an order that changes from day to day. Computed
  /// once per day, and again when what is in season changes; invalidate it for
  /// recipes added since.
  ///
  /// The start screen and `/seasonal` share it; both leave out
  /// [rejectedRecipesProvider].

  SeasonalRecipesProvider call(CalendarDay day) =>
      SeasonalRecipesProvider._(argument: day, from: this);

  @override
  String toString() => r'seasonalRecipesProvider';
}

/// The recipes the user doesn't want suggested on [day]: "Heute nicht" and
/// "Nicht mehr vorschlagen". Empty until the memory is loaded.

@ProviderFor(rejectedRecipes)
final rejectedRecipesProvider = RejectedRecipesFamily._();

/// The recipes the user doesn't want suggested on [day]: "Heute nicht" and
/// "Nicht mehr vorschlagen". Empty until the memory is loaded.

final class RejectedRecipesProvider
    extends $FunctionalProvider<Set<int>, Set<int>, Set<int>>
    with $Provider<Set<int>> {
  /// The recipes the user doesn't want suggested on [day]: "Heute nicht" and
  /// "Nicht mehr vorschlagen". Empty until the memory is loaded.
  RejectedRecipesProvider._({
    required RejectedRecipesFamily super.from,
    required CalendarDay super.argument,
  }) : super(
         retry: null,
         name: r'rejectedRecipesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$rejectedRecipesHash();

  @override
  String toString() {
    return r'rejectedRecipesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<Set<int>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Set<int> create(Ref ref) {
    final argument = this.argument as CalendarDay;
    return rejectedRecipes(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<int> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<int>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is RejectedRecipesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$rejectedRecipesHash() => r'3ece0af38d4dd4550d01d98ffe62f02875918f06';

/// The recipes the user doesn't want suggested on [day]: "Heute nicht" and
/// "Nicht mehr vorschlagen". Empty until the memory is loaded.

final class RejectedRecipesFamily extends $Family
    with $FunctionalFamilyOverride<Set<int>, CalendarDay> {
  RejectedRecipesFamily._()
    : super(
        retry: null,
        name: r'rejectedRecipesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The recipes the user doesn't want suggested on [day]: "Heute nicht" and
  /// "Nicht mehr vorschlagen". Empty until the memory is loaded.

  RejectedRecipesProvider call(CalendarDay day) =>
      RejectedRecipesProvider._(argument: day, from: this);

  @override
  String toString() => r'rejectedRecipesProvider';
}
