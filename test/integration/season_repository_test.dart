@Tags(['integration'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/data/api/tandoor_dio.dart';
import 'package:yumdoor/data/repositories/tandoor_repositories.dart';
import 'package:yumdoor/domain/models/season_settings.dart';

import 'seeded_tandoor.dart';

// Season settings in a saved search of the seeded Tandoor.
void main() {
  final tandoor = SeededTandoor.load();
  final open = <TandoorRepositories>[];

  TandoorRepositories session(String user) {
    final repositories = TandoorRepositories(
      TandoorConnection(tandoor.baseUrl, tandoor.token(user)),
    );
    open.add(repositories);
    return repositories;
  }

  tearDown(() {
    for (final repositories in open) {
      repositories.close();
    }
    open.clear();
  });

  test('are stored per user and hidden from the saved searches', () async {
    final before = {
      for (final user in ['anna', 'ben'])
        user: await session(user).season.load() ?? const SeasonSettings(),
    };
    addTearDown(() async {
      for (final MapEntry(key: user, value: settings) in before.entries) {
        await session(user).season.save(settings);
      }
    });
    final searches = await session('anna').savedFilters.savedFilters();

    SeasonSettings food(int id) => const SeasonSettings().add(
      4,
      SeasonItemKind.food,
      id,
      name: 'Bärlauch "$id"',
    );
    await session('anna').season.save(food(1));
    await session('ben').season.save(food(2));
    await session('anna').season.save(food(3));

    // As on another device.
    expect(await session('anna').season.load(), food(3));
    expect(await session('ben').season.load(), food(2));
    expect(
      [for (final f in await session('anna').savedFilters.savedFilters()) f.id],
      [for (final f in searches) f.id],
    );
  });
}
