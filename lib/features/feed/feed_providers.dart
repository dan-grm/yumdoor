import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/offline.dart';
import '../../app/repository_providers.dart';
import '../../domain/models/cook_log.dart';
import '../common/reload_online.dart';

part 'feed_providers.g.dart';

/// What the newsfeed shows so far.
final class FeedState {
  const FeedState({
    required this.userId,
    required this.items,
    required this.next,
    this.loadingMore = false,
    this.moreError,
    this.cachedAt,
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

  /// When the entries were read from the server, if they are shown from the
  /// offline cache (only the first page is stored); they are read-only then.
  final DateTime? cachedAt;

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
    cachedAt: cachedAt,
  );
}

/// The space's cook log, newest first, loaded page by page; offline, the
/// first page as last read, if it was stored ([FeedState.cachedAt]). Starts
/// over when the server can be reached again after being offline.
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
    final page = await _read(null);
    // Not after a mere timeout: a feed read is many requests, and pull to
    // refresh reads it.
    if (page.cachedAt != null) reloadWhenOnline(ref, retryAfterTimeout: false);
    return FeedState(
      userId: await userId,
      items: page.items,
      next: page.next,
      cachedAt: page.cachedAt,
    );
  }

  /// Reads pages from [cursor] on until one has entries or there are no
  /// more: a page can be empty while more follow.
  Future<CookLogFeedPage> _read(CookLogFeedCursor? cursor) async {
    final repository = ref.read(cookLogRepositoryProvider);
    var at = cursor;
    while (true) {
      final page = await repository.feed(cursor: at);
      if (page.items.isNotEmpty || page.next == null) return page;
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
      final CookLogFeedPage(:items, :next) = await _read(cursor);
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

  /// Shows [entry], an entry of the feed that was edited, without reloading
  /// (which would lose the pages read and the scroll position). Does nothing
  /// if the feed isn't loaded or doesn't hold it.
  void replaceEntry(CookLog entry) {
    final current = state.value;
    if (current == null || state.isLoading) return;
    final items = [
      for (final item in current.items)
        if (item.entry.id == entry.id)
          RecentCookLog(entry: entry, recipe: item.recipe)
        else
          item,
    ]..sort(_newestFirst);
    state = AsyncData(current.copyWith(items: items));
  }

  /// Takes the deleted entry [id] out of the feed without reloading it.
  void removeEntry(int id) {
    final current = state.value;
    if (current == null || state.isLoading) return;
    state = AsyncData(
      current.copyWith(
        items: [
          for (final item in current.items)
            if (item.entry.id != id) item,
        ],
      ),
    );
  }

  /// Whether the feed was reloaded since [started], which makes what a
  /// page brings stale.
  bool _superseded(FeedState started) =>
      !ref.mounted || state.isLoading || !identical(state.value, started);
}

int _newestFirst(RecentCookLog a, RecentCookLog b) =>
    switch (b.entry.createdAt.compareTo(a.entry.createdAt)) {
      0 => b.entry.id.compareTo(a.entry.id),
      final order => order,
    };

Duration? _noRetry(int retryCount, Object error) => null;
