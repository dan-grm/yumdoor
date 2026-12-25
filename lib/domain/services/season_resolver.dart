import 'dart:async';
import 'dart:collection';

import '../../core/failures.dart';
import '../models/food.dart';
import '../models/keyword.dart';
import '../models/season_defaults.dart';
import '../models/season_settings.dart';

/// What is in season in one month, as it exists in the space.
class SeasonMonth {
  const SeasonMonth({this.keywords = const [], this.foods = const []});

  final List<SeasonItem> keywords;
  final List<SeasonItem> foods;

  List<SeasonItem> get items => [...keywords, ...foods];

  @override
  bool operator ==(Object other) {
    if (other is! SeasonMonth) return false;
    final mine = items;
    final theirs = other.items;
    return mine.length == theirs.length &&
        mine.indexed.every((entry) => theirs[entry.$1] == entry.$2);
  }

  @override
  int get hashCode => Object.hashAll(items);
}

/// Finds the keywords and foods of the space that a month's defaults and the
/// user's changes stand for.
///
/// Each default is looked up once, a few at a time; [forget] looks again,
/// e.g. for foods created since.
class SeasonResolver {
  SeasonResolver({
    required this.findKeywords,
    required this.findFoods,
    required this.fetchKeyword,
    required this.fetchFood,
  });

  /// The best matches for a name.
  final Future<List<Keyword>> Function(String name) findKeywords;
  final Future<List<Food>> Function(String name) findFoods;

  /// By id; throws a [NotFoundFailure] if it was deleted.
  final Future<Keyword> Function(int id) fetchKeyword;
  final Future<Food> Function(int id) fetchFood;

  static const _parallel = 4;

  final _found = <(SeasonItemKind, String), Future<({int id, String name})?>>{};
  final _waiting = Queue<Completer<void>>();
  var _running = 0;

  void forget() => _found.clear();

  /// What is in season in [month] after the user's [changes]: the defaults
  /// that exist in the space, then what the user added, by name. Throws a
  /// [Failure] if a lookup fails.
  Future<SeasonMonth> resolve(int month, SeasonChanges changes) async {
    final [keywords, foods] = await Future.wait([
      for (final kind in SeasonItemKind.values) _items(month, kind, changes),
    ]);
    return SeasonMonth(keywords: keywords, foods: foods);
  }

  Future<List<SeasonItem>> _items(
    int month,
    SeasonItemKind kind,
    SeasonChanges changes,
  ) async {
    final removed = changes.removed(kind);
    final defaults = [
      for (final item in seasonDefaults(month, kind))
        if (!removed.contains(item.key)) item,
    ];
    final added = changes.added(kind);
    final (found, names) =
        await (
          Future.wait([for (final item in defaults) _find(kind, item)]),
          Future.wait([
            for (final MapEntry(key: id, value: name) in added.entries)
              name.isEmpty ? _nameOf(kind, id) : Future.value(name),
          ]),
        ).wait.onError<ParallelWaitError<Object?, Object?>>(
          // Its first failure, as if there were only one lookup.
          (error, stack) =>
              Error.throwWithStackTrace(_firstError(error), stack),
        );
    final ids = <int>{};
    return [
      for (final (i, item) in found.indexed)
        if (item != null && ids.add(item.id))
          SeasonItem(
            kind: kind,
            id: item.id,
            name: item.name,
            defaultKey: defaults[i].key,
          ),
      ...[
        for (final (i, id) in added.keys.indexed)
          if (names[i] case final name? when ids.add(id))
            SeasonItem(kind: kind, id: id, name: name),
      ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())),
    ];
  }

  Object _firstError(ParallelWaitError<Object?, Object?> error) {
    final errors = error.errors as (AsyncError?, AsyncError?);
    return (errors.$1 ?? errors.$2)!.error;
  }

  Future<({int id, String name})?> _find(
    SeasonItemKind kind,
    SeasonDefault item,
  ) {
    final key = (kind, item.key);
    if (_found[key] case final found?) return found;
    final result = _found[key] = _limited(() => _look(kind, item));
    // A failure isn't kept.
    result
        .then<void>(
          (_) {},
          onError: (Object _) {
            if (identical(_found[key], result)) _found.remove(key);
          },
        )
        .ignore();
    return result;
  }

  Future<({int id, String name})?> _look(
    SeasonItemKind kind,
    SeasonDefault item,
  ) async {
    final names = [
      item.singular,
      // The search for "Tomate" finds "Tomaten" too, for "Apfel" not "Äpfel".
      if (item.plural case final plural?
          when !plural.toLowerCase().contains(item.key))
        plural,
    ];
    for (final name in names) {
      switch (kind) {
        case SeasonItemKind.keyword:
          for (final keyword in await findKeywords(name)) {
            if (item.matches(keyword.name)) {
              return (id: keyword.id, name: keyword.name);
            }
          }
        case SeasonItemKind.food:
          for (final food in await findFoods(name)) {
            if (item.matches(food.name) ||
                item.matches(food.pluralName ?? '')) {
              return (id: food.id, name: food.name);
            }
          }
      }
    }
    return null;
  }

  /// The name of an added one that was stored without; `null` if it was
  /// deleted.
  Future<String?> _nameOf(SeasonItemKind kind, int id) => _limited(() async {
    try {
      return switch (kind) {
        SeasonItemKind.keyword => (await fetchKeyword(id)).name,
        SeasonItemKind.food => (await fetchFood(id)).name,
      };
    } on NotFoundFailure {
      return null;
    }
  });

  /// Runs [task] once fewer than [_parallel] others run.
  Future<T> _limited<T>(Future<T> Function() task) async {
    if (_running >= _parallel) {
      final turn = Completer<void>();
      _waiting.add(turn);
      // Whoever finishes hands over its place.
      await turn.future;
    } else {
      _running++;
    }
    try {
      return await task();
    } finally {
      if (_waiting.isEmpty) {
        _running--;
      } else {
        _waiting.removeFirst().complete();
      }
    }
  }
}
