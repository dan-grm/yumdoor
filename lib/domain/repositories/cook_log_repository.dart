import '../../core/failures.dart';
import '../models/cook_log.dart';

/// The cook log of the current space. Methods throw a [Failure].
abstract interface class CookLogRepository {
  /// Saves [entry] as the current user's, cooked at [NewCookLog.cookedAt]
  /// or now.
  Future<CookLog> create(NewCookLog entry);

  /// Replaces the values of one of the current user's entries with [edit]
  /// and returns the saved entry. Throws [NotFoundFailure] if it doesn't
  /// exist and [UnauthorizedFailure] if it is someone else's, also for
  /// admins, whom the server would let.
  Future<CookLog> update(int id, CookLogEdit edit);

  /// Deletes one of the current user's entries. Throws [NotFoundFailure] if
  /// it doesn't exist and [UnauthorizedFailure] if it is someone else's, also
  /// for admins, whom the server would let.
  Future<void> delete(int id);

  /// What everyone in the space cooked recently, newest first: at most
  /// [limit] entries, none from before [since]. Entries whose recipe is gone
  /// or that the current user can't see (someone else's private recipe) are
  /// left out. Online only: throws [OfflineFailure] when the server can't be
  /// reached.
  Future<List<RecentCookLog>> recent({int limit = 20, DateTime? since});

  /// The whole space's cook log, everyone's entries including the current
  /// user's, newest first, one page at a time: without [cursor] the newest
  /// page, then the page [CookLogFeedPage.next] points to. Entries are
  /// paged by when they were logged and sorted by `createdAt` within a page,
  /// so an entry logged later with an older date shows on the page of when
  /// it was logged. Entries left out as in [recent]. A page may be empty
  /// while [CookLogFeedPage.next] is set (many entries left out in a row):
  /// load on until it is `null`. Throws [OfflineFailure] when the server
  /// can't be reached, except where a cache answers with the first page as
  /// last read ([CookLogFeedPage.cachedAt]).
  Future<CookLogFeedPage> feed({CookLogFeedCursor? cursor});

  /// Every entry of the recipe, by everyone, newest first. Throws
  /// [OfflineFailure] when the server can't be reached, except where a cache
  /// answers with the history as last read ([CookLogHistory.cachedAt]).
  Future<CookLogHistory> history(int recipeId);

  /// The newest entries as last read with [recent] without a date or as the
  /// first page of the [feed], whichever was read later, stored for offline
  /// use ([CookLogFeedPage.cachedAt]); `null` if none is stored. Never asks
  /// the server.
  Future<CookLogFeedPage?> storedRecent();

  /// When the current user last cooked the recipe, `null` if never.
  Future<DateTime?> lastCooked(int recipeId);
}
