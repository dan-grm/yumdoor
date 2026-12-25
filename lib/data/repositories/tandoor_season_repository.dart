import 'dart:convert';

import 'package:tandoor_api/tandoor_api.dart' as api;

import '../../core/failures.dart';
import '../../domain/models/season_settings.dart';
import '../../domain/repositories/season_repository.dart';
import '../api/api_failures.dart';
import '../mappers/mapping.dart';
import 'current_user.dart';

/// The key of the season settings in the `search` JSON of a saved search.
const _marker = 'yumdoor_season';

/// Whether the saved search with [search] holds season settings rather than
/// a search.
bool isSeasonFilter(String search) => _read(search) != null;

SeasonSettings? _read(String search) {
  try {
    final json = jsonDecode(search);
    if (json is Map<String, Object?>) {
      if (json[_marker] case final Map<String, Object?> months) {
        return SeasonSettings.fromJson(months);
      }
    }
  } on FormatException {
    // Another program's.
  }
  return null;
}

/// Keeps the settings in a saved search of the user's own: Tandoor has no
/// place for settings of other apps, and this one is per user and holds any
/// text (docs/TANDOOR_API.md#season-settings).
class TandoorSeasonRepository implements SeasonRepository {
  TandoorSeasonRepository(this._api, {CurrentUser? currentUser})
    : _currentUser = currentUser ?? CurrentUser(_api);

  final api.ApiApi _api;
  final CurrentUser _currentUser;

  /// The most Tandoor gives per page.
  static const _pageSize = 200;

  @override
  Future<SeasonSettings?> load() =>
      guardRequest(() async => (await _find()).stored?.settings);

  /// The stored settings, and the names of the user's saved searches (all of
  /// them only if there are no settings).
  Future<({({int id, SeasonSettings settings})? stored, Set<String> names})>
  _find() async {
    final userId = await _currentUser.id();
    final names = <String>{};
    for (var page = 1; ; page++) {
      final body = requireBody(
        (await _api.apiCustomFilterList(page: page, pageSize: _pageSize)).data,
      );
      for (final filter in body.results) {
        // Those shared by others are theirs.
        if (filter.createdBy != userId) continue;
        names.add(filter.name);
        if (_read(filter.search) case final settings?) {
          final id = requireId(filter.id, 'CustomFilter');
          return (stored: (id: id, settings: settings), names: names);
        }
      }
      if (body.next == null) return (stored: null, names: names);
    }
  }

  @override
  Future<void> save(SeasonSettings settings) async {
    final search = jsonEncode({_marker: settings.toJson(), 'version': '2'});
    var names = const <String>{};
    Future<bool> update() => guardRequest(() async {
      final (:stored, names: taken) = await _find();
      names = taken;
      if (stored == null) return false;
      await _api.apiCustomFilterPartialUpdate(
        id: stored.id,
        patchedCustomFilter: api.PatchedCustomFilter((b) => b..search = search),
      );
      return true;
    });

    if (await update()) return;
    try {
      await guardRequest(() async {
        // Names are unique per space, so each user's needs its own. It is
        // taken if the user saved a search of theirs over the settings.
        final base = 'Yumdoor Saison #${await _currentUser.id()}';
        var name = base;
        for (var i = 2; names.contains(name); i++) {
          name = '$base ($i)';
        }
        await _api.apiCustomFilterCreate(
          customFilter: api.CustomFilter(
            (b) => b
              ..name = name
              ..search = search,
          ),
        );
      });
    } on ServerFailure {
      // The name is taken: another device of the user was faster.
      if (!await update()) rethrow;
    }
  }
}
