@Tags(['integration'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/data/api/tandoor_dio.dart';
import 'package:yumdoor/data/repositories/tandoor_repositories.dart';
import 'package:yumdoor/domain/models/calendar_day.dart';
import 'package:yumdoor/domain/models/cook_log.dart';
import 'package:yumdoor/domain/models/recipe_query.dart';
import 'package:yumdoor/domain/models/recipe_sort.dart';
import 'package:yumdoor/domain/models/recommendation.dart';
import 'package:yumdoor/domain/models/season_settings.dart';
import 'package:yumdoor/domain/services/season_resolver.dart';
import 'package:yumdoor/domain/services/rule_based_recommendation_provider.dart';

import 'seeded_tandoor.dart';

void main() {
  final tandoor = SeededTandoor.load();
  late TandoorRepositories anna;

  setUp(() {
    anna = TandoorRepositories(
      TandoorConnection(tandoor.baseUrl, tandoor.token('anna')),
    );
  });
  tearDown(() => anna.close());

  // Reads only: other test files write cook logs at the same time.
  test('Anna gets recommendations with reasons', () async {
    final today = CalendarDay.today();
    final annaId = await anna.users.currentUserId();
    // The keyword most seeded recipes have, in season this month.
    final recipes = await anna.recipes.search(
      const RecipeQuery(),
      pageSize: 100,
    );
    final counts = <int, int>{};
    for (final recipe in recipes.items) {
      for (final keyword in recipe.keywords) {
        counts[keyword.id] = (counts[keyword.id] ?? 0) + 1;
      }
    }
    final keyword = counts.entries
        .reduce((a, b) => a.value >= b.value ? a : b)
        .key;

    final provider = RuleBasedRecommendationProvider(
      recipes: anna.recipes,
      cookLogs: anna.cookLogs,
      season: (_) async => SeasonMonth(
        keywords: [
          SeasonItem(kind: SeasonItemKind.keyword, id: keyword, name: 'x'),
        ],
      ),
    );
    final result = await provider.recommend(
      RecommendationContext(today: today, userId: annaId),
      limit: 100,
    );
    printOnFailure(
      [for (final r in result) '${r.recipe.name} ${r.score} ${r.reasons}']
          .join('\n'),
    );

    expect(result, isNotEmpty);
    for (final recommendation in result) {
      expect(recommendation.reasons, isNotEmpty);
      expect(recommendation.score, inInclusiveRange(0, 1));
    }
    final reasons = [for (final r in result) ...r.reasons];
    expect(
      reasons,
      contains(isA<InSeason>().having((r) => r.item.id, 'keyword', keyword)),
    );
    // Seeded cook logs: Anna's own ratings, and Ben's cooking by name.
    expect(reasons, contains(isA<HighlyRated>()));
    for (final reason in reasons.whereType<CookedRecentlyBy>()) {
      expect(reason.user.name, 'Ben');
    }
  });

  /// The ids of the seeded recipes called [names].
  Future<Set<int>> idsOf(Set<String> names) async => {
    for (final recipe in (await anna.recipes.search(
      const RecipeQuery(),
      pageSize: 100,
    )).items)
      if (names.contains(recipe.name)) recipe.id,
  };

  /// Every entry of the space's cook log.
  Future<List<RecentCookLog>> allCookLogs() async {
    final logs = <RecentCookLog>[];
    CookLogFeedCursor? cursor;
    do {
      final page = await anna.cookLogs.feed(cursor: cursor);
      logs.addAll(page.items);
      cursor = page.next;
    } while (cursor != null);
    return logs;
  }

  // Reads only, and only the seeded entries count: other test files add and
  // remove cook log entries at the same time (dated now or in 2025).
  test('"never cooked" counts only the user\'s own cook log', () async {
    final today = CalendarDay.today();
    final page = await anna.recipes.search(
      const RecipeQuery(neverCooked: true, sort: RecipeSort.newest),
      pageSize: 100,
    );
    expect(page.hasMore, isFalse);
    final never = {for (final recipe in page.items) recipe.id};

    // The seed logs cooking on the 56 days before it ran.
    bool seeded(RecentCookLog log) {
      final day = CalendarDay.of(log.entry.createdAt.toLocal());
      return day.isBefore(today) && !day.isBefore(today.addDays(-120));
    }

    final logs = await allCookLogs();
    final annaCooked = {
      for (final log in logs)
        if (log.entry.createdBy?.username == 'anna' && seeded(log))
          log.recipe.id,
    };
    final annaEver = {
      for (final log in logs)
        if (log.entry.createdBy?.username == 'anna') log.recipe.id,
    };
    // Without the recipes cook_log_repository_test.dart logs for Anna
    // meanwhile.
    final onlyBen = {
      for (final log in logs)
        if (log.entry.createdBy?.username == 'ben' && seeded(log))
          log.recipe.id,
    }.difference(annaEver).difference(await idsOf(_loggedByOtherTests));
    printOnFailure('never $never, Anna $annaCooked, only Ben $onlyBen');

    expect(never, isNotEmpty);
    expect(never.intersection(annaCooked), isEmpty);
    // Ben's cooking doesn't count for Anna.
    expect(never, containsAll(onlyBen));
  });

  test(
    '"created on or after" filters by the day the recipe was added',
    () async {
      final page = await anna.recipes.search(
        const RecipeQuery(sort: RecipeSort.newest),
        pageSize: 100,
      );
      expect(page.hasMore, isFalse);
      final created = [for (final recipe in page.items) recipe.createdAt];
      expect(created, everyElement(isNotNull));
      final newest = page.items.first;
      final day = CalendarDay.of(newest.createdAt!.toLocal());

      Future<Set<int>> after(CalendarDay day) async => {
        for (final recipe in (await anna.recipes.search(
          RecipeQuery(createdAfter: day.atLocalTime()),
          pageSize: 100,
        )).items)
          recipe.id,
      };

      // A day either way for the server's time zone.
      expect(await after(day.addDays(-1)), contains(newest.id));
      expect(await after(day.addDays(2)), isNot(contains(newest.id)));
      final oldest = page.items.last;
      final oldestDay = CalendarDay.of(oldest.createdAt!.toLocal());
      expect(await after(oldestDay.addDays(-1)), hasLength(page.items.length));
    },
  );
}

/// The seeded recipes other test files log cooking for, as Anna, and delete
/// again while the tests run.
const _loggedByOtherTests = {
  'Karottensuppe mit Ingwer',
  'Apfelkuchen vom Blech',
};
