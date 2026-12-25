import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/domain/models/calendar_day.dart';
import 'package:yumdoor/domain/models/season_settings.dart';
import 'package:yumdoor/domain/models/recipe_summary.dart';
import 'package:yumdoor/domain/models/recommendation.dart';
import 'package:yumdoor/domain/models/user_ref.dart';
import 'package:yumdoor/domain/services/recommendation_draw.dart';

Recommendation suggestion(
  int id,
  RecommendationReason? reason, {
  double score = 0.3,
}) => Recommendation(
  recipe: RecipeSummary(id: id, name: 'Rezept $id'),
  score: score,
  reasons: [?reason],
);

const season = RecommendationReason.inSeason(
  SeasonItem(kind: SeasonItemKind.keyword, id: 1, name: 'Herbst'),
);
const rated = RecommendationReason.highlyRated(5);

List<int> ids(List<Recommendation> list) => [for (final r in list) r.recipe.id];

void main() {
  test('names the kind of the strongest reason', () {
    final date = DateTime(2026, 11, 1);
    expect(
      [
        for (final reason in <RecommendationReason?>[
          rated,
          RecommendationReason.notCookedSince(date),
          season,
          RecommendationReason.cookedRecentlyBy(
            const UserRef(id: 2, name: 'Anna'),
            date,
          ),
          const RecommendationReason.similarTo(
            RecipeSummary(id: 9, name: 'Linsensuppe'),
          ),
          const RecommendationReason.neverCooked(),
          RecommendationReason.newlyAdded(date),
          const RecommendationReason.freeText('Warm und schnell'),
          null,
        ])
          RecommendationKind.of(suggestion(1, reason)),
      ],
      [
        RecommendationKind.highlyRated,
        RecommendationKind.highlyRated,
        RecommendationKind.inSeason,
        RecommendationKind.cookedRecentlyBy,
        RecommendationKind.similarTo,
        RecommendationKind.neverCooked,
        RecommendationKind.newlyAdded,
        RecommendationKind.other,
        RecommendationKind.other,
      ],
    );
    expect(
      RecommendationKind.of(
        Recommendation(
          recipe: const RecipeSummary(id: 1, name: 'Kürbissuppe'),
          score: 0.5,
          reasons: [season, rated],
        ),
      ),
      RecommendationKind.inSeason,
    );
  });

  List<Recommendation> draw(
    List<Recommendation> pool, {
    int limit = 10,
    int seed = 1,
  }) => drawRecommendations(
    pool,
    limit: limit,
    seed: seed,
    perKind: 3,
    window: 10,
  );

  test('counts the cap again in each block of the window', () {
    final cooked = RecommendationReason.cookedRecentlyBy(
      const UserRef(id: 2, name: 'Anna'),
      DateTime(2026, 11, 20),
    );
    final pool = [
      for (var i = 0; i < 10; i++) suggestion(i, season),
      for (var i = 10; i < 20; i++) suggestion(i, rated),
      for (var i = 20; i < 30; i++) suggestion(i, cooked),
      for (var i = 30; i < 40; i++) suggestion(i, null, score: 0.6),
    ];

    for (var seed = 0; seed < 20; seed++) {
      final result = draw(pool, limit: 20, seed: seed);
      for (final block in [result.take(10), result.skip(10)]) {
        final counts = <RecommendationKind, int>{};
        for (final r in block) {
          final kind = RecommendationKind.of(r);
          counts[kind] = (counts[kind] ?? 0) + 1;
        }
        expect(counts.values, everyElement(lessThanOrEqualTo(3)));
      }
    }
  });

  test('a recipe dropping out leaves the others in order', () {
    final pool = [for (var i = 0; i < 30; i++) suggestion(i, null)];
    final before = ids(draw(pool, limit: 30));

    final gone = before[2];
    final after = ids(draw([...pool]..removeAt(gone), limit: 30));

    expect(after, [...before]..remove(gone));
    expect(ids(draw(pool.reversed.toList(), limit: 30)), before);
  });

  test('the first pick on close days is unrelated', () {
    final pool = [for (var i = 0; i < 40; i++) suggestion(i, null)];
    final day = CalendarDay(2026, 11, 1);
    int first(int d, int round) => draw(
      pool,
      seed: recommendationSeed(day.addDays(d), round),
    ).first.recipe.id;

    for (var gap = 1; gap <= 7; gap++) {
      // About 1 in 40 by chance.
      final sameByDay = [
        for (var d = 0; d < 80; d++)
          if (first(d, 0) == first(d + gap, 0)) d,
      ];
      final sameByRound = [
        for (var round = 0; round < 80; round++)
          if (first(0, round) == first(0, round + gap)) round,
      ];
      expect(sameByDay.length, lessThan(8), reason: 'days $gap apart');
      expect(sameByRound.length, lessThan(8), reason: 'rounds $gap apart');
    }
  });

  test('draws every recipe once, also with a score of 0', () {
    final pool = [
      for (var i = 0; i < 5; i++) suggestion(i, season, score: 0),
      suggestion(5, rated, score: 1),
    ];

    final result = draw(pool, limit: 10);

    expect(ids(result), unorderedEquals([0, 1, 2, 3, 4, 5]));
  });

  test('the same seed gives the same list', () {
    final pool = [for (var i = 0; i < 30; i++) suggestion(i, null)];

    expect(ids(draw(pool, seed: -5)), ids(draw(pool, seed: -5)));
    expect(ids(draw(pool, seed: 7)), isNot(ids(draw(pool, seed: 8))));
  });

  test('seeds differ by day and round', () {
    final day = CalendarDay(2026, 11, 26);
    final seeds = {
      for (var d = 0; d < 30; d++)
        for (var round = 0; round < 5; round++)
          recommendationSeed(day.addDays(d), round),
    };

    expect(seeds, hasLength(150));
    expect(recommendationSeed(day, 0), recommendationSeed(day, 0));
  });

  test('rejects a cap outside the window', () {
    expect(
      () => drawRecommendations(
        const [],
        limit: 1,
        seed: 1,
        perKind: 0,
        window: 10,
      ),
      throwsRangeError,
    );
  });

  group('seededShuffle', () {
    List<int> shuffle(Iterable<int> items, int seed) =>
        seededShuffle(items, seed: seed, idOf: (id) => id);

    test('keeps every item', () {
      expect(shuffle([1, 2, 3, 4, 5], 7), unorderedEquals([1, 2, 3, 4, 5]));
    });

    test('depends on the seed, not on the order of the items', () {
      final items = [for (var i = 1; i <= 8; i++) i];
      expect(shuffle(items.reversed, 7), shuffle(items, 7));
      final orders = {
        for (var seed = 0; seed < 10; seed++) shuffle(items, seed).join(','),
      };
      expect(orders.length, greaterThan(5));
    });
  });
}
