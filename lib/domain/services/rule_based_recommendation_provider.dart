import 'dart:async';
import 'dart:math' as math;

import '../../core/failures.dart';
import '../models/calendar_day.dart';
import '../models/cook_log.dart';
import '../models/keyword.dart';
import '../models/recipe_query.dart';
import '../models/recipe_sort.dart';
import '../models/recipe_summary.dart';
import '../models/recommendation.dart';
import '../models/result_page.dart';
import '../models/seasonal_keywords.dart';
import '../models/user_ref.dart';
import '../repositories/cook_log_repository.dart';
import '../repositories/keyword_repository.dart';
import '../repositories/recipe_repository.dart';
import 'recommendation_draw.dart';
import 'recommendation_provider.dart';

/// Suggests recipes by fixed rules on the space's data, each with the reasons
/// that brought it up:
///
/// - **Highly rated, not cooked for a while:** the current user rated it at
///   least [minRating] and last cooked it [notCookedForDays] or more days
///   ago (Tandoor's `rating_gte` and `cookedon_lte`, which count only the
///   user's own cook log).
/// - **In season:** it has a keyword the user mapped to the current month.
/// - **Cooked recently by others:** someone else in the space cooked it in
///   the last [othersWithinDays] days, labelled by name. Everyone in the space
///   counts, since normal users can't list their household.
/// - **Similar to liked:** its foods and keywords overlap with one of up to
///   [similarSources] recipes the user rated at least [minRating] by a
///   Jaccard index of at least [minSimilarity]. The sources are drawn per
///   day and round from the user's highly rated recipes, those not cooked in
///   the last [ownCookedWithinDays] days or planned this week first, so they
///   rotate (among the newest [_likedSearchSize] of them). Users who
///   rate nothing get no similar recipes.
/// - **Never cooked:** the current user never cooked it (Tandoor's
///   `timescooked=0`, which counts only the user's own cook log). The
///   candidates rotate: each day and round take one page of
///   [_neverCookedPageSize] of them, newest first, chosen by the seed, and
///   [_searchSize] of that page in a seeded order.
/// - **Newly added:** added to the space in the last [newlyAddedWithinDays]
///   days, today included, and never cooked by the user (`createdon_gte`
///   with `timescooked=0`), the newest [_searchSize], without rotation.
///
/// A recipe found by the never-cooked rule and another one keeps only the
/// other rule's reasons and score: never cooked only fills in.
///
/// Recipes planned this week and recipes the user cooked in the last
/// [ownCookedWithinDays] days are left out. Each rule gives a score from 0
/// to 1; a recipe found by several rules gets all their reasons and the
/// score `1 - (1 - a)(1 - b)…`, so more reasons make it likelier.
///
/// **Variety after cooking:** a recipe similar (Jaccard index of at least
/// [minSimilarity]) to one the user cooked in the last
/// [varietyAfterCookingDays] days has its score multiplied by
/// [varietyAfterCookingFactor]: it can still be drawn, just less often.
///
/// The list is drawn from all hits of all rules ([drawRecommendations]):
/// weighted by score, seeded with the day and [RecommendationContext.round],
/// so it stays the same all day and changes from day to day, and with at
/// most [varietyCap] recipes of the same kind of strongest reason per
/// [varietyWindow] shown.
///
/// The rules run at the same time, and each makes at most [parallelRequests]
/// requests at once. A rule that fails with a [Failure] is left out (other
/// errors are bugs and aren't caught). [recommend] throws the
/// first failure only if every rule failed, or if nothing is left to suggest
/// and a rule failed.
class RuleBasedRecommendationProvider implements RecommendationProvider {
  RuleBasedRecommendationProvider({
    required this.recipes,
    required this.cookLogs,
    required this.keywords,
    required this.seasonalKeywords,
    this.parallelRequests = 4,
  }) : assert(parallelRequests > 0, 'parallelRequests must be positive');

  /// [RuleBasedRecommendationProvider.id].
  static const providerId = 'rules';

  /// The lowest own rating, in stars, that counts as highly rated.
  static const minRating = 4;

  /// How long a highly rated recipe must not have been cooked, in days.
  static const notCookedForDays = 21;

  /// How far back other people's cooking counts, in days, today included.
  static const othersWithinDays = 14;

  /// Recipes the user cooked this many days back, today included, are left
  /// out.
  static const ownCookedWithinDays = 7;

  /// For how many of the user's highly rated recipes similar ones are
  /// looked for.
  static const similarSources = 3;

  /// The lowest Jaccard index over foods and keywords that counts as similar.
  static const minSimilarity = 0.2;

  /// At most this many recipes whose strongest reason is of the same
  /// [RecommendationKind] are shown per [varietyWindow], unless nothing else
  /// is left.
  static const varietyCap = 3;

  /// The block of places [varietyCap] counts in: places 1–10, 11–20, ….
  static const varietyWindow = 10;

  /// Recipes like one the user cooked this many days back, today included,
  /// are suggested less often.
  static const varietyAfterCookingDays = 3;

  /// What the score of a recipe like one cooked in the last
  /// [varietyAfterCookingDays] days is multiplied by.
  static const varietyAfterCookingFactor = 0.3;

  /// How far back a recipe counts as newly added, in days, today included.
  static const newlyAddedWithinDays = 30;

  /// The score of a recipe the user never cooked: below every other rule,
  /// as there are usually many, so they mix in rather than take over.
  static const neverCookedScore = 0.15;

  /// The score of a recipe added today, falling evenly towards
  /// [newlyAddedOldestScore] for one added [newlyAddedWithinDays] days ago:
  /// below highly rated (0.3 and up), as a new recipe is still untried.
  static const newlyAddedScore = 0.25;

  /// See [newlyAddedScore].
  static const newlyAddedOldestScore = 0.15;

  /// How many candidates each search rule considers.
  static const _searchSize = 20;

  /// How many never-cooked recipes, one page of them, the never-cooked rule
  /// draws its [_searchSize] candidates from per day and round.
  static const _neverCookedPageSize = 100;

  /// How many recipes each search of the similarity rule considers. Its
  /// "any of these foods" search matches most recipes (salt, onions).
  static const _similarSearchSize = 50;

  /// How many of the user's highly rated recipes, the newest, the similarity
  /// sources are drawn from.
  static const _likedSearchSize = 100;

  /// How many keywords two recipes must share at least to count as similar
  /// when they are compared by keywords only: one generic keyword
  /// ("Hauptgericht") isn't enough.
  static const _minSharedKeywords = 2;

  /// How many recipes the similarity rule loads at most to compare foods:
  /// the sources not in the cook log, then the best candidates. Search
  /// results don't carry ingredients.
  static const _similarLoads = 8;

  /// How many cook log entries are read, and how far back, for other
  /// people's cooking, the user's own, and which similarity sources were
  /// cooked lately or are already loaded. In a space
  /// that cooks more than this in [_recentDays] days, the oldest are missed.
  static const _recentLimit = 100;
  static const _recentDays = 42;

  final RecipeRepository recipes;
  final CookLogRepository cookLogs;
  final KeywordRepository keywords;

  /// The user's month → keyword mapping.
  final Future<SeasonalKeywords> Function() seasonalKeywords;

  /// How many requests each rule makes at once at most.
  final int parallelRequests;

  @override
  String get id => providerId;

  @override
  Future<List<Recommendation>> recommend(
    RecommendationContext context, {
    int limit = 10,
  }) async {
    RangeError.checkNotNegative(limit, 'limit');
    if (limit == 0) return const [];
    final today = context.today;
    final recent = _attempt(
      () => cookLogs.recent(
        limit: _recentLimit,
        since: today.addDays(-_recentDays).atLocalTime(),
      ),
    );
    Future<_Outcome<List<_Hit>>> fromRecent(
      FutureOr<List<_Hit>> Function(List<RecentCookLog> logs) rule,
    ) async => switch (await recent) {
      _Outcome(:final failure?) => _Outcome.failed(failure),
      _Outcome(:final value) => await _attempt(() async => rule(value!)),
    };

    final outcomes = await Future.wait([
      _attempt(() => _highlyRated(today)),
      _attempt(() => _inSeason(today)),
      fromRecent((logs) => _cookedByOthers(logs, context)),
      _attempt(() => _similar(recent, context)),
      _attempt(() => _neverCooked(context)),
      _attempt(() => _newlyAdded(today)),
    ]);
    final failures = [for (final outcome in outcomes) ?outcome.failure];
    if (failures.length == outcomes.length) throw failures.first;

    final excluded = _excluded((await recent).value, context);

    final byRecipe = <int, List<_Hit>>{};
    for (final outcome in outcomes) {
      for (final hit in outcome.value ?? const <_Hit>[]) {
        if (excluded.contains(hit.recipe.id)) continue;
        (byRecipe[hit.recipe.id] ??= []).add(hit);
      }
    }
    for (final hits in byRecipe.values) {
      // Never cooked only fills in: found by another rule too, a recipe
      // keeps that rule's reason and score, so being among the day's
      // never-cooked candidates doesn't raise it.
      if (hits.length > 1) {
        hits.removeWhere((hit) => hit.reasons.every((r) => r is NeverCooked));
      }
    }
    final merged = _lessLikeRecentlyCooked(
      [for (final hits in byRecipe.values) _merge(hits)],
      (await recent).value,
      context,
    );
    // Nothing to show and something failed: say what, rather than nothing.
    if (merged.isEmpty && failures.isNotEmpty) throw failures.first;
    return drawRecommendations(
      merged,
      limit: limit,
      seed: recommendationSeed(today, context.round),
      perKind: varietyCap,
      window: varietyWindow,
    );
  }

  /// [merged] with the scores of recipes like one the user cooked in the
  /// last [varietyAfterCookingDays] days (according to [logs], if they could
  /// be read) multiplied by [varietyAfterCookingFactor]. A recipe is compared
  /// by foods and keywords if a rule loaded its foods, else by keywords only
  /// ([_similarity]).
  List<Recommendation> _lessLikeRecentlyCooked(
    List<Recommendation> merged,
    List<RecentCookLog>? logs,
    RecommendationContext context,
  ) {
    final cooked = {
      for (final log in logs ?? const <RecentCookLog>[])
        if (_isOwn(log, context) &&
            _daysAgo(log.entry.createdAt, context.today) <
                varietyAfterCookingDays)
          log.recipe.id: log.recipe,
    };
    if (cooked.isEmpty) return merged;
    return [
      for (final recommendation in merged)
        if (cooked.values.any(
          (recipe) =>
              _similarity(recommendation.recipe, recipe) >= minSimilarity,
        ))
          recommendation.copyWith(
            score: recommendation.score * varietyAfterCookingFactor,
          )
        else
          recommendation,
    ];
  }

  /// The recipes not to suggest: [RecommendationContext.excludedRecipeIds],
  /// planned this week, or cooked by the user in the last
  /// [ownCookedWithinDays] days according to [logs] (if they could be read).
  Set<int> _excluded(
    List<RecentCookLog>? logs,
    RecommendationContext context,
  ) => {
    ...context.excludedRecipeIds,
    for (final plan in context.mealPlans) ?plan.recipe?.id,
    ..._cookedLately(logs ?? const [], context),
  };

  /// The recipes the user cooked in the last [ownCookedWithinDays] days
  /// according to [logs].
  Set<int> _cookedLately(
    List<RecentCookLog> logs,
    RecommendationContext context,
  ) => {
    for (final log in logs)
      if (_isOwn(log, context) &&
          _daysAgo(log.entry.createdAt, context.today) < ownCookedWithinDays)
        log.recipe.id,
  };

  /// Searches the server. Recommendations are online only: results from the
  /// offline cache count as [OfflineFailure].
  Future<List<RecipeSummary>> _search(
    RecipeQuery query, {
    int pageSize = _searchSize,
  }) async => (await _searchPage(query, pageSize: pageSize)).items;

  /// Like [_search], the whole page.
  Future<ResultPage<RecipeSummary>> _searchPage(
    RecipeQuery query, {
    int page = 1,
    required int pageSize,
  }) async {
    final result = await recipes.search(query, page: page, pageSize: pageSize);
    if (result.fromCache) throw const OfflineFailure();
    return result;
  }

  /// [_searchSize] recipes the user never cooked, drawn per day and round:
  /// from one page of them chosen by the seed (with the one before it if it
  /// holds fewer than [_searchSize], and the first page if it fails), in a
  /// seeded order.
  Future<List<_Hit>> _neverCooked(RecommendationContext context) async {
    // By creation, which has no ties, so the pages don't overlap.
    const query = RecipeQuery(neverCooked: true, sort: RecipeSort.newest);
    final seed = recommendationSeed(context.today, context.round);
    final first = await _searchPage(query, pageSize: _neverCookedPageSize);
    final pages = (first.totalCount / _neverCookedPageSize).ceil();
    var found = first.items;
    final page = pages > 1 ? seed % pages + 1 : 1;
    if (page > 1) {
      Future<List<RecipeSummary>> load(int page) async {
        if (page == 1) return first.items;
        try {
          return (await _searchPage(
            query,
            page: page,
            pageSize: _neverCookedPageSize,
          )).items;
        } on Failure {
          // Any failure, such as a page past the end (fewer recipes than a
          // moment ago): the first page is enough for today's candidates.
          return first.items;
        }
      }

      found = await load(page);
      if (found.length < _searchSize) {
        found = [...await load(page - 1), ...found];
      }
    }
    final picked = seededShuffle(
      {for (final recipe in found) recipe.id: recipe}.values,
      seed: seed,
      idOf: (recipe) => recipe.id,
    ).take(_searchSize);
    return [
      for (final recipe in picked)
        _Hit(recipe, neverCookedScore, const [
          RecommendationReason.neverCooked(),
        ]),
    ];
  }

  /// Added in the last [newlyAddedWithinDays] days and never cooked by the
  /// user, newest first.
  Future<List<_Hit>> _newlyAdded(CalendarDay today) async {
    final found = await _search(
      RecipeQuery(
        // Tandoor compares the day in its own time zone, so one day more;
        // the dates are checked on this device's calendar below.
        createdAfter: today.addDays(-newlyAddedWithinDays).atLocalTime(),
        neverCooked: true,
        sort: RecipeSort.newest,
      ),
    );
    return [
      for (final recipe in found)
        if (recipe.createdAt case final created?
            when _daysAgo(created, today) < newlyAddedWithinDays)
          _Hit(
            recipe,
            newlyAddedScore -
                (newlyAddedScore - newlyAddedOldestScore) *
                    _daysAgo(created, today) /
                    newlyAddedWithinDays,
            [RecommendationReason.newlyAdded(created)],
          ),
    ];
  }

  /// Highly rated by the user and not cooked for [notCookedForDays] days.
  Future<List<_Hit>> _highlyRated(CalendarDay today) async {
    final found = await _search(
      RecipeQuery(
        minRating: minRating,
        lastCookedBefore: today.addDays(-notCookedForDays).atLocalTime(),
        sort: RecipeSort.rating,
      ),
    );
    // Search results have no last-cooked date (docs/TANDOOR_API.md).
    final lastCooked = await _mapBounded(found, (recipe) async {
      try {
        return await cookLogs.lastCooked(recipe.id);
      } on Failure {
        // The date makes the reason richer; the recipe counts without it.
        return null;
      }
    });
    return [
      for (final (i, recipe) in found.indexed)
        if (recipe.rating case final rating? when rating >= minRating)
          _highlyRatedHit(recipe, rating, lastCooked[i], today),
    ];
  }

  _Hit _highlyRatedHit(
    RecipeSummary recipe,
    double rating,
    DateTime? lastCooked,
    CalendarDay today,
  ) {
    // 4 stars 0.3, 5 stars 0.4, plus up to 0.15 for up to 9 more weeks.
    var score = 0.3 + 0.1 * (rating - minRating).clamp(0, 1);
    if (lastCooked != null) {
      final overdue = (_daysAgo(lastCooked, today) - notCookedForDays) / 63;
      score += 0.15 * overdue.clamp(0, 1);
    }
    return _Hit(recipe, score, [
      RecommendationReason.highlyRated(rating),
      if (lastCooked != null) RecommendationReason.notCookedSince(lastCooked),
    ]);
  }

  /// Recipes with a keyword mapped to [today]'s month.
  Future<List<_Hit>> _inSeason(CalendarDay today) async {
    SeasonalKeywords mapping;
    try {
      mapping = await seasonalKeywords();
    } on Failure {
      rethrow;
    } on Object {
      // No mapping to read (not logged in, storage error): nothing in season.
      mapping = const SeasonalKeywords.empty();
    }
    final ids = mapping.forDay(today).toList()..sort();
    if (ids.isEmpty) return const [];
    // One search per keyword, so each recipe is known to have it. Searches
    // include child keywords, which a recipe may have instead. "Any of" finds
    // nothing for a deleted keyword; "all of" would ignore it and find every
    // recipe (docs/TANDOOR_API.md).
    final pages = await _mapBounded(
      ids,
      (id) =>
          _search(RecipeQuery(anyKeywordIds: {id}, sort: RecipeSort.rating)),
    );
    // The mapped keywords that recipes have only through a child keyword,
    // loaded once each; `null` if it was deleted. Other failures fail the
    // rule.
    final mapped = <int, Keyword?>{};
    Future<Keyword?> keyword(int id) async {
      if (mapped.containsKey(id)) return mapped[id];
      final stored = mapping.nameOf(id);
      if (stored != null) return mapped[id] = Keyword(id: id, name: stored);
      try {
        return mapped[id] = await keywords.fetchKeyword(id);
      } on NotFoundFailure {
        return mapped[id] = null;
      }
    }

    final hits = <_Hit>[];
    final seen = <int>{};
    for (final (i, found) in pages.indexed) {
      final id = ids[i];
      for (final recipe in found) {
        if (seen.contains(recipe.id)) continue;
        final reason =
            recipe.keywords.where((k) => k.id == id).firstOrNull ??
            await keyword(id);
        if (reason == null) continue;
        seen.add(recipe.id);
        hits.add(_Hit(recipe, 0.35, [RecommendationReason.inSeason(reason)]));
      }
    }
    return hits;
  }

  /// Recipes other people cooked in the last [othersWithinDays] days.
  List<_Hit> _cookedByOthers(
    List<RecentCookLog> logs,
    RecommendationContext context,
  ) {
    final today = context.today;
    // Per recipe, each person's newest entry; logs come newest first.
    final byRecipe = <int, Map<int, (UserRef, RecentCookLog)>>{};
    for (final log in logs) {
      final user = log.entry.createdBy;
      if (user == null || user.id == context.userId) continue;
      if (_daysAgo(log.entry.createdAt, today) >= othersWithinDays) continue;
      (byRecipe[log.recipe.id] ??= {}).putIfAbsent(user.id, () => (user, log));
    }
    return [
      for (final people in byRecipe.values)
        _othersHit(people.values.toList(), today),
    ];
  }

  _Hit _othersHit(List<(UserRef, RecentCookLog)> people, CalendarDay today) {
    people.sort((a, b) => b.$2.entry.createdAt.compareTo(a.$2.entry.createdAt));
    final newest = _daysAgo(people.first.$2.entry.createdAt, today);
    // 0.3 today down to 0.2, plus 0.05 for each other person, at most 0.4.
    final score = math.min(
      0.4,
      0.2 + 0.1 * (1 - newest / othersWithinDays) + 0.05 * (people.length - 1),
    );
    return _Hit(people.first.$2.recipe, score, [
      for (final (user, log) in people)
        RecommendationReason.cookedRecentlyBy(user, log.entry.createdAt),
    ]);
  }

  /// Recipes like some the user rated highly.
  /// Works without the cook log too, just without its help.
  Future<List<_Hit>> _similar(
    Future<_Outcome<List<RecentCookLog>>> recent,
    RecommendationContext context,
  ) async {
    final liked = await _search(
      // By creation, which has no ties (rating has, and recipes with the
      // same rating could move between pages), so the same data gives the
      // same sources.
      const RecipeQuery(minRating: minRating, sort: RecipeSort.newest),
      pageSize: _likedSearchSize,
    );
    final logs = (await recent).value ?? const <RecentCookLog>[];
    final picked = _pickSources(liked, logs, context);
    if (picked.isEmpty) return const [];

    // Search results carry no foods. Recipes in the cook log were loaded
    // with them; the others are loaded here, as part of [_similarLoads].
    final inLog = {for (final log in logs) log.recipe.id: log.recipe};
    final toLoad = [
      for (final source in picked)
        if (!inLog.containsKey(source.id)) source.id,
    ];
    Failure? sourceFailure;
    final loadedSources = await _mapBounded(
      toLoad,
      (id) => _compareOnly(id, onFailure: (e) => sourceFailure ??= e),
    );
    final loadedById = {
      for (final (i, id) in toLoad.indexed) id: loadedSources[i],
    };
    final sourceIds = {for (final source in picked) source.id};
    final sources = [
      for (final source in picked) ?(inLog[source.id] ?? loadedById[source.id]),
    ];
    final features = {for (final source in sources) source: _features(source)}
      ..removeWhere((_, f) => f.isEmpty);
    if (features.isEmpty) {
      // Nothing to compare with because loading failed: say so.
      if (sourceFailure case final failure?) throw failure;
      return const [];
    }

    final keywordIds = {
      for (final source in features.keys) ...source.keywords.map((k) => k.id),
    };
    final foodIds = {
      for (final source in features.keys) ...source.foods.map((f) => f.id),
    };
    // By the user's rating, unrated last, rather than by name: which recipes
    // make it onto the page shouldn't depend on their names.
    final searches = [
      if (keywordIds.isNotEmpty)
        RecipeQuery(anyKeywordIds: keywordIds, sort: RecipeSort.rating),
      if (foodIds.isNotEmpty)
        RecipeQuery(anyFoodIds: foodIds, sort: RecipeSort.rating),
    ];
    final pages = await _mapBounded(
      searches,
      (query) => _search(query, pageSize: _similarSearchSize),
    );

    // Search results carry keywords but not foods: rank them by keywords
    // (and whether they share a food) and load the best to compare foods.
    final sourceKeywords = [
      for (final source in features.keys)
        {for (final k in source.keywords) 'k${k.id}'},
    ];
    final excluded = _excluded(logs, context);
    final candidates = <int, ({RecipeSummary recipe, double rank})>{};
    for (final (i, found) in pages.indexed) {
      final byFood = searches[i].anyFoodIds.isNotEmpty;
      for (final recipe in found) {
        if (sourceIds.contains(recipe.id) || excluded.contains(recipe.id)) {
          continue;
        }
        final keywords = {for (final k in recipe.keywords) 'k${k.id}'};
        var rank = 0.0;
        for (final theirs in sourceKeywords) {
          rank = math.max(rank, _jaccard(keywords, theirs));
        }
        final previous = candidates[recipe.id];
        candidates[recipe.id] = (
          recipe: recipe,
          rank: (previous?.rank ?? rank) + (byFood ? 0.5 : 0),
        );
      }
    }
    final best = candidates.values.toList()
      ..sort((a, b) {
        final byRank = b.rank.compareTo(a.rank);
        return byRank != 0 ? byRank : a.recipe.id.compareTo(b.recipe.id);
      });

    Failure? candidateFailure;
    final loaded = await _mapBounded(
      best.take(_similarLoads - toLoad.length),
      (candidate) => _compareOnly(
        candidate.recipe.id,
        onFailure: (e) => candidateFailure ??= e,
      ),
    );
    if (loaded.isNotEmpty && loaded.every((r) => r == null)) {
      throw candidateFailure!;
    }

    final hits = <_Hit>[];
    for (final recipe in loaded) {
      if (recipe == null) continue;
      final own = _features(recipe);
      RecipeSummary? closest;
      var similarity = 0.0;
      for (final MapEntry(key: source, value: theirs) in features.entries) {
        final value = _jaccard(own, theirs);
        if (value > similarity) (closest, similarity) = (source, value);
      }
      if (closest == null || similarity < minSimilarity) continue;
      hits.add(
        _Hit(recipe, 0.15 + 0.35 * similarity, [
          RecommendationReason.similarTo(closest),
        ]),
      );
    }
    return hits;
  }

  /// Up to [similarSources] of [liked], the user's recipes rated at least
  /// [minRating], drawn with the seed of the day and round: those the user
  /// didn't cook in the last [ownCookedWithinDays] days (according to
  /// [logs]) and didn't plan this week first.
  List<RecipeSummary> _pickSources(
    List<RecipeSummary> liked,
    List<RecentCookLog> logs,
    RecommendationContext context,
  ) {
    final later = {
      ..._cookedLately(logs, context),
      for (final plan in context.mealPlans) ?plan.recipe?.id,
    };
    final shuffled = seededShuffle(
      [
        for (final recipe in liked)
          // Excluded recipes stay sources: skipping one suggestion shouldn't
          // replace the others similar to it.
          if ((recipe.rating ?? 0) >= minRating) recipe,
      ],
      seed: recommendationSeed(context.today, context.round),
      idOf: (recipe) => recipe.id,
    );
    return [
      ...shuffled.where((r) => !later.contains(r.id)),
      ...shuffled.where((r) => later.contains(r.id)),
    ].take(similarSources).toList();
  }

  /// The recipe [id] with its foods, loaded only to compare: not stored as
  /// opened, no offline copy. `null` if it fails, after telling [onFailure]:
  /// one recipe that can't be loaded doesn't hide the others.
  Future<RecipeSummary?> _compareOnly(
    int id, {
    required void Function(Failure failure) onFailure,
  }) async {
    try {
      final recipe = await recipes.fetchRecipe(
        id,
        allowCached: false,
        opened: false,
      );
      return recipe.summary;
    } on Failure catch (e) {
      onFailure(e);
      return null;
    }
  }

  /// Runs [task] for each of [items], at most [parallelRequests] at once,
  /// and returns the results in the order of [items].
  Future<List<R>> _mapBounded<T, R>(
    Iterable<T> items,
    Future<R> Function(T item) task,
  ) async {
    final list = items.toList();
    final results = List<R?>.filled(list.length, null);
    var next = 0;
    Future<void> worker() async {
      while (next < list.length) {
        final i = next++;
        results[i] = await task(list[i]);
      }
    }

    await Future.wait([
      for (var w = 0; w < math.min(parallelRequests, list.length); w++)
        worker(),
    ]);
    return results.cast<R>();
  }
}

/// What one rule found for one recipe.
class _Hit {
  const _Hit(this.recipe, this.score, this.reasons);

  final RecipeSummary recipe;

  /// 0 to 1 (exclusive).
  final double score;
  final List<RecommendationReason> reasons;
}

/// The result of a rule: its value, or the [Failure] it threw.
class _Outcome<T> {
  const _Outcome.value(T this.value) : failure = null;
  const _Outcome.failed(Failure this.failure) : value = null;

  final T? value;
  final Failure? failure;
}

Future<_Outcome<T>> _attempt<T>(Future<T> Function() task) async {
  try {
    return _Outcome.value(await task());
  } on Failure catch (failure) {
    return _Outcome.failed(failure);
  }
}

/// One recommendation from the hits of all rules for one recipe: the best
/// hit's reasons first.
Recommendation _merge(List<_Hit> hits) {
  // Equal hits keep the order of the rules.
  final sorted = [...hits.indexed]
    ..sort((a, b) {
      final byScore = b.$2.score.compareTo(a.$2.score);
      return byScore != 0 ? byScore : a.$1.compareTo(b.$1);
    });
  var miss = 1.0;
  for (final (_, hit) in sorted) {
    miss *= 1 - hit.score;
  }
  // Shown as the best hit has it, with foods if a rule loaded them, to
  // compare it by them.
  final best = sorted.first.$2.recipe;
  final foods = [for (final (_, hit) in sorted) hit.recipe.foods]
      .firstWhere((f) => f.isNotEmpty, orElse: () => best.foods);
  return Recommendation(
    recipe: best.copyWith(foods: foods),
    score: (1 - miss).clamp(0.0, 1.0),
    reasons: [for (final (_, hit) in sorted) ...hit.reasons],
  );
}

bool _isOwn(RecentCookLog log, RecommendationContext context) =>
    log.entry.createdBy?.id == context.userId;

/// How many days before [today] [date] is, on this device's calendar; 0 for
/// today and for dates after it.
int _daysAgo(DateTime date, CalendarDay today) =>
    math.max(0, today.differenceInDays(CalendarDay.of(date.toLocal())));

/// The recipe's foods and keywords, for comparing recipes.
Set<String> _features(RecipeSummary recipe) => {
  for (final food in recipe.foods) 'f${food.id}',
  for (final keyword in recipe.keywords) 'k${keyword.id}',
};

/// How alike [a] and [b] are, 0 to 1: the Jaccard index of their foods and
/// keywords. If the foods of either are unknown (search results have none),
/// of their keywords only, and 0 unless they share at least
/// [RuleBasedRecommendationProvider._minSharedKeywords].
double _similarity(RecipeSummary a, RecipeSummary b) {
  if (a.foods.isEmpty || b.foods.isEmpty) {
    final theirs = {for (final k in b.keywords) k.id};
    final shared = a.keywords.where((k) => theirs.contains(k.id)).length;
    if (shared < RuleBasedRecommendationProvider._minSharedKeywords) return 0;
    return _jaccard(
      {for (final k in a.keywords) 'k${k.id}'},
      {for (final k in b.keywords) 'k${k.id}'},
    );
  }
  return _jaccard(_features(a), _features(b));
}

double _jaccard(Set<String> a, Set<String> b) {
  if (a.isEmpty || b.isEmpty) return 0;
  final shared = a.intersection(b).length;
  return shared / (a.length + b.length - shared);
}
