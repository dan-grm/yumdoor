import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/offline.dart';
import '../../app/repository_providers.dart';
import '../../domain/models/cook_log.dart';
import '../common/reload_online.dart';

part 'cook_history_providers.g.dart';

/// Who cooked a recipe and how it went: everyone's entries, newest first.
final class CookHistory {
  const CookHistory({
    required this.userId,
    required this.entries,
    this.cachedAt,
  });

  /// The current user, whose entries are labelled "Du"; `null` if that
  /// couldn't be found out, then entries show the names.
  final int? userId;
  final List<CookLog> entries;

  /// When it was read from the server, if it is shown from the offline
  /// cache; it is read-only then.
  final DateTime? cachedAt;

  /// The mean of the ratings given, `null` if nobody rated.
  double? get averageRating {
    final ratings = [for (final entry in entries) ?entry.rating];
    if (ratings.isEmpty) return null;
    return ratings.reduce((a, b) => a + b) / ratings.length;
  }
}

/// The cook history of a recipe; offline, as last read, if it was stored
/// ([CookHistory.cachedAt]). Reloads when the server can be reached again
/// after being offline; after logging a new entry it is invalidated.
@Riverpod(retry: _noRetry)
Future<CookHistory> recipeCookHistory(Ref ref, int recipeId) async {
  ref.listen(isOfflineProvider, (was, offline) {
    if (was == true && !offline) ref.invalidateSelf();
  });
  // Only labels entries, so the history shows without it.
  final userId = ref
      .watch(userRepositoryProvider)
      .currentUserId()
      .then<int?>((id) => id, onError: (Object _) => null);
  final history = await ref.watch(cookLogRepositoryProvider).history(recipeId);
  if (history.cachedAt != null) reloadWhenOnline(ref);
  return CookHistory(
    userId: await userId,
    entries: history.entries,
    cachedAt: history.cachedAt,
  );
}

Duration? _noRetry(int retryCount, Object error) => null;
