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

  /// [FreeTextReason], or no reason at all.
  other;

  /// The kind of [recommendation]'s first (strongest) reason.
  static RecommendationKind of(Recommendation recommendation) =>
      switch (recommendation.reasons.firstOrNull) {
        HighlyRated() || NotCookedSince() => highlyRated,
        InSeason() => inSeason,
        CookedRecentlyBy() => cookedRecentlyBy,
        SimilarTo() => similarTo,
        FreeTextReason() || null => other,
      };
}

/// Picks at most [limit] of [pool] in the order to show them, by weighted
/// random draw without replacement: each pick is drawn from the recipes left
/// with a chance proportional to its [Recommendation.score], so better ones
/// tend to come first and more often, but not always.
///
/// [seed] decides the draw: the same pool and seed give the same list on
/// every platform. The order of [pool] matters too; pass it in a fixed order.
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
  final random = _Lehmer(seed);
  final left = [for (final r in pool) (r, RecommendationKind.of(r))];
  final picked = <Recommendation>[];
  final shown = <RecommendationKind, int>{};
  while (picked.length < limit && left.isNotEmpty) {
    if (picked.length % window == 0) shown.clear();
    final eligible = [
      for (final (i, (_, kind)) in left.indexed)
        if ((shown[kind] ?? 0) < perKind) i,
    ];
    final from = eligible.isEmpty
        ? [for (var i = 0; i < left.length; i++) i]
        : eligible;
    final index =
        from[_pickWeighted([
          for (final i in from) left[i].$1.score,
        ], random.nextDouble())];
    final (recommendation, kind) = left.removeAt(index);
    picked.add(recommendation);
    shown[kind] = (shown[kind] ?? 0) + 1;
  }
  return picked;
}

/// A seed for [drawRecommendations] from [day] and [round], the same on
/// every platform and run.
int recommendationSeed(CalendarDay day, int round) =>
    _hash([day.year, day.month, day.day, round]);

/// The index in [weights] that [u] (0 ≤ u < 1) falls on when the weights are
/// laid end to end. Weights of 0 or less count as a tiny weight, so every
/// candidate can still be drawn.
int _pickWeighted(List<double> weights, double u) {
  const floor = 1e-6;
  final clamped = [for (final w in weights) w > floor ? w : floor];
  final total = clamped.fold(0.0, (sum, w) => sum + w);
  var target = u * total;
  for (final (i, w) in clamped.indexed) {
    if (target < w) return i;
    target -= w;
  }
  return clamped.length - 1; // Rounding.
}

const _modulus = 2147483647; // 2^31 - 1, so products stay exact on the web.
const _multiplier = 48271;

int _hash(List<int> values) {
  var hash = 1;
  for (final value in values) {
    hash = (hash + value % _modulus) % _modulus;
    hash = hash * _multiplier % _modulus;
    hash = hash * _multiplier % _modulus;
  }
  return hash;
}

/// The Lehmer (MINSTD) generator: small, and exact in JavaScript numbers, so
/// it gives the same sequence on the web as natively, unlike `Random`.
class _Lehmer {
  _Lehmer(int seed) : _state = seed % _modulus == 0 ? 1 : seed % _modulus {
    // Mix a little: close seeds start far apart.
    for (var i = 0; i < 3; i++) {
      _next();
    }
  }

  int _state;

  int _next() => _state = _state * _multiplier % _modulus;

  /// 0 (inclusive) to 1 (exclusive).
  double nextDouble() => (_next() - 1) / (_modulus - 1);
}
