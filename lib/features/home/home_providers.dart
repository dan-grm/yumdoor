import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/offline.dart';
import '../../app/repository_providers.dart';
import '../../core/failures.dart';
import '../../domain/models/cook_log.dart';
import '../../domain/models/recipe.dart';
import '../common/reload_online.dart';

part 'home_providers.g.dart';

/// The recipe of a meal planned for today, with its ingredients, to count
/// those that are missing. Offline it comes from the cache, which keeps the
/// recipes of plans that aren't over yet.
///
/// Unlike `recipeProvider`, loading it records no view: the start screen
/// shows the recipe, it doesn't open it. Failures aren't retried; the start
/// screen then leaves the count out.
@Riverpod(retry: _noRetry)
Future<Recipe> plannedRecipe(Ref ref, int id) =>
    ref.watch(recipeRepositoryProvider).fetchRecipe(id);

/// How many entries "Was andere kochen" shows.
const homeActivityCount = 5;

/// How many of the latest entries are looked at to find [homeActivityCount]
/// of other users.
const _activityWindow = 30;

/// What "Was andere kochen" shows.
final class OthersActivity {
  const OthersActivity({required this.items, this.cachedAt});

  /// Newest first, at most [homeActivityCount].
  final List<RecentCookLog> items;

  /// When the entries were read from the server, if they come from the
  /// offline cache (the feed's first page as last read).
  final DateTime? cachedAt;
}

/// What other users of the space cooked lately, newest first, at most
/// [homeActivityCount]. The current user's own entries are left out (all
/// are shown if the user isn't known, offline without it stored). Offline,
/// taken from the latest entries as last read (by this or the feed), if they
/// were stored ([OthersActivity.cachedAt]). Kept while the app runs;
/// invalidated by pull to refresh, when the start tab is shown again and
/// when the server can be reached again.
@Riverpod(keepAlive: true, retry: _noRetry)
Future<OthersActivity> othersActivity(Ref ref) async {
  ref.listen(isOfflineProvider, (was, offline) {
    if (was == true && !offline) ref.invalidateSelf();
  });
  // Only to leave out the user's own entries: offline it may be unknown
  // (not stored), and then none are left out.
  final userId =
      ref
          .watch(userRepositoryProvider)
          .currentUserId()
          .then<int?>((id) => id)
          .catchError(
            (Object _) => null,
            test: (error) => error is OfflineFailure,
          )
        // Another failure counts as handled while the entries are read; it is
        // thrown where it is awaited.
        ..ignore();
  final cookLogs = ref.watch(cookLogRepositoryProvider);

  OthersActivity others(List<RecentCookLog> recent, int? me, {DateTime? at}) =>
      OthersActivity(
        items: [
          for (final log in recent)
            if (me == null || log.entry.createdBy?.id != me) log,
        ].take(homeActivityCount).toList(),
        cachedAt: at,
      );

  // The latest entries as last read, without asking the server.
  Future<OthersActivity> stored() async {
    final page = await cookLogs.storedRecent();
    if (page == null) throw const OfflineFailure();
    reloadWhenOnline(ref);
    return others(page.items, await userId, at: page.cachedAt);
  }

  if (ref.read(isOfflineProvider)) return stored();
  final List<RecentCookLog> recent;
  try {
    recent = await cookLogs.recent(limit: _activityWindow);
  } on OfflineFailure {
    // After a mere timeout the failure stands, with a retry.
    if (!ref.read(isOfflineProvider)) rethrow;
    return stored();
  }
  return others(recent, await userId);
}

Duration? _noRetry(int retryCount, Object error) => null;
