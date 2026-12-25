import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/offline.dart';
import '../../app/platform_providers.dart';
import '../../app/repository_providers.dart';
import '../../app/season_settings.dart';
import '../../core/failures.dart';
import '../../domain/services/season_resolver.dart';

part 'season_providers.g.dart';

/// How many matches for a default's name are looked through.
const _candidates = 25;

@Riverpod(keepAlive: true)
SeasonResolver seasonResolver(Ref ref) {
  final keywords = ref.watch(keywordRepositoryProvider);
  final foods = ref.watch(ingredientFoodsProvider);
  return SeasonResolver(
    findKeywords: (name) => keywords.autocomplete(name, limit: _candidates),
    findFoods: (name) => foods.autocomplete(name, limit: _candidates),
    fetchKeyword: keywords.fetchKeyword,
    fetchFood: foods.fetchFood,
  );
}

/// What is in season in [month] (1 to 12) for the current user. While the
/// server can't be reached, what it last was on this device.
@Riverpod(retry: _noRetry)
Future<SeasonMonth> seasonMonth(Ref ref, int month) async {
  var stale = false;
  ref.listen(isOfflineProvider, (was, offline) {
    if (was == true && !offline && stale) ref.invalidateSelf();
  });
  final resolver = ref.watch(seasonResolverProvider);
  final store = ref.watch(localStoreProvider);
  final settings = ref.watch(seasonSettingsControllerProvider.notifier);
  try {
    final changes = await ref.watch(
      seasonSettingsControllerProvider.selectAsync((s) => s.month(month)),
    );
    final season = await resolver.resolve(month, changes);
    store.write(settings.monthKey(month), jsonEncode(season.toJson()));
    return season;
  } on Failure catch (failure) {
    stale = true;
    if (failure is! OfflineFailure) rethrow;
    final copy = _copy(store.read(settings.monthKey(month)));
    if (copy == null) rethrow;
    return copy;
  }
}

SeasonMonth? _copy(String? stored) {
  if (stored == null) return null;
  try {
    final json = jsonDecode(stored);
    if (json is Map<String, Object?>) return SeasonMonth.fromJson(json);
  } on FormatException {
    // Not ours; as if there were none.
  }
  return null;
}

Duration? _noRetry(int retryCount, Object error) => null;
