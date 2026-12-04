// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recommendation_memory_store.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The memory store of the logged-in account. Fails while nobody is logged
/// in, and when the user can't be read (offline at the first start).

@ProviderFor(recommendationMemoryStore)
final recommendationMemoryStoreProvider = RecommendationMemoryStoreProvider._();

/// The memory store of the logged-in account. Fails while nobody is logged
/// in, and when the user can't be read (offline at the first start).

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
  RecommendationMemoryStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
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
    r'a59a3c9cecda84843e28591ecd2541517e2c3129';
