import 'dart:convert';

import 'package:dio/dio.dart';

/// The saved search of a dynamic book (a Tandoor `CustomFilter`): the search
/// parameters Tandoor stored as JSON, as query parameters.
///
/// Tandoor's `filter=<id>` parameter replaces every other one, so the
/// parameters are sent next to ours instead (docs/TANDOOR_API.md).
class SavedSearch {
  SavedSearch(this.all);

  /// The saved search as JSON, `null` if it can't be read, which Tandoor
  /// couldn't either. Only the parameters that narrow the search are kept:
  /// its order, its page and what it pins to the top don't apply.
  static SavedSearch? parse(String json) {
    final Object? decoded;
    try {
      decoded = jsonDecode(json);
    } on FormatException {
      return null;
    }
    if (decoded is! Map) return null;
    final params = <String, Object>{};
    for (final MapEntry(:key, :value) in decoded.entries) {
      // JSON keys are strings.
      key as String;
      if (_ignored.contains(key) || _isEmpty(value)) continue;
      final param = _queryValue(value);
      if (param == null) return null;
      params[key] = param;
    }
    // Tandoor reads `keywords` only without `keywords_or`; one name for each
    // lets a clash with ours be seen.
    for (final MapEntry(key: alias, value: name) in _aliases.entries) {
      final value = params.remove(alias);
      if (value != null) params.putIfAbsent(name, () => value);
    }
    return SavedSearch(params);
  }

  static const _aliases = {
    'keywords': 'keywords_or',
    'foods': 'foods_or',
    'books': 'books_or',
  };

  static const _ignored = {
    'sort_order',
    'random',
    'new',
    'num_recent',
    'page',
    'page_size',
    'filter',
    'version',
  };

  /// Changes what our food and keyword parameters match, not only what the
  /// saved search's do.
  static const _global = 'include_children';

  /// Every parameter of the saved search.
  final Map<String, Object> all;

  /// The parameters that can be sent with ours.
  late final Map<String, Object> mergeable = {...all}..remove(_global);

  /// Whether the results of a request with [mergeable] have to be checked
  /// against [ids]: unless [_global] is Tandoor's default, `true`.
  bool get needsIds => all.containsKey(_global) && all[_global] != 'true';

  Future<Set<int>>? _ids;

  /// The ids of every recipe the saved search finds, loaded with [load] the
  /// first time.
  Future<Set<int>> ids(Future<Set<int>> Function() load) {
    if (_ids case final ids?) return ids;
    final ids = _ids = load();
    // A failed load is tried again next time.
    ids.catchError((Object _) {
      if (identical(_ids, ids)) _ids = null;
      return const <int>{};
    });
    return ids;
  }

  /// Whether Tandoor treats [value] as not given.
  static bool _isEmpty(Object? value) =>
      value == null || value == '' || (value is List && value.isEmpty);

  /// [value] as a query parameter, `null` for what Tandoor can't use
  /// either. Tandoor's search page saves some lists as objects (units, as
  /// `[{"id": 3, "name": "g", …}]`); their ids are what it means.
  static Object? _queryValue(Object? value) {
    String? item(Object? item) => switch (item) {
      bool() || num() || String() => '$item',
      {'id': final num id} => '$id',
      _ => null,
    };
    return switch (value) {
      List() => switch ([for (final i in value) item(i)]) {
        final items when !items.contains(null) => ListParam<String>(
          items.cast(),
          ListFormat.multi,
        ),
        _ => null,
      },
      _ => item(value),
    };
  }
}
