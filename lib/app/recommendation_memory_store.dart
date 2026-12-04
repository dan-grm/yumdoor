import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/models/recommendation_memory.dart';
import '../domain/repositories/recommendation_memory_store.dart';
import '../platform/local_store/local_store.dart';
import 'platform_providers.dart';
import 'repository_providers.dart';
import 'session.dart';

part 'recommendation_memory_store.g.dart';

/// The [RecommendationMemory] of one account in the [LocalStore].
///
/// Keyed by server and user, so two accounts on this device don't share it.
/// Like the seasonal keywords it is kept on logout: it is about this device's
/// suggestions, not cached server content. Every read and write is guarded:
/// storage that can't be read gives an empty memory, and one that can't be
/// written is left as it was.
class LocalRecommendationMemoryStore implements RecommendationMemoryStore {
  LocalRecommendationMemoryStore(
    this._store, {
    required Uri serverUrl,
    required int userId,
  }) : _key = keyFor(serverUrl, userId);

  final LocalStore _store;
  final String _key;

  static const _prefix = 'recommendation-memory.';

  /// The [LocalStore] key of [userId] on [serverUrl].
  static String keyFor(Uri serverUrl, int userId) =>
      '$_prefix${Uri.encodeComponent(serverUrl.toString())}.$userId';

  @override
  RecommendationMemory load() {
    try {
      final saved = _store.read(_key);
      if (saved == null) return const RecommendationMemory.empty();
      return RecommendationMemory.fromJson(saved) ??
          const RecommendationMemory.empty();
    } on Object {
      // The suggestions go on without the memory.
      return const RecommendationMemory.empty();
    }
  }

  @override
  void save(RecommendationMemory memory) {
    try {
      if (memory.isEmpty) {
        _store.delete(_key);
      } else {
        _store.write(_key, memory.toJson());
      }
    } on Object {
      // Left as it was; the memory in use is still up to date.
    }
  }
}

/// The memory store of the logged-in account. Fails while nobody is logged
/// in, and when the user can't be read (offline at the first start).
///
/// Failures aren't retried on their own; the memory loads it again
/// (`RecommendationMemoryController`).
@Riverpod(retry: _noRetry)
Future<RecommendationMemoryStore> recommendationMemoryStore(Ref ref) async {
  final session = await ref.watch(sessionControllerProvider.future);
  if (session == null) throw StateError('Not logged in');
  final userId = await ref.watch(userRepositoryProvider).currentUserId();
  return LocalRecommendationMemoryStore(
    ref.watch(localStoreProvider),
    serverUrl: session.serverUrl,
    userId: userId,
  );
}

Duration? _noRetry(int retryCount, Object error) => null;
