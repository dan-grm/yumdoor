import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/core/cancellation.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/domain/models/calendar_day.dart';
import 'package:yumdoor/domain/models/cook_log.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/models/ingredient.dart';
import 'package:yumdoor/domain/models/keyword.dart';
import 'package:yumdoor/domain/models/meal_plan.dart';
import 'package:yumdoor/domain/models/meal_type.dart';
import 'package:yumdoor/domain/models/recipe.dart';
import 'package:yumdoor/domain/models/recipe_query.dart';
import 'package:yumdoor/domain/models/recipe_sort.dart';
import 'package:yumdoor/domain/models/recipe_step.dart';
import 'package:yumdoor/domain/models/recipe_summary.dart';
import 'package:yumdoor/domain/models/recommendation.dart';
import 'package:yumdoor/domain/models/result_page.dart';
import 'package:yumdoor/domain/models/seasonal_keywords.dart';
import 'package:yumdoor/domain/models/user_ref.dart';
import 'package:yumdoor/domain/services/rule_based_recommendation_provider.dart';

import '../../fakes/fake_cook_log_repository.dart';
import '../../fakes/fake_food_keyword_repositories.dart';
import '../../fakes/fake_recipe_repository.dart';

const me = UserRef(id: 1, name: 'Daniel');
const anna = UserRef(id: 2, name: 'Anna');
const ben = UserRef(id: 3, name: 'Ben');

const pasta = Keyword(id: 1, name: 'Pasta');
const soup = Keyword(id: 2, name: 'Suppe');
const autumn = Keyword(id: 3, name: 'Herbst');

/// Thursday, November 26, 2026.
final today = CalendarDay(2026, 11, 26);

/// 7 pm on the day [days] days before [today], on this device's clock.
DateTime daysAgo(int days) =>
    today.addDays(-days).atLocalTime(const Duration(hours: 19));

/// A recipe the user cooked a long time ago unless [lastCooked] or
/// [neverCooked] say otherwise, so the never-cooked rule doesn't find it.
Recipe recipe(
  int id,
  String name, {
  List<int> foods = const [],
  List<Keyword> keywords = const [],
  double? rating,
  DateTime? lastCooked,
  bool neverCooked = false,
  DateTime? createdAt,
}) => Recipe(
  id: id,
  name: name,
  keywords: keywords,
  rating: rating,
  lastCooked: neverCooked ? null : lastCooked ?? daysAgo(400),
  createdAt: createdAt ?? daysAgo(500),
  steps: [
    RecipeStep(
      id: id,
      ingredients: [
        for (final food in foods)
          Ingredient(
            id: id * 100 + food,
            food: Food(id: food, name: 'Food $food'),
          ),
      ],
    ),
  ],
);

final lentilBolognese = recipe(
  1,
  'Linsen-Bolognese',
  foods: [10, 11, 12],
  keywords: [pasta],
);
final lentilSoup = recipe(
  2,
  'Linsensuppe',
  foods: [10, 11, 12, 13],
  keywords: [soup],
);
final pumpkinSoup = recipe(
  3,
  'Kürbissuppe',
  foods: [20, 12],
  keywords: [soup, autumn],
);
final appleCake = recipe(
  4,
  'Apfelkuchen',
  foods: [30],
  rating: 4.5,
  lastCooked: daysAgo(56),
);
final stirFry = recipe(
  5,
  'Gemüsepfanne',
  foods: [40],
  rating: 5,
  lastCooked: daysAgo(6),
);
final pizza = recipe(6, 'Pizza', foods: [50]);
final curry = recipe(7, 'Curry', foods: [60]);
final risotto = recipe(8, 'Risotto', foods: [70]);

void main() {
  late FakeRecipeRepository recipes;
  late FakeCookLogRepository cookLogs;
  late FakeKeywordRepository keywords;
  late SeasonalKeywords seasonal;

  void log(Recipe recipe, UserRef user, DateTime at, {int? rating}) {
    cookLogs.recipes[recipe.id] = recipe.summary;
    cookLogs.entries.add(
      CookLog(
        id: cookLogs.entries.length + 1,
        recipeId: recipe.id,
        rating: rating,
        createdBy: user,
        createdAt: at,
      ),
    );
  }

  RuleBasedRecommendationProvider provider({int parallelRequests = 4}) =>
      RuleBasedRecommendationProvider(
        recipes: recipes,
        cookLogs: cookLogs,
        keywords: keywords,
        seasonalKeywords: () async => seasonal,
        parallelRequests: parallelRequests,
      );

  MealPlan plan(Recipe recipe) => MealPlan(
    id: recipe.id,
    recipe: recipe.summary,
    servings: 2,
    fromDay: today.addDays(1),
    toDay: today.addDays(1),
    mealType: const MealType(id: 1, name: 'Abendessen'),
    createdBy: anna.id,
  );

  Future<List<Recommendation>> recommend({
    List<MealPlan> mealPlans = const [],
    Set<int> excluded = const {},
    CalendarDay? day,
    int round = 0,
    int limit = 10,
    int parallelRequests = 4,
  }) => provider(parallelRequests: parallelRequests).recommend(
    RecommendationContext(
      today: day ?? today,
      userId: me.id,
      mealPlans: mealPlans,
      excludedRecipeIds: excluded,
      round: round,
    ),
    limit: limit,
  );

  Map<int, List<RecommendationReason>> reasonsOf(List<Recommendation> list) => {
    for (final r in list) r.recipe.id: r.reasons,
  };

  Map<int, double> scoresOf(List<Recommendation> list) => {
    for (final r in list) r.recipe.id: r.score,
  };

  List<int> ids(List<Recommendation> list) => [
    for (final r in list) r.recipe.id,
  ];

  setUp(() {
    recipes = FakeRecipeRepository([
      lentilBolognese,
      lentilSoup,
      pumpkinSoup,
      pizza,
      curry,
      risotto,
    ]);
    cookLogs = FakeCookLogRepository();
    keywords = FakeKeywordRepository([pasta, soup, autumn]);
    seasonal = const SeasonalKeywords.empty();
  });

  test('has a stable id', () {
    expect(provider().id, 'rules');
    expect(RuleBasedRecommendationProvider.providerId, 'rules');
  });

  void addRated() =>
      recipes.recipes.addAll({appleCake.id: appleCake, stirFry.id: stirFry});

  group('highly rated, not cooked for a while', () {
    setUp(addRated);

    test('suggests own ratings of 4 or more not cooked for 3 weeks', () async {
      log(appleCake, me, daysAgo(56), rating: 5);
      log(stirFry, me, daysAgo(6), rating: 5);

      final result = await recommend();

      expect(reasonsOf(result), {
        appleCake.id: [
          const RecommendationReason.highlyRated(4.5),
          RecommendationReason.notCookedSince(daysAgo(56)),
        ],
      });
      final query = recipes.searches
          .singleWhere((s) => s.query.lastCookedBefore != null)
          .query;
      expect(query.minRating, 4);
      expect(CalendarDay.of(query.lastCookedBefore!), today.addDays(-21));
    });

    test('a longer break and a better rating score higher', () async {
      recipes.recipes[9] = recipe(
        9,
        'Gulasch',
        rating: 4.5,
        lastCooked: daysAgo(120),
      );
      recipes.recipes[10] = recipe(
        10,
        'Waffeln',
        rating: 5,
        lastCooked: daysAgo(56),
      );
      log(appleCake, me, daysAgo(56));
      log(recipes.recipes[9]!, me, daysAgo(120));
      log(recipes.recipes[10]!, me, daysAgo(56));

      final scores = scoresOf(await recommend());

      expect(scores.keys, unorderedEquals([9, 10, appleCake.id]));
      expect(scores[9], greaterThan(scores[10]!));
      expect(scores[10], greaterThan(scores[appleCake.id]!));
    });
  });

  group('in season', () {
    test('suggests recipes with a keyword of the month', () async {
      seasonal = SeasonalKeywords({
        11: [autumn.id],
        6: [pasta.id],
      });

      final result = await recommend();

      expect(reasonsOf(result), {
        pumpkinSoup.id: [const RecommendationReason.inSeason(autumn)],
      });
    });

    test('makes no request without a mapping for the month', () async {
      seasonal = SeasonalKeywords({
        6: [pasta.id],
      });

      expect(await recommend(), isEmpty);
      expect(
        recipes.searches.where((s) => s.query.anyKeywordIds.isNotEmpty),
        isEmpty,
      );
    });

    test('names the mapped keyword for a recipe with a child of it', () async {
      const vegetables = Keyword(id: 50, name: 'Wintergemüse');
      keywords.keywords.add(vegetables);
      seasonal = SeasonalKeywords({
        11: [vegetables.id],
      });
      recipes = _ChildKeywordSearch(recipes.recipes.values, {
        vegetables.id: [pumpkinSoup.summary],
      });

      final result = await recommend();

      expect(reasonsOf(result), {
        pumpkinSoup.id: [const RecommendationReason.inSeason(vegetables)],
      });
    });

    test('uses the stored name when the keyword cannot be loaded', () async {
      seasonal = SeasonalKeywords(
        {
          11: [autumn.id],
        },
        names: {autumn.id: autumn.name},
      );
      keywords = _OfflineKeywords();
      recipes = _ChildKeywordSearch(recipes.recipes.values, {
        autumn.id: [pizza.summary],
      });

      final result = await recommend();

      expect(reasonsOf(result), {
        pizza.id: [RecommendationReason.inSeason(autumn)],
      });
    });

    test('fails when the mapped keyword cannot be loaded', () async {
      seasonal = SeasonalKeywords({
        11: [autumn.id],
      });
      keywords = _OfflineKeywords();
      recipes = _ChildKeywordSearch(recipes.recipes.values, {
        autumn.id: [pizza.summary],
      });

      await expectLater(recommend(), throwsA(isA<OfflineFailure>()));
    });

    test('a mapping that fails to load counts as none', () async {
      log(pizza, anna, daysAgo(1));
      final rules = RuleBasedRecommendationProvider(
        recipes: recipes,
        cookLogs: cookLogs,
        keywords: keywords,
        seasonalKeywords: () async => throw StateError('Not logged in'),
      );

      final result = await rules.recommend(
        RecommendationContext(today: today, userId: me.id),
      );

      expect([for (final r in result) r.recipe.id], [pizza.id]);
    });

    test('leaves out recipes whose mapped keyword is gone', () async {
      seasonal = SeasonalKeywords({
        11: [99],
      });
      recipes = _ChildKeywordSearch(recipes.recipes.values, {
        99: [pumpkinSoup.summary],
      });

      expect(await recommend(), isEmpty);
    });
  });

  group('cooked recently by others', () {
    test('names everyone who cooked it in the last 14 days', () async {
      log(pizza, ben, daysAgo(5));
      log(pizza, anna, daysAgo(2));
      log(pizza, anna, daysAgo(4));
      log(risotto, ben, daysAgo(14));
      log(lentilSoup, me, daysAgo(10));

      final result = await recommend();

      expect(reasonsOf(result)[pizza.id], [
        RecommendationReason.cookedRecentlyBy(anna, daysAgo(2)),
        RecommendationReason.cookedRecentlyBy(ben, daysAgo(5)),
      ]);
      expect(reasonsOf(result), isNot(contains(risotto.id)));
      // Own cooking isn't someone else's.
      expect(
        reasonsOf(result)[lentilSoup.id] ?? [],
        isNot(contains(isA<CookedRecentlyBy>())),
      );
    });

    test('newer and by more people scores higher', () async {
      log(pizza, anna, daysAgo(1));
      log(pizza, ben, daysAgo(1));
      log(curry, anna, daysAgo(1));
      log(risotto, anna, daysAgo(10));

      final scores = scoresOf(await recommend());

      expect(scores.keys, unorderedEquals([pizza.id, curry.id, risotto.id]));
      expect(scores[pizza.id], greaterThan(scores[curry.id]!));
      expect(scores[curry.id], greaterThan(scores[risotto.id]!));
    });
  });

  /// [recipe] rated 5 stars by the user and cooked 10 days ago, so only
  /// the similarity rule finds it.
  Recipe like(Recipe recipe) => recipes.recipes[recipe.id] = recipe.copyWith(
    rating: 5,
    lastCooked: daysAgo(10),
  );

  group('similar to liked', () {
    test('suggests recipes sharing foods and keywords', () async {
      final liked = like(lentilBolognese);

      final result = await recommend();

      // Linsensuppe shares 3 of 6 foods and keywords; Kürbissuppe 1 of 7.
      expect(reasonsOf(result), {
        lentilSoup.id: [RecommendationReason.similarTo(liked.summary)],
      });
      // The source and the candidates are loaded only to compare, not as if
      // the user opened them.
      expect(recipes.unopenedFetches, [liked.id, 2, 3]);
      expect(recipes.fetchCount, 3);
    });

    test('takes a source from the cook log without loading it', () async {
      final liked = like(lentilBolognese);
      log(liked, anna, daysAgo(20));

      final result = await recommend();

      expect(reasonsOf(result)[lentilSoup.id], [
        RecommendationReason.similarTo(liked.summary),
      ]);
      expect(recipes.unopenedFetches, unorderedEquals([2, 3]));
    });

    test('ignores recipes rated below 4', () async {
      recipes.recipes[lentilBolognese.id] = lentilBolognese.copyWith(
        rating: 3.5,
        lastCooked: daysAgo(10),
      );

      expect(await recommend(), isEmpty);
      expect(recipes.fetchCount, 0);
    });

    test('names the closest of them', () async {
      final noodles = recipe(
        9,
        'Nudeln mit Tomaten',
        foods: [11, 80],
        keywords: [pasta],
      );
      recipes.recipes[noodles.id] = noodles;
      final bolognese = like(lentilBolognese);
      like(pumpkinSoup);

      final result = await recommend();

      expect(reasonsOf(result)[lentilSoup.id], [
        RecommendationReason.similarTo(bolognese.summary),
      ]);
      expect(reasonsOf(result)[noodles.id], [
        RecommendationReason.similarTo(bolognese.summary),
      ]);
    });

    group('sources', () {
      /// Liked recipes 400… with one food 4000… each, and an unrated one.
      List<Recipe> addLiked(int count) {
        recipes.recipes[499] = recipe(499, 'Ungeliebt', foods: [4099]);
        return [
          for (var i = 0; i < count; i++)
            like(recipe(400 + i, 'Liebling $i', foods: [4000 + i])),
        ];
      }

      /// The ids of the sources of the last [recommend], from the foods it
      /// searched for.
      Set<int> sources() => {
        for (final id
            in recipes.searches
                .lastWhere((s) => s.query.anyFoodIds.isNotEmpty)
                .query
                .anyFoodIds)
          id - 3600,
      };

      test('are up to 3 highly rated recipes', () async {
        final liked = addLiked(6);

        await recommend();

        expect(sources(), hasLength(3));
        expect(liked.map((r) => r.id), containsAll(sources()));
      });

      test('are the same for the same day and round', () async {
        addLiked(6);

        await recommend(round: 2);
        final first = sources();
        await recommend(round: 2);

        expect(sources(), first);
      });

      test('rotate across days and rounds', () async {
        addLiked(6);
        final byDay = <String>{};
        final byRound = <String>{};
        final seen = <int>{};

        for (var i = 0; i < 10; i++) {
          await recommend(day: today.addDays(i));
          byDay.add((sources().toList()..sort()).join(','));
          seen.addAll(sources());
          await recommend(round: i);
          byRound.add((sources().toList()..sort()).join(','));
          seen.addAll(sources());
        }

        expect(byDay.length, greaterThanOrEqualTo(4));
        expect(byRound.length, greaterThanOrEqualTo(4));
        expect(seen, hasLength(6));
      });

      test('prefer recipes not cooked in the last 7 days', () async {
        final [fresh1, fresh2, fresh3, cooked1, cooked2] = addLiked(5);
        log(cooked1, me, daysAgo(2));
        log(cooked2, me, daysAgo(6));

        for (var round = 0; round < 10; round++) {
          await recommend(round: round);

          expect(sources(), {fresh1.id, fresh2.id, fresh3.id});
        }
      });

      test('fill up with recently cooked ones', () async {
        final [fresh, cooked1, cooked2] = addLiked(3);
        log(cooked1, me, daysAgo(2));
        log(cooked2, me, daysAgo(6));

        await recommend();

        expect(sources(), {fresh.id, cooked1.id, cooked2.id});
      });

      test('prefer recipes not planned this week', () async {
        final [planned, ...others] = addLiked(4);

        for (var round = 0; round < 10; round++) {
          await recommend(round: round, mealPlans: [plan(planned)]);

          expect(sources(), {for (final r in others) r.id});
        }
      });

      test('stay the same when a suggestion is excluded', () async {
        final liked = addLiked(6);
        await recommend();
        final before = sources();

        await recommend(excluded: {before.first, liked.first.id});

        expect(sources(), before);
      });

      test('are found without the cook log', () async {
        final liked = like(lentilBolognese);
        cookLogs.failure = const ServerFailure(statusCode: 500);

        expect(reasonsOf(await recommend()), {
          lentilSoup.id: [RecommendationReason.similarTo(liked.summary)],
        });
      });
    });

    test('stays within the request budget', () async {
      // 10 liked recipes and 30 others sharing their food.
      for (var i = 0; i < 10; i++) {
        like(recipe(400 + i, 'Liebling $i', foods: [10, 4000 + i]));
      }
      for (var i = 0; i < 30; i++) {
        recipes.recipes[500 + i] = recipe(500 + i, 'Linsen $i', foods: [10]);
      }

      await recommend();

      // Similarity: the liked recipes, one search by foods (no keywords),
      // 8 recipes loaded (sources included). Plus the highly rated,
      // never cooked and newly added rules, one search each.
      expect(recipes.fetchCount, 8);
      final searches = [
        for (final s in recipes.searches) (s.query, s.pageSize),
      ];
      expect(searches, hasLength(5));
      expect(searches.where((s) => s.$1.minRating != null).map((s) => s.$2), [
        20,
        100,
      ]);
      expect(searches.singleWhere((s) => s.$1.anyFoodIds.isNotEmpty).$2, 50);
    });
  });

  group('never cooked', () {
    Recipe untried(int id, {int createdDaysAgo = 200}) =>
        recipes.recipes[id] = recipe(
          id,
          'Unbekannt $id',
          neverCooked: true,
          createdAt: daysAgo(createdDaysAgo),
        );

    test('suggests recipes the user never cooked', () async {
      untried(60);
      untried(61);

      final result = await recommend();

      expect(reasonsOf(result), {
        60: [const RecommendationReason.neverCooked()],
        61: [const RecommendationReason.neverCooked()],
      });
      expect(
        scoresOf(result).values,
        everyElement(
          closeTo(RuleBasedRecommendationProvider.neverCookedScore, 1e-9),
        ),
      );
      final search = recipes.searches.singleWhere(
        (s) => s.query.neverCooked && s.query.createdAfter == null,
      );
      expect(
        search.query,
        const RecipeQuery(neverCooked: true, sort: RecipeSort.newest),
      );
      expect(search.pageSize, 100);
    });

    test('leaves out excluded and planned ones', () async {
      final excluded = untried(60);
      final planned = untried(61);
      untried(62);

      final result = await recommend(
        excluded: {excluded.id},
        mealPlans: [plan(planned)],
      );

      expect(ids(result), [62]);
    });

    test('only fills in: another rule\'s reason and score win', () async {
      final cookedByAnna = untried(60);
      log(cookedByAnna, anna, daysAgo(1));
      final alone = await recommend();
      recipes.failWhen = (query) => query.neverCooked;
      recipes.failure = const ServerFailure(statusCode: 500);
      final without = await recommend();

      expect(reasonsOf(alone)[60], [
        RecommendationReason.cookedRecentlyBy(anna, daysAgo(1)),
      ]);
      expect(scoresOf(alone)[60], scoresOf(without)[60]);
    });

    test('scores below highly rated, so it mixes in', () async {
      addRated();
      log(appleCake, me, daysAgo(56), rating: 5);
      expect(
        RuleBasedRecommendationProvider.neverCookedScore,
        lessThan(scoresOf(await recommend())[appleCake.id]!),
      );
    });

    test('takes 20 of them, rotating by day and round', () async {
      for (var id = 600; id < 660; id++) {
        untried(id);
      }
      Future<Set<int>> found({int day = 0, int round = 0}) async => {
        ...ids(
          await recommend(day: today.addDays(day), round: round, limit: 100),
        ),
      };

      final first = await found();
      expect(first, hasLength(20));
      expect(await found(), first);
      expect(await found(day: 1), isNot(first));
      expect(await found(round: 1), isNot(first));
      // Over a few days, most of them come up.
      final seen = {
        for (var day = 0; day < 10; day++) ...await found(day: day),
      };
      expect(seen.length, greaterThan(50));
    });

    test('rotates over pages of 100 in a large collection', () async {
      for (var id = 1000; id < 1205; id++) {
        untried(id);
      }
      final seen = <int>{};
      final pages = <int>{};
      for (var day = 0; day < 30; day++) {
        recipes.searches.clear();
        final result = await recommend(day: today.addDays(day), limit: 100);
        final requested = [
          for (final s in recipes.searches)
            if (s.query.neverCooked && s.query.createdAfter == null) s.page,
        ];
        pages.addAll(requested);
        // Page 3 has only 5: page 2 is added to it.
        if (requested.contains(3)) expect(requested, containsAll([1, 3, 2]));
        expect(result, hasLength(20), reason: 'day $day');
        seen.addAll(ids(result));
      }
      expect(pages, {1, 2, 3});
      // Newest first: page 1 holds the newest ids, page 2 the next.
      expect(seen.any((id) => id < 1105), isTrue);
      expect(seen.any((id) => id >= 1105), isTrue);
    });

    test('falls back to the first page if the drawn one is gone', () async {
      for (var id = 1000; id < 1250; id++) {
        untried(id);
      }
      // Page 2 or 3 drawn, but by then there are fewer recipes.
      recipes = _ShrinkingSearch(recipes.recipes.values);

      for (var day = 0; day < 5; day++) {
        final result = await recommend(day: today.addDays(day), limit: 100);
        expect(result, hasLength(20), reason: 'day $day');
        expect(ids(result), everyElement(greaterThanOrEqualTo(1150)));
      }
    });
  });

  group('newly added', () {
    Recipe added(int id, int daysBack, {bool cooked = false}) =>
        recipes.recipes[id] = recipe(
          id,
          'Neu $id',
          neverCooked: !cooked,
          lastCooked: cooked ? daysAgo(20) : null,
          createdAt: daysAgo(daysBack),
        );

    test('suggests recipes added in the last 30 days, with the date', () async {
      final fresh = added(70, 3);
      added(71, 29);
      added(72, 30);

      final result = await recommend();

      // The never-cooked rule finds them too; "new" says that already.
      expect(reasonsOf(result), {
        70: [RecommendationReason.newlyAdded(fresh.createdAt!)],
        71: [RecommendationReason.newlyAdded(daysAgo(29))],
        // Too old to be new; still never cooked.
        72: [const RecommendationReason.neverCooked()],
      });
      final search = recipes.searches.singleWhere(
        (s) => s.query.createdAfter != null,
      );
      expect(
        search.query,
        RecipeQuery(
          createdAfter: today.addDays(-30).atLocalTime(),
          neverCooked: true,
          sort: RecipeSort.newest,
        ),
      );
    });

    test('leaves out recipes the user already cooked', () async {
      added(70, 3, cooked: true);

      expect(await recommend(), isEmpty);
    });

    test('newer ones score higher, all below highly rated', () async {
      added(70, 0);
      added(71, 15);
      added(72, 29);

      // Not added up with the never-cooked rule, which finds them too.
      final scores = scoresOf(await recommend());

      expect(scores[70], closeTo(0.25, 1e-9));
      expect(scores[71], closeTo(0.2, 1e-9));
      expect(scores[72], greaterThan(0.15));
      expect(scores[72], lessThan(scores[71]!));
      expect(
        RuleBasedRecommendationProvider.newlyAddedScore,
        lessThan(0.3),
        reason: 'the lowest highly rated score',
      );
    });

    test('each rule is its own kind in the variety cap', () async {
      for (var id = 700; id < 710; id++) {
        added(id, 2);
      }
      for (var id = 800; id < 810; id++) {
        recipes.recipes[id] = recipe(id, 'Unbekannt $id', neverCooked: true);
      }
      for (var id = 900; id < 910; id++) {
        recipes.recipes[id] = recipe(
          id,
          'Lieblingsrezept $id',
          rating: 5,
          lastCooked: daysAgo(30),
        );
      }

      final result = await recommend();

      // Three kinds, at most 3 each: the first 9 are 3 of each.
      expect(result, hasLength(10));
      final first = result.take(9).map((r) => r.reasons.first.runtimeType);
      expect(first.where((t) => t == NewlyAdded), hasLength(3));
      expect(first.where((t) => t == NeverCooked), hasLength(3));
      expect(first.where((t) => t == HighlyRated), hasLength(3));
    });
  });

  group('variety after cooking', () {
    final margherita = recipe(9, 'Pizza Margherita', foods: [50, 51]);

    setUp(() {
      recipes.recipes[margherita.id] = margherita;
      // Both found by the same rule with the same score.
      log(margherita, anna, daysAgo(1));
      log(curry, anna, daysAgo(1));
    });

    test('lowers the score of recipes like one cooked lately', () async {
      final before = scoresOf(await recommend());
      log(pizza, me, daysAgo(2));

      final after = scoresOf(await recommend());

      expect(after[margherita.id], closeTo(before[margherita.id]! * 0.3, 1e-9));
      expect(after[curry.id], before[curry.id]);
    });

    test('counts the last 3 days only', () async {
      final before = scoresOf(await recommend());
      log(pizza, me, daysAgo(3));

      expect(scoresOf(await recommend()), before);
    });

    test('draws them less often, but still draws them', () async {
      Future<int> firstPicks() async {
        var count = 0;
        for (var round = 0; round < 200; round++) {
          final result = await recommend(round: round);
          expect(ids(result), contains(margherita.id));
          if (result.first.recipe.id == margherita.id) count++;
        }
        return count;
      }

      final without = await firstPicks();
      log(pizza, me, daysAgo(1));
      final withCook = await firstPicks();

      // Half of the time, then 0.09 / (0.09 + 0.3) = 23 %.
      expect(without, inInclusiveRange(80, 120));
      expect(withCook, inInclusiveRange(25, 70));
    });

    test('compares by keywords when foods are unknown', () async {
      // Search results carry no foods.
      seasonal = SeasonalKeywords({
        11: [autumn.id],
      });
      final before = scoresOf(await recommend());
      log(
        recipe(
          10,
          'Kürbis-Kartoffelsuppe',
          foods: [90],
          keywords: [soup, autumn],
        ),
        me,
        daysAgo(1),
      );

      final after = scoresOf(await recommend());

      // Kürbissuppe has the same two keywords.
      expect(
        after[pumpkinSoup.id],
        closeTo(before[pumpkinSoup.id]! * 0.3, 1e-9),
      );
    });

    test('by keywords, one shared keyword is not enough', () async {
      seasonal = SeasonalKeywords({
        11: [autumn.id],
      });
      final before = scoresOf(await recommend());
      log(
        recipe(10, 'Kürbisbrot', foods: [90], keywords: [autumn]),
        me,
        daysAgo(1),
      );

      // Kürbissuppe shares "Herbst" only (Jaccard 0.5).
      expect(scoresOf(await recommend()), before);
    });
  });

  test('merges the reasons of all rules, the strongest first', () async {
    seasonal = SeasonalKeywords({
      11: [autumn.id],
    });
    log(pumpkinSoup, anna, daysAgo(1));
    log(pizza, ben, daysAgo(3));

    final result = await recommend();

    final both = result.firstWhere((r) => r.recipe.id == pumpkinSoup.id);
    expect(both.reasons, [
      const RecommendationReason.inSeason(autumn),
      RecommendationReason.cookedRecentlyBy(anna, daysAgo(1)),
    ]);
    // Better than either reason alone.
    final alone = result.firstWhere((r) => r.recipe.id == pizza.id);
    expect(both.score, greaterThan(0.35));
    expect(both.score, greaterThan(alone.score));
  });

  group('leaves out', () {
    test('recipes planned this week', () async {
      log(curry, anna, daysAgo(1));
      log(pizza, anna, daysAgo(1));

      final result = await recommend(mealPlans: [plan(curry)]);

      expect([for (final r in result) r.recipe.id], [pizza.id]);
    });

    test('recipes the user cooked in the last 7 days', () async {
      log(pizza, anna, daysAgo(2));
      log(pizza, me, daysAgo(6));
      log(curry, anna, daysAgo(2));
      log(curry, me, daysAgo(7));

      final result = await recommend();

      expect([for (final r in result) r.recipe.id], [curry.id]);
    });

    test('excluded recipes before loading similar ones', () async {
      log(like(lentilBolognese), anna, daysAgo(20));

      final result = await recommend(mealPlans: [plan(lentilSoup)]);

      expect(result, isEmpty);
      expect(recipes.fetchCount, 1); // Kürbissuppe only.
    });
  });

  group('draws the list', () {
    /// [inSeason] recipes with a keyword of the month (score 0.35), [rated]
    /// highly rated ones (0.4) and [others] cooked by Anna yesterday (0.3).
    void addPool({int inSeason = 10, int rated = 10, int others = 0}) {
      seasonal = SeasonalKeywords({
        11: [autumn.id],
      });
      for (var i = 0; i < inSeason; i++) {
        final r = recipe(100 + i, 'Herbstrezept $i', keywords: [autumn]);
        recipes.recipes[r.id] = r;
      }
      for (var i = 0; i < rated; i++) {
        final r = recipe(
          200 + i,
          'Lieblingsrezept $i',
          rating: 5,
          lastCooked: daysAgo(30),
        );
        recipes.recipes[r.id] = r;
      }
      for (var i = 0; i < others; i++) {
        final r = recipe(300 + i, 'Annas Rezept $i');
        recipes.recipes[r.id] = r;
        log(r, anna, daysAgo(1));
      }
    }

    Map<Type, int> kinds(Iterable<Recommendation> list) {
      final counts = <Type, int>{};
      for (final r in list) {
        final type = r.reasons.first.runtimeType;
        counts[type] = (counts[type] ?? 0) + 1;
      }
      return counts;
    }

    test('the same for the same day and round', () async {
      addPool(others: 5);

      final first = await recommend();

      expect(first, hasLength(10));
      expect(ids(await recommend()), ids(first));
      expect(ids(await recommend(round: 1)), ids(await recommend(round: 1)));
    });

    test('differently on another day or round', () async {
      addPool(others: 5);
      final first = ids(await recommend());

      final days = {
        for (var day = 1; day <= 5; day++)
          ids(await recommend(day: today.addDays(day))).join(','),
      };
      final rounds = {
        for (var round = 1; round <= 5; round++)
          ids(await recommend(round: round)).join(','),
      };

      expect(days, isNot(contains(first.join(','))));
      expect(days, hasLength(5));
      expect(rounds, isNot(contains(first.join(','))));
      expect(rounds, hasLength(5));
    });

    test('picks higher scores more often', () async {
      // 5 stars, cooked 12 weeks ago: 0.55. Cooked by Anna 13 days ago: 0.21.
      recipes.recipes[appleCake.id] = appleCake;
      log(appleCake, me, daysAgo(84));
      log(pizza, anna, daysAgo(13));

      final picks = <int, int>{};
      for (var round = 0; round < 200; round++) {
        final [only] = await recommend(round: round, limit: 1);
        picks[only.recipe.id] = (picks[only.recipe.id] ?? 0) + 1;
      }

      // About 0.55 / (0.55 + 0.21) = 72 % of the time, but not always.
      expect(picks[appleCake.id], inInclusiveRange(125, 165));
      expect(picks[pizza.id], inInclusiveRange(35, 75));
    });

    test('shows at most 3 of a kind per 10 while others are left', () async {
      addPool(others: 10);

      for (var round = 0; round < 20; round++) {
        final result = await recommend(round: round, limit: 9);

        expect(kinds(result), {
          InSeason: 3,
          HighlyRated: 3,
          CookedRecentlyBy: 3,
        });
      }
    });

    test('relaxes the cap only when nothing else is left', () async {
      addPool(others: 2);

      for (var round = 0; round < 20; round++) {
        final result = await recommend(round: round);

        expect(result, hasLength(10));
        // Both of the scarce kind come before any fourth of the others.
        expect(kinds(result.take(8)), {
          InSeason: 3,
          HighlyRated: 3,
          CookedRecentlyBy: 2,
        });
      }
    });

    test('keeps at most limit', () async {
      addPool(others: 5);

      expect(await recommend(limit: 3), hasLength(3));
      expect(await recommend(limit: 20), hasLength(20));
      // 25 and Kürbissuppe, which has the autumn keyword too.
      expect(await recommend(limit: 100), hasLength(26));
      recipes.searches.clear();
      expect(await recommend(limit: 0), isEmpty);
      expect(recipes.searches, isEmpty);
    });

    test('never draws excluded recipes', () async {
      addPool(others: 5);
      final planned = recipes.recipes[100]!;
      final cooked = recipes.recipes[300]!;
      log(cooked, me, daysAgo(3));

      for (var round = 0; round < 10; round++) {
        final result = ids(
          await recommend(round: round, mealPlans: [plan(planned)], limit: 30),
        );

        expect(result, hasLength(24));
        expect(result, isNot(contains(planned.id)));
        expect(result, isNot(contains(cooked.id)));
      }
    });

    test('leaves out the context\'s excluded recipes and fills up', () async {
      addPool(others: 5);
      final all = ids(await recommend(limit: 30));
      final hidden = all.take(3).toSet();

      final result = ids(await recommend(excluded: hidden, limit: 10));

      expect(result, hasLength(10));
      expect(result.toSet().intersection(hidden), isEmpty);
    });
  });

  group('a failing rule', () {
    test('leaves the others', () async {
      seasonal = SeasonalKeywords({
        11: [autumn.id],
      });
      log(pizza, anna, daysAgo(1));
      recipes
        ..failure = const ServerFailure(statusCode: 500)
        ..failWhen = (query) => query.anyKeywordIds.isNotEmpty;

      final result = await recommend();

      expect([for (final r in result) r.recipe.id], [pizza.id]);
    });

    test('without the cook log, searches still suggest', () async {
      seasonal = SeasonalKeywords({
        11: [autumn.id],
      });
      addRated();
      cookLogs.failure = const OfflineFailure();

      final result = await recommend();

      // Without dates from the cook log, too.
      expect(reasonsOf(result), {
        pumpkinSoup.id: [const RecommendationReason.inSeason(autumn)],
        appleCake.id: [const RecommendationReason.highlyRated(4.5)],
      });
    });

    test('throws when all fail', () async {
      cookLogs.failure = const OfflineFailure();
      recipes.failure = const OfflineFailure();

      expect(recommend(), throwsA(isA<OfflineFailure>()));
    });

    test('throws when nothing is left and something failed', () async {
      cookLogs.failure = const ServerFailure(statusCode: 502);

      expect(recommend(), throwsA(isA<ServerFailure>()));
    });

    test('counts results from the offline cache as offline', () async {
      cookLogs.failure = const OfflineFailure();
      recipes.fromCache = true;

      expect(recommend(), throwsA(isA<OfflineFailure>()));
    });

    test('a similar recipe that fails to load hides only itself', () async {
      like(lentilBolognese);
      recipes = _FailingFetch(recipes.recipes.values, {pumpkinSoup.id});

      final result = await recommend();

      expect([for (final r in result) r.recipe.id], [lentilSoup.id]);
    });

    test('a source that fails to load hides only itself', () async {
      like(lentilBolognese);
      like(pizza);
      recipes = _FailingFetch(recipes.recipes.values, {pizza.id});

      final result = await recommend();

      expect(reasonsOf(result)[lentilSoup.id], isNotNull);
    });

    test('the similarity rule fails when no source loads', () async {
      like(lentilBolognese);
      log(pizza, anna, daysAgo(1));
      recipes = _FailingFetch(recipes.recipes.values, {lentilBolognese.id});

      expect(ids(await recommend()), [pizza.id]);
      cookLogs.entries.clear();
      await expectLater(recommend(), throwsA(isA<ServerFailure>()));
    });
  });

  test('makes at most parallelRequests requests at once', () async {
    for (var id = 20; id < 30; id++) {
      recipes.recipes[id] = recipe(
        id,
        'Lieblingsrezept $id',
        rating: 5,
        lastCooked: daysAgo(30),
      );
    }
    final counting = _CountingCookLogs();
    cookLogs = counting;

    final result = await recommend(parallelRequests: 3);

    expect(result, hasLength(10));
    expect(counting.calls, 10);
    expect(counting.maxRunning, 3);
  });
}

/// Finds the recipes in [byKeyword] for a single keyword, as a search
/// including child keywords would.
class _ChildKeywordSearch extends FakeRecipeRepository {
  _ChildKeywordSearch(super.recipes, this.byKeyword);

  final Map<int, List<RecipeSummary>> byKeyword;

  @override
  Future<ResultPage<RecipeSummary>> search(
    RecipeQuery query, {
    int page = 1,
    int pageSize = 25,
    CancelSignal? cancel,
  }) async {
    if (query.anyKeywordIds.length == 1) {
      final items = byKeyword[query.anyKeywordIds.single] ?? const [];
      return ResultPage(items: items, totalCount: items.length, hasMore: false);
    }
    return super.search(query, page: page, pageSize: pageSize, cancel: cancel);
  }
}

/// Answers pages after the first of never-cooked searches with not found, as
/// Tandoor does for a page past the end.
class _ShrinkingSearch extends FakeRecipeRepository {
  _ShrinkingSearch(super.recipes);

  @override
  Future<ResultPage<RecipeSummary>> search(
    RecipeQuery query, {
    int page = 1,
    int pageSize = 25,
    CancelSignal? cancel,
  }) async {
    if (query.neverCooked && page > 1) throw const NotFoundFailure();
    return super.search(query, page: page, pageSize: pageSize, cancel: cancel);
  }
}

/// A keyword repository that can't reach the server.
class _OfflineKeywords extends FakeKeywordRepository {
  @override
  Future<Keyword> fetchKeyword(int id) async => throw const OfflineFailure();
}

/// Fails to load the recipes in [failing].
class _FailingFetch extends FakeRecipeRepository {
  _FailingFetch(super.recipes, this.failing);

  final Set<int> failing;

  @override
  Future<Recipe> fetchRecipe(
    int id, {
    bool allowCached = true,
    bool opened = true,
  }) async {
    if (failing.contains(id)) throw const ServerFailure(statusCode: 500);
    return super.fetchRecipe(id, allowCached: allowCached, opened: opened);
  }
}

/// Counts [lastCooked] calls and how many run at once.
class _CountingCookLogs extends FakeCookLogRepository {
  int calls = 0;
  int running = 0;
  int maxRunning = 0;

  @override
  Future<DateTime?> lastCooked(int recipeId) async {
    calls++;
    running++;
    if (running > maxRunning) maxRunning = running;
    await Future<void>.delayed(Duration.zero);
    running--;
    return super.lastCooked(recipeId);
  }
}
