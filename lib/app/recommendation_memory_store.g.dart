// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recommendation_memory_store.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The memory store of the logged-in account. Fails while nobody is logged
/// in, and when the user can't be read (offline at the first start).
///
/// Failures aren't retried on their own; the memory loads it again
/// (`RecommendationMemoryController`).

@ProviderFor(recommendationMemoryStore)
final recommendationMemoryStoreProvider = RecommendationMemoryStoreProvider._();

/// The memory store of the logged-in account. Fails while nobody is logged
/// in, and when the user can't be read (offline at the first start).
///
/// Failures aren't retried on their own; the memory loads it again
/// (`RecommendationMemoryController`).

final class RecommendationMemoryStoreProvider
    extends
        $FunctionalProvider<
          AsyncValue<RecommendationMemoryStore>,
          RecommendationMemoryStore,
          FutureOr<RecommendationMemoryStore>
        >
    with
        $FutureModifier<RecommendationMemoryStore>,
        $FutureProvider<RecommendationMemoryStore> {
  /// The memory store of the logged-in account. Fails while nobody is logged
  /// in, and when the user can't be read (offline at the first start).
  ///
  /// Failures aren't retried on their own; the memory loads it again
  /// (`RecommendationMemoryController`).
  RecommendationMemoryStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'recommendationMemoryStoreProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recommendationMemoryStoreHash();

  @$internal
  @override
  $FutureProviderElement<RecommendationMemoryStore> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<RecommendationMemoryStore> create(Ref ref) {
    return recommendationMemoryStore(ref);
  }
}

String _$recommendationMemoryStoreHash() =>
    r'e9de63fdcfe43032171d755171bff156d9fae5c8';
