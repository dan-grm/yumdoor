import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/repository_providers.dart';
import '../../app/season_settings.dart';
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

/// What is in season in [month] (1 to 12) for the current user.
@Riverpod(retry: _noRetry)
Future<SeasonMonth> seasonMonth(Ref ref, int month) async {
  final resolver = ref.watch(seasonResolverProvider);
  final changes = await ref.watch(
    seasonSettingsControllerProvider.selectAsync((s) => s.month(month)),
  );
  return resolver.resolve(month, changes);
}

Duration? _noRetry(int retryCount, Object error) => null;
