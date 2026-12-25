import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/app/season_settings.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/domain/models/season_settings.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/fake_book_user_repositories.dart';
import '../../fakes/fake_season_repository.dart';
import '../../fakes/in_memory_local_store.dart';

void main() {
  late FakeSeasonRepository server;
  late InMemoryLocalStore local;

  /// The app on a device with [store].
  ProviderContainer start({InMemoryLocalStore? store, int user = 1}) {
    final container = ProviderContainer(
      overrides: appOverrides(
        tokenStore: loggedInTokenStore(),
        users: FakeUserRepository(const [], user),
        localStore: store ?? local,
        season: server,
      ),
    );
    addTearDown(container.dispose);
    return container;
  }

  final deviceKey =
      'seasonal-keywords.${Uri.encodeComponent(testServerUrl.toString())}.1';

  SeasonSettings add(SeasonSettings settings, int id) =>
      settings.add(5, SeasonItemKind.food, id, name: 'F$id');

  setUp(() {
    server = FakeSeasonRepository();
    local = InMemoryLocalStore();
  });

  test('saves nothing until something is changed', () async {
    final settings = await start().read(
      seasonSettingsControllerProvider.future,
    );
    expect(settings.isEmpty, isTrue);
    expect(server.saves, 0);
  });

  test('another device sees a change and keeps it', () async {
    final phone = start();
    final tablet = start(store: InMemoryLocalStore());
    await tablet.read(seasonSettingsControllerProvider.future);
    await phone
        .read(seasonSettingsControllerProvider.notifier)
        .change((s) => add(s, 1));
    // The tablet hasn't read the phone's change yet.
    await tablet
        .read(seasonSettingsControllerProvider.notifier)
        .change((s) => add(s, 2));

    expect(server.stored!.month(5).foods.keys, {1, 2});
    expect(tablet.read(seasonSettingsControllerProvider).value, server.stored);
  });

  test('keeps every one of several quick changes', () async {
    final notifier = start().read(seasonSettingsControllerProvider.notifier);
    await Future.wait([
      for (var id = 1; id <= 4; id++) notifier.change((s) => add(s, id)),
    ]);
    expect(server.stored!.month(5).foods.keys, {1, 2, 3, 4});
  });

  test('takes a change back that could not be saved', () async {
    final container = start();
    final provider = seasonSettingsControllerProvider;
    await container.read(provider.notifier).change((s) => add(s, 1));
    server.failure = const ServerFailure();

    await expectLater(
      container.read(provider.notifier).change((s) => add(s, 2)),
      throwsA(isA<ServerFailure>()),
    );
    expect(container.read(provider).value!.month(5).foods.keys, {1});
  });

  test('shows the copy of this account while the server is away', () async {
    await start()
        .read(seasonSettingsControllerProvider.notifier)
        .change((s) => add(s, 1));
    server.failure = const OfflineFailure();

    Future<SeasonSettings> load(int user) =>
        start(user: user).read(seasonSettingsControllerProvider.future);
    expect((await load(1)).month(5).foods.keys, {1});
    expect((await load(2)).isEmpty, isTrue);
  });

  test('moves the keywords of an earlier version to the server', () async {
    local.write(deviceKey, '{"5":[3],"names":{"3":"Grillen"}}');
    server
      ..stored = add(const SeasonSettings(), 1)
      ..failure = const OfflineFailure();
    // Nothing is lost while the server is away.
    final offline = await start().read(seasonSettingsControllerProvider.future);
    expect(offline.month(5).keywords, {3: 'Grillen'});
    expect(local.read(deviceKey), isNotNull);

    server.failure = null;
    final settings = await start().read(
      seasonSettingsControllerProvider.future,
    );
    expect(settings.month(5).keywords, {3: 'Grillen'});
    expect(settings.month(5).foods.keys, {1});
    expect(server.stored, settings);
    expect(local.read(deviceKey), isNull);
  });

  test('keeps what the server has when moving them fails', () async {
    local.write(deviceKey, '{"5":[3],"names":{"3":"Grillen"}}');
    server
      ..stored = add(const SeasonSettings(), 1)
      ..saveFailure = const ServerFailure();
    final settings = await start().read(
      seasonSettingsControllerProvider.future,
    );
    expect(settings.month(5).foods.keys, {1});
    expect(settings.month(5).keywords, {3: 'Grillen'});
    expect(local.read(deviceKey), isNotNull);
  });
}
