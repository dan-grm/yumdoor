import 'dart:math' as math;

import '../models/calendar_day.dart';
import '../models/recommendation.dart';

/// What kind of reason a recommendation is mainly suggested for, to mix
/// kinds in a list ([drawRecommendations]).
enum RecommendationKind {
  /// [HighlyRated] or [NotCookedSince].
  highlyRated,

  /// [InSeason].
  inSeason,

  /// [CookedRecentlyBy].
  cookedRecentlyBy,

  /// [SimilarTo].
  similarTo,

  /// [NeverCooked].
  neverCooked,

  /// [NewlyAdded].
  newlyAdded,

  /// [FreeTextReason], or no reason at all.
  other;

  /// The kind of [recommendation]'s first (strongest) reason.
  static RecommendationKind of(Recommendation recommendation) =>
      switch (recommendation.reasons.firstOrNull) {
        HighlyRated() || NotCookedSince() => highlyRated,
        InSeason() => inSeason,
        CookedRecentlyBy() => cookedRecentlyBy,
        SimilarTo() => similarTo,
        NeverCooked() => neverCooked,
        NewlyAdded() => newlyAdded,
        FreeTextReason() || null => other,
      };
}

/// Picks at most [limit] of [pool] in the order to show them, by weighted
/// random draw without replacement: each pick is drawn from the recipes left
/// with a chance proportional to its [Recommendation.score], so better ones
/// tend to come first and more often, but not always.
///
/// [seed] decides the draw. Each recipe gets its own random key from [seed]
/// and its id (Efraimidis–Spirakis: `ln(u) / score`), and picks go by key.
/// So the same pool and seed give the same list on every platform, whatever
/// the order of [pool], and a recipe that drops out or changes score keeps
/// the others in their order (only the variety cap may move a held-back
/// recipe up).
///
/// **Variety:** within each block of [window] places (1–10, 11–20, …), at
/// most [perKind] recommendations have the same [RecommendationKind]. A pick
/// is drawn from the recipes whose kind is still below that cap; only when
/// none is left is it drawn from all of them.
List<Recommendation> drawRecommendations(
  List<Recommendation> pool, {
  required int limit,
  required int seed,
  required int perKind,
  required int window,
}) {
  RangeError.checkNotNegative(limit, 'limit');
  RangeError.checkValueInInterval(perKind, 1, window, 'perKind');
  // Best key first; ties (practically never) by recipe id.
  final left =
      [
        for (final r in pool)
          (r, RecommendationKind.of(r), _key(seed, r.recipe.id, r.score)),
      ]..sort((a, b) {
        final byKey = b.$3.compareTo(a.$3);
        return byKey != 0 ? byKey : a.$1.recipe.id.compareTo(b.$1.recipe.id);
      });
  final picked = <Recommendation>[];
  final shown = <RecommendationKind, int>{};
  while (picked.length < limit && left.isNotEmpty) {
    if (picked.length % window == 0) shown.clear();
    // The best key among the kinds below the cap is a weighted draw among
    // them; if every kind is at the cap, the best of all.
    var index = left.indexWhere((e) => (shown[e.$2] ?? 0) < perKind);
    if (index < 0) index = 0;
    final (recommendation, kind, _) = left.removeAt(index);
    picked.add(recommendation);
    shown[kind] = (shown[kind] ?? 0) + 1;
  }
  return picked;
}

/// A seed for [drawRecommendations] from [day] and [round], the same on
/// every platform and run.
int recommendationSeed(CalendarDay day, int round) =>
    _hash([day.year, day.month, day.day, round]);

/// [items] in a random order decided by [seed] and each item's [idOf], the
/// same on every platform and run, whatever the order of [items]. Unrelated
/// to the order [drawRecommendations] gives the same ids for the same seed.
List<T> seededShuffle<T>(
  Iterable<T> items, {
  required int seed,
  required int Function(T item) idOf,
}) {
  final keyed =
      [
        for (final item in items)
          (item, idOf(item), _hash([seed, _shuffleSalt, idOf(item)])),
      ]..sort((a, b) {
        final byKey = a.$3.compareTo(b.$3);
        return byKey != 0 ? byKey : a.$2.compareTo(b.$2);
      });
  return [for (final (item, _, _) in keyed) item];
}

/// Tells the keys of [seededShuffle] from those of [drawRecommendations].
const _shuffleSalt = 0x5eed;

/// The Efraimidis–Spirakis key of a recipe: `ln(u) / weight`, with `u` in
/// (0, 1) from [seed] and [recipeId]. The recipes with the highest keys are
/// a weighted draw without replacement. Scores of 0 or less count as a tiny
/// weight, so every recipe can still be drawn.
double _key(int seed, int recipeId, double score) {
  final u = (_hash([seed, recipeId]) + 0.5) / 4294967296;
  return math.log(u) / math.max(score, 1e-6);
}

/// A 32-bit hash of [values], spread so that close inputs give unrelated
/// results. Uses only operations that are exact in JavaScript numbers, so
/// it is the same on the web as natively.
int _hash(List<int> values) {
  var hash = 0;
  for (final value in values) {
    hash = _mix((hash + 0x9e3779b9 + (value & _mask32)) & _mask32);
  }
  return hash;
}

const _mask32 = 0xffffffff;

/// The `lowbias32` integer finalizer by Chris Wellons.
int _mix(int x) {
  x ^= x >> 16;
  x = _mul32(x, 0x7feb352d);
  x ^= x >> 15;
  x = _mul32(x, 0x846ca68b);
  x ^= x >> 16;
  return x;
}

/// [a] × [b] modulo 2^32, for [a] and [b] below 2^32, without products above
/// 2^53.
int _mul32(int a, int b) {
  final low = (a & 0xffff) * b;
  final high = ((a >> 16) * b) & 0xffff;
  return (low + high * 0x10000) & _mask32;
}
