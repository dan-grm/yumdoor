// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'feed_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The space's cook log, newest first, loaded page by page; offline, the
/// first page as last read, if it was stored ([FeedState.cachedAt]). Starts
/// over when the server can be reached again after being offline.

@ProviderFor(Feed)
final feedProvider = FeedProvider._();

/// The space's cook log, newest first, loaded page by page; offline, the
/// first page as last read, if it was stored ([FeedState.cachedAt]). Starts
/// over when the server can be reached again after being offline.
final class FeedProvider extends $AsyncNotifierProvider<Feed, FeedState> {
  /// The space's cook log, newest first, loaded page by page; offline, the
  /// first page as last read, if it was stored ([FeedState.cachedAt]). Starts
  /// over when the server can be reached again after being offline.
  FeedProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'feedProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$feedHash();

  @$internal
  @override
  Feed create() => Feed();
}

String _$feedHash() => r'a6d401ceed1989cc76d8fbcea27278caa277d3b6';

/// The space's cook log, newest first, loaded page by page; offline, the
/// first page as last read, if it was stored ([FeedState.cachedAt]). Starts
/// over when the server can be reached again after being offline.

abstract class _$Feed extends $AsyncNotifier<FeedState> {
  FutureOr<FeedState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<FeedState>, FeedState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<FeedState>, FeedState>,
              AsyncValue<FeedState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
