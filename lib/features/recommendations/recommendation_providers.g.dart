// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recommendation_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Where recipe suggestions come from: the rules for now. Rebuilt when the
/// session or the seasonal keyword mapping changes.

@ProviderFor(recommender)
final recommenderProvider = RecommenderProvider._();

/// Where recipe suggestions come from: the rules for now. Rebuilt when the
/// session or the seasonal keyword mapping changes.

final class RecommenderProvider
    extends
        $FunctionalProvider<
          RecommendationProvider,
          RecommendationProvider,
          RecommendationProvider
        >
    with $Provider<RecommendationProvider> {
  /// Where recipe suggestions come from: the rules for now. Rebuilt when the
  /// session or the seasonal keyword mapping changes.
  RecommenderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recommenderProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recommenderHash();

  @$internal
  @override
  $ProviderElement<RecommendationProvider> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  RecommendationProvider create(Ref ref) {
    return recommender(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RecommendationProvider value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RecommendationProvider>(value),
    );
  }
}

String _$recommenderHash() => r'aac9ac73ea628f1e466a20dab90be77936b888b1';

/// Which round of suggestions [day] is on: 0 until the user asks for other
/// suggestions. Kept in memory, per day, so it starts over at 0 on the next
/// day (the day is the key). The start screen and the list screen share it.

@ProviderFor(RecommendationRound)
final recommendationRoundProvider = RecommendationRoundFamily._();

/// Which round of suggestions [day] is on: 0 until the user asks for other
/// suggestions. Kept in memory, per day, so it starts over at 0 on the next
/// day (the day is the key). The start screen and the list screen share it.
final class RecommendationRoundProvider
    extends $NotifierProvider<RecommendationRound, int> {
  /// Which round of suggestions [day] is on: 0 until the user asks for other
  /// suggestions. Kept in memory, per day, so it starts over at 0 on the next
  /// day (the day is the key). The start screen and the list screen share it.
  RecommendationRoundProvider._({
    required RecommendationRoundFamily super.from,
    required CalendarDay super.argument,
  }) : super(
         retry: null,
         name: r'recommendationRoundProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$recommendationRoundHash();

  @override
  String toString() {
    return r'recommendationRoundProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  RecommendationRound create() => RecommendationRound();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is RecommendationRoundProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$recommendationRoundHash() =>
    r'c8b434f2be5ba8126ba0f799aa1916002b9a0e0f';

/// Which round of suggestions [day] is on: 0 until the user asks for other
/// suggestions. Kept in memory, per day, so it starts over at 0 on the next
/// day (the day is the key). The start screen and the list screen share it.

final class RecommendationRoundFamily extends $Family
    with $ClassFamilyOverride<RecommendationRound, int, int, int, CalendarDay> {
  RecommendationRoundFamily._()
    : super(
        retry: null,
        name: r'recommendationRoundProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// Which round of suggestions [day] is on: 0 until the user asks for other
  /// suggestions. Kept in memory, per day, so it starts over at 0 on the next
  /// day (the day is the key). The start screen and the list screen share it.

  RecommendationRoundProvider call(CalendarDay day) =>
      RecommendationRoundProvider._(argument: day, from: this);

  @override
  String toString() => r'recommendationRoundProvider';
}

/// Which round of suggestions [day] is on: 0 until the user asks for other
/// suggestions. Kept in memory, per day, so it starts over at 0 on the next
/// day (the day is the key). The start screen and the list screen share it.

abstract class _$RecommendationRound extends $Notifier<int> {
  late final _$args = ref.$arg as CalendarDay;
  CalendarDay get day => _$args;

  int build(CalendarDay day);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// The suggestions for [day], in the order to show them, computed once per
/// day and round: the start screen and the list screen share them, and visiting either
/// again doesn't compute them again. Invalidate it to compute them anew (pull
/// to refresh; the same data gives the same list for a round); it also is when
/// the seasonal keywords change, and once the server can be reached again
/// after a failure.
///
/// Recipes the [RecommendationMemory] hides on [day] (paused, skipped,
/// blocked) are left out before the draw
/// ([RecommendationContext.excludedRecipeIds]), so the list is refilled with
/// others and the variety cap still holds. It is computed again when that
/// set changes, but not when a suggestion is recorded as shown.
///
/// Failures aren't retried; the screens show them with a button.

@ProviderFor(recommendations)
final recommendationsProvider = RecommendationsFamily._();

/// The suggestions for [day], in the order to show them, computed once per
/// day and round: the start screen and the list screen share them, and visiting either
/// again doesn't compute them again. Invalidate it to compute them anew (pull
/// to refresh; the same data gives the same list for a round); it also is when
/// the seasonal keywords change, and once the server can be reached again
/// after a failure.
///
/// Recipes the [RecommendationMemory] hides on [day] (paused, skipped,
/// blocked) are left out before the draw
/// ([RecommendationContext.excludedRecipeIds]), so the list is refilled with
/// others and the variety cap still holds. It is computed again when that
/// set changes, but not when a suggestion is recorded as shown.
///
/// Failures aren't retried; the screens show them with a button.

final class RecommendationsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Recommendation>>,
          List<Recommendation>,
          FutureOr<List<Recommendation>>
        >
    with
        $FutureModifier<List<Recommendation>>,
        $FutureProvider<List<Recommendation>> {
  /// The suggestions for [day], in the order to show them, computed once per
  /// day and round: the start screen and the list screen share them, and visiting either
  /// again doesn't compute them again. Invalidate it to compute them anew (pull
  /// to refresh; the same data gives the same list for a round); it also is when
  /// the seasonal keywords change, and once the server can be reached again
  /// after a failure.
  ///
  /// Recipes the [RecommendationMemory] hides on [day] (paused, skipped,
  /// blocked) are left out before the draw
  /// ([RecommendationContext.excludedRecipeIds]), so the list is refilled with
  /// others and the variety cap still holds. It is computed again when that
  /// set changes, but not when a suggestion is recorded as shown.
  ///
  /// Failures aren't retried; the screens show them with a button.
  RecommendationsProvider._({
    required RecommendationsFamily super.from,
    required CalendarDay super.argument,
  }) : super(
         retry: _noRetry,
         name: r'recommendationsProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$recommendationsHash();

  @override
  String toString() {
    return r'recommendationsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<Recommendation>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Recommendation>> create(Ref ref) {
    final argument = this.argument as CalendarDay;
    return recommendations(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RecommendationsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$recommendationsHash() => r'ebf5641f5b5885a3918b182eae86580296f1c5e1';

/// The suggestions for [day], in the order to show them, computed once per
/// day and round: the start screen and the list screen share them, and visiting either
/// again doesn't compute them again. Invalidate it to compute them anew (pull
/// to refresh; the same data gives the same list for a round); it also is when
/// the seasonal keywords change, and once the server can be reached again
/// after a failure.
///
/// Recipes the [RecommendationMemory] hides on [day] (paused, skipped,
/// blocked) are left out before the draw
/// ([RecommendationContext.excludedRecipeIds]), so the list is refilled with
/// others and the variety cap still holds. It is computed again when that
/// set changes, but not when a suggestion is recorded as shown.
///
/// Failures aren't retried; the screens show them with a button.

final class RecommendationsFamily extends $Family
    with
        $FunctionalFamilyOverride<FutureOr<List<Recommendation>>, CalendarDay> {
  RecommendationsFamily._()
    : super(
        retry: _noRetry,
        name: r'recommendationsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// The suggestions for [day], in the order to show them, computed once per
  /// day and round: the start screen and the list screen share them, and visiting either
  /// again doesn't compute them again. Invalidate it to compute them anew (pull
  /// to refresh; the same data gives the same list for a round); it also is when
  /// the seasonal keywords change, and once the server can be reached again
  /// after a failure.
  ///
  /// Recipes the [RecommendationMemory] hides on [day] (paused, skipped,
  /// blocked) are left out before the draw
  /// ([RecommendationContext.excludedRecipeIds]), so the list is refilled with
  /// others and the variety cap still holds. It is computed again when that
  /// set changes, but not when a suggestion is recorded as shown.
  ///
  /// Failures aren't retried; the screens show them with a button.

  RecommendationsProvider call(CalendarDay day) =>
      RecommendationsProvider._(argument: day, from: this);

  @override
  String toString() => r'recommendationsProvider';
}

/// What this device remembers about the suggestions it made
/// ([RecommendationMemory]), for the logged-in account. Kept on the device
/// only.
///
/// Every change is pruned to [RecommendationMemory.retentionDays] and saved
/// at once. Changes made before it is loaded wait for it; while it can't be
/// loaded (no session, the user can't be read) they are dropped. Failures
/// aren't retried on their own: it is loaded again with the suggestions, and
/// once the server can be reached again.

@ProviderFor(RecommendationMemoryController)
final recommendationMemoryControllerProvider =
    RecommendationMemoryControllerProvider._();

/// What this device remembers about the suggestions it made
/// ([RecommendationMemory]), for the logged-in account. Kept on the device
/// only.
///
/// Every change is pruned to [RecommendationMemory.retentionDays] and saved
/// at once. Changes made before it is loaded wait for it; while it can't be
/// loaded (no session, the user can't be read) they are dropped. Failures
/// aren't retried on their own: it is loaded again with the suggestions, and
/// once the server can be reached again.
final class RecommendationMemoryControllerProvider
    extends
        $AsyncNotifierProvider<
          RecommendationMemoryController,
          RecommendationMemory
        > {
  /// What this device remembers about the suggestions it made
  /// ([RecommendationMemory]), for the logged-in account. Kept on the device
  /// only.
  ///
  /// Every change is pruned to [RecommendationMemory.retentionDays] and saved
  /// at once. Changes made before it is loaded wait for it; while it can't be
  /// loaded (no session, the user can't be read) they are dropped. Failures
  /// aren't retried on their own: it is loaded again with the suggestions, and
  /// once the server can be reached again.
  RecommendationMemoryControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'recommendationMemoryControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recommendationMemoryControllerHash();

  @$internal
  @override
  RecommendationMemoryController create() => RecommendationMemoryController();
}

String _$recommendationMemoryControllerHash() =>
    r'554ec555967c671a3c2862f75ce488ef419ef389';

/// What this device remembers about the suggestions it made
/// ([RecommendationMemory]), for the logged-in account. Kept on the device
/// only.
///
/// Every change is pruned to [RecommendationMemory.retentionDays] and saved
/// at once. Changes made before it is loaded wait for it; while it can't be
/// loaded (no session, the user can't be read) they are dropped. Failures
/// aren't retried on their own: it is loaded again with the suggestions, and
/// once the server can be reached again.

abstract class _$RecommendationMemoryController
    extends $AsyncNotifier<RecommendationMemory> {
  FutureOr<RecommendationMemory> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<RecommendationMemory>, RecommendationMemory>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<RecommendationMemory>,
                RecommendationMemory
              >,
              AsyncValue<RecommendationMemory>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Whether the user dismissed the hint to set up seasonal keywords, kept on
/// this device.

@ProviderFor(SeasonalHintDismissed)
final seasonalHintDismissedProvider = SeasonalHintDismissedProvider._();

/// Whether the user dismissed the hint to set up seasonal keywords, kept on
/// this device.
final class SeasonalHintDismissedProvider
    extends $NotifierProvider<SeasonalHintDismissed, bool> {
  /// Whether the user dismissed the hint to set up seasonal keywords, kept on
  /// this device.
  SeasonalHintDismissedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'seasonalHintDismissedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$seasonalHintDismissedHash();

  @$internal
  @override
  SeasonalHintDismissed create() => SeasonalHintDismissed();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$seasonalHintDismissedHash() =>
    r'f7f5f0ad145277fb3c524470717814ded3390329';

/// Whether the user dismissed the hint to set up seasonal keywords, kept on
/// this device.

abstract class _$SeasonalHintDismissed extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
