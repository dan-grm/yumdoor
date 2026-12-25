import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/app/season_settings.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/domain/models/calendar_day.dart';
import 'package:yumdoor/domain/models/keyword.dart';
import 'package:yumdoor/domain/models/recipe.dart';
import 'package:yumdoor/domain/models/recipe_summary.dart';
import 'package:yumdoor/domain/models/recommendation.dart';
import 'package:yumdoor/domain/models/season_settings.dart';
import 'package:yumdoor/domain/services/recommendation_provider.dart';
import 'package:yumdoor/domain/services/rule_based_recommendation_provider.dart';
import 'package:yumdoor/features/recommendations/recommendation_providers.dart';

import '../../../fakes/app_overrides.dart';
import '../../../fakes/fake_book_user_repositories.dart';
import '../../../fakes/fake_food_keyword_repositories.dart';
import '../../../fakes/fake_recipe_repository.dart';
import '../../../fakes/in_memory_local_store.dart';

/// Suggests recipes 1 to 30 in that order but the excluded ones, as many as
/// asked for.
class _CountingRecommender implements RecommendationProvider {
  final limits = <int>[];

  @override
  String get id => 'counting';

  @override
  Future<List<Recommendation>> recommend(
    RecommendationContext context, {
    int limit = 10,
  }) async {
    limits.add(limit);
    return [
      for (var id = 1; id <= 30; id++)
        if (!context.excludedRecipeIds.contains(id))
          Recommendation(
            recipe: RecipeSummary(id: id, name: 'Rezept $id', servings: 2),
            score: 0.5,
          ),
    ].take(limit).toList();
  }
}

void main() {
  const autumn = Keyword(id: 3, name: 'Herbst');
  // Cooked, so only the seasonal mapping brings it up.
  final soup = Recipe(
    id: 1,
    name: 'Kürbissuppe',
    keywords: const [autumn],
    lastCooked: DateTime(2026, 1, 10),
  );

  test('the start screen shows one block of the variety cap', () {
    expect(
      homeRecommendationCount,
      RuleBasedRecommendationProvider.varietyWindow,
    );
  });

  test('the round is per day, so it starts over on the next day', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final today = CalendarDay(2026, 11, 26);
    final tomorrow = CalendarDay(2026, 11, 27);

    container.read(recommendationRoundProvider(today).notifier).next();
    container.read(recommendationRoundProvider(today).notifier).next();

    expect(container.read(recommendationRoundProvider(today)), 2);
    expect(container.read(recommendationRoundProvider(tomorrow)), 0);
  });

  test('suggests what is in season, again after a change', () async {
    final container = ProviderContainer(
      overrides: appOverrides(
        tokenStore: loggedInTokenStore(),
        users: FakeUserRepository(const [], 1),
        localStore: InMemoryLocalStore(),
        recipes: FakeRecipeRepository([soup]),
        keywords: FakeKeywordRepository([autumn]),
      ),
    );
    addTearDown(container.dispose);
    // In June, so autumn isn't a default.
    final day = CalendarDay(2026, 6, 26);
    container.listen(recommendationsProvider(day), (_, _) {});
    expect(await container.read(recommendationsProvider(day).future), isEmpty);

    await container
        .read(seasonSettingsControllerProvider.notifier)
        .change(
          (s) => s.add(6, SeasonItemKind.keyword, autumn.id, name: autumn.name),
        );
    await pumpEventQueue();

    final result = await container.read(recommendationsProvider(day).future);
    expect(result.single.reasons.single, isA<InSeason>());
  });

  test('a failed season lookup is tried again on refresh', () async {
    final keywords = FakeKeywordRepository([autumn])
      ..failure = const ServerFailure();
    final container = ProviderContainer(
      overrides: appOverrides(
        tokenStore: loggedInTokenStore(),
        users: FakeUserRepository(const [], 1),
        localStore: InMemoryLocalStore(),
        recipes: FakeRecipeRepository([soup]),
        keywords: keywords,
      ),
    );
    addTearDown(container.dispose);
    final provider = recommendationsProvider(CalendarDay(2026, 10, 26));
    container.listen(provider, (_, _) {});
    try {
      await container.read(provider.future);
    } on Failure {
      // Nothing else to suggest.
    }

    keywords.failure = null;
    container.invalidate(provider);
    final result = await container.read(provider.future);
    expect(result.single.reasons.single, isA<InSeason>());
  });

  test(
    'a memory that failed to load is loaded again with the suggestions',
    () async {
      final today = CalendarDay(2026, 12, 4);
      final users = FakeUserRepository(const [], 1)
        ..failure = const ServerFailure();
      final container = ProviderContainer(
        overrides: [
          ...appOverrides(
            tokenStore: loggedInTokenStore(),
            users: users,
            localStore: InMemoryLocalStore(),
          ),
          recommenderProvider.overrideWithValue(_CountingRecommender()),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 4, 18)),
        ],
      );
      addTearDown(container.dispose);
      container.listen(recommendationsProvider(today), (_, _) {});
      await expectLater(
        container.read(recommendationsProvider(today).future),
        throwsA(isA<ServerFailure>()),
      );
      // Say, a suggestion was recorded as shown meanwhile.
      container.listen(recommendationMemoryControllerProvider, (_, _) {});
      await expectLater(
        container.read(recommendationMemoryControllerProvider.future),
        throwsA(isA<ServerFailure>()),
      );

      // The retry button.
      users.failure = null;
      container.invalidate(recommendationsProvider(today));
      await container.read(recommendationsProvider(today).future);
      await container
          .read(recommendationMemoryControllerProvider.notifier)
          .block(1, today);
      await Future<void>.delayed(Duration.zero);

      final ids = [
        for (final r in await container.read(
          recommendationsProvider(today).future,
        ))
          r.recipe.id,
      ];
      expect(ids, isNot(contains(1)));
    },
  );

  group('with the memory', () {
    final today = CalendarDay(2026, 12, 4);
    late _CountingRecommender recommender;
    late ProviderContainer container;

    setUp(() {
      recommender = _CountingRecommender();
      container = ProviderContainer(
        overrides: [
          ...appOverrides(
            tokenStore: loggedInTokenStore(),
            users: FakeUserRepository(const [], 1),
            localStore: InMemoryLocalStore(),
          ),
          recommenderProvider.overrideWithValue(recommender),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 4, 18)),
        ],
      );
      addTearDown(container.dispose);
      container.listen(recommendationsProvider(today), (_, _) {});
    });

    RecommendationMemoryController memory() =>
        container.read(recommendationMemoryControllerProvider.notifier);

    /// The suggestions once the memory's changes have reached them.
    Future<List<int>> ids() async {
      await Future<void>.delayed(Duration.zero);
      return [
        for (final r in await container.read(
          recommendationsProvider(today).future,
        ))
          r.recipe.id,
      ];
    }

    test('hidden suggestions are left out and the list is refilled', () async {
      await memory().block(2, today);
      await memory().skipToday(5, today);

      final result = await ids();

      expect(result, hasLength(recommendationCount));
      expect(result, isNot(contains(2)));
      expect(result, isNot(contains(5)));
      expect(result.last, recommendationCount + 2);
      expect(recommender.limits.last, recommendationCount);
    });

    test('hiding one computes the list again, refilled', () async {
      expect(await ids(), contains(3));

      await memory().block(3, today);

      final result = await ids();
      expect(result, hasLength(recommendationCount));
      expect(result, isNot(contains(3)));
      expect(result, contains(recommendationCount + 1));
      expect(recommender.limits, hasLength(2));
    });

    test('recording a suggestion as shown does not compute it again', () async {
      await ids();

      await memory().recordShown(1, today);
      await memory().recordShown(2, today);

      expect(await ids(), contains(1));
      expect(recommender.limits, hasLength(1));
    });

    test('a tired suggestion is paused, and back once opened', () async {
      for (var days = 3; days >= 1; days--) {
        await memory().recordShown(1, today.addDays(-days));
      }
      expect(await ids(), isNot(contains(1)));

      await memory().recordOpened(1, today);

      expect(await ids(), contains(1));
    });

    test('the memory is kept on the device', () async {
      await memory().block(2, today);

      final stored = container.read(localStoreProvider).keys;
      expect(stored, contains(startsWith('recommendation-memory.')));
    });
  });
}
