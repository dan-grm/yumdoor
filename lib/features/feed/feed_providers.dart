import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/offline.dart';
import '../../app/repository_providers.dart';
import '../../domain/models/cook_log.dart';

part 'feed_providers.g.dart';

/// What the newsfeed shows so far.
final class FeedState {
  const FeedState({
    required this.userId,
    required this.items,
    required this.next,
    this.loadingMore = false,
    this.moreError,
  });

  /// The current user, whose entries are labelled "Du"; `null` if that
  /// couldn't be found out, then entries show the names.
  final int? userId;

  /// Newest first.
  final List<RecentCookLog> items;

  /// Where to go on; `null` at the oldest entry.
  final CookLogFeedCursor? next;
  final bool loadingMore;

  /// Why the last attempt to load more failed.
  final Object? moreError;

  FeedState copyWith({
    List<RecentCookLog>? items,
    bool? loadingMore,
    Object? moreError,
    CookLogFeedCursor? next,
    bool clearNext = false,
  }) => FeedState(
    userId: userId,
    items: items ?? this.items,
    next: clearNext ? null : (next ?? this.next),
    loadingMore: loadingMore ?? this.loadingMore,
    moreError: moreError,
  );
}

/// The space's cook log, newest first, loaded page by page. Starts over
/// when the server can be reached again after being offline.
@Riverpod(retry: _noRetry)
class Feed extends _$Feed {
  @override
  Future<FeedState> build() async {
    ref.listen(isOfflineProvider, (was, offline) {
      if (was == true && !offline) ref.invalidateSelf();
    });
    // Only labels entries, so the feed shows without it.
    final userId = ref
        .watch(userRepositoryProvider)
        .currentUserId()
        .then<int?>((id) => id, onError: (Object _) => null);
    final (items, next) = await _read(null);
    return FeedState(userId: await userId, items: items, next: next);
  }

  /// Reads pages from [cursor] on until one has entries or there are no
  /// more: a page can be empty while more follow.
  Future<(List<RecentCookLog>, CookLogFeedCursor?)> _read(
    CookLogFeedCursor? cursor,
  ) async {
    final repository = ref.read(cookLogRepositoryProvider);
    var at = cursor;
    while (true) {
      final page = await repository.feed(cursor: at);
      if (page.items.isNotEmpty || page.next == null) {
        return (page.items, page.next);
      }
      at = page.next;
    }
  }

  /// Loads the page after the last one. Does nothing while one is loading or
  /// at the end. A failure is kept in [FeedState.moreError]; the next call
  /// tries again.
  Future<void> loadMore() async {
    final current = state.value;
    final cursor = current?.next;
    if (current == null ||
        current.loadingMore ||
        cursor == null ||
        state.isLoading) {
      return;
    }
    final started = current.copyWith(loadingMore: true);
    state = AsyncData(started);
    try {
      final (items, next) = await _read(cursor);
      if (_superseded(started)) return;
      state = AsyncData(
        current.copyWith(
          items: [...current.items, ...items],
          next: next,
          clearNext: next == null,
        ),
      );
    } on Object catch (error) {
      if (_superseded(started)) return;
      state = AsyncData(current.copyWith(moreError: error));
    }
  }

  /// Whether the feed was reloaded since [started], which makes what a
  /// page brings stale.
  bool _superseded(FeedState started) =>
      !ref.mounted || state.isLoading || !identical(state.value, started);
}

Duration? _noRetry(int retryCount, Object error) => null;
