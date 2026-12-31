import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/app/offline.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/app/repository_providers.dart';
import 'package:yumdoor/app/session.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/data/api/tandoor_dio.dart';
import 'package:yumdoor/domain/models/session.dart';
import 'package:yumdoor/platform/token_store/token_store.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/fake_auth_repository.dart';
import '../../fakes/fake_connectivity_service.dart';
import '../../fakes/fake_cookieless_requests.dart';
import '../../fakes/fake_draft_store.dart';
import '../../fakes/fake_offline_cache.dart';
import '../../fakes/in_memory_token_store.dart';
import '../../fakes/in_memory_local_store.dart';

void main() {
  late InMemoryTokenStore store;
  late FakeAuthRepository auth;
  late FakeConnectivityService connectivity;
  late FakeOfflineCache offlineCache;
  late FakeDraftStore drafts;
  late InMemoryLocalStore localStore;
  late ProviderContainer container;

  void start(InMemoryTokenStore tokenStore, {bool web = false}) {
    store = tokenStore;
    container = ProviderContainer(
      overrides: [
        ...appOverrides(
          tokenStore: store,
          auth: auth,
          connectivity: connectivity,
          offlineCache: offlineCache,
          drafts: drafts,
          localStore: localStore,
        ),
        if (web)
          cookielessRequestsProvider.overrideWithValue(
            FakeCookielessRequests(),
          ),
      ],
    );
    addTearDown(container.dispose);
  }

  SessionController controller() =>
      container.read(sessionControllerProvider.notifier);

  Future<Session?> session() =>
      container.read(sessionControllerProvider.future);

  setUp(() {
    auth = FakeAuthRepository();
    connectivity = FakeConnectivityService();
    offlineCache = FakeOfflineCache();
    drafts = FakeDraftStore();
    localStore = InMemoryLocalStore();
  });

  test('restores the stored session without asking the server', () async {
    start(loggedInTokenStore());

    expect(
      await session(),
      Session(
        serverUrl: testServerUrl,
        token: FakeAuthRepository.deviceToken,
        deviceTokenId: FakeAuthRepository.deviceTokenId,
      ),
    );
    expect(auth.verified, isEmpty);
    expect(
      container.read(tandoorConnectionProvider),
      TandoorConnection(testServerUrl, FakeAuthRepository.deviceToken),
    );
  });

  test('has no session without a stored token', () async {
    start(InMemoryTokenStore(serverUrl: testServerUrl));

    expect(await session(), isNull);
    // Riverpod wraps the StateError in a ProviderException.
    expect(
      () => container.read(tandoorConnectionProvider),
      throwsA(predicate((e) => '$e'.contains('Not logged in'))),
    );
  });

  test('password login stores the device token, not the password', () async {
    start(InMemoryTokenStore());
    await session();

    await controller().loginWithPassword(
      testServerUrl,
      username: 'anna',
      password: 'anna-dev-only',
    );

    expect((await session())?.token, FakeAuthRepository.deviceToken);
    expect(store.serverUrl, testServerUrl);
    expect(
      store.token,
      const StoredToken(
        FakeAuthRepository.deviceToken,
        id: FakeAuthRepository.deviceTokenId,
      ),
    );
  });

  test('a failed login leaves the session as it was', () async {
    start(InMemoryTokenStore());
    await session();

    await expectLater(
      controller().loginWithPassword(
        testServerUrl,
        username: 'anna',
        password: 'wrong',
      ),
      throwsA(isA<InvalidCredentialsFailure>()),
    );
    expect(await session(), isNull);
    expect(store.token, isNull);
  });

  test('token login stores the token without an id', () async {
    start(InMemoryTokenStore());
    await session();

    await controller().loginWithToken(testServerUrl, 'tda_pasted');

    expect(store.token, const StoredToken('tda_pasted'));
  });

  group('logout', () {
    test('forgets ticked-off ingredients, keeps other local state', () async {
      localStore
        ..write('cooking-progress.7', '{}')
        ..write('cooking-progress.8', '{}')
        ..write('other', 'bleibt');
      start(loggedInTokenStore());
      await session();

      await controller().logout();

      expect(localStore.values, {'other': 'bleibt'});
    });

    test('revokes the device token and keeps the server URL', () async {
      start(loggedInTokenStore());
      final before = await session();

      await controller().logout();

      expect(auth.revoked, [before]);
      expect(await session(), isNull);
      expect(store.token, isNull);
      expect(store.serverUrl, testServerUrl);
      expect(offlineCache.clearCount, 1);
      // The user was asked before (confirmAndLogout).
      expect(offlineCache.keptShoppingQueue, isFalse);
      expect(drafts.clearCount, 1);
    });

    test('still logs out when offline, without revoking', () async {
      connectivity.isOnline = false;
      start(loggedInTokenStore());
      await session();

      await controller().logout();

      expect(auth.revoked, isEmpty);
      expect(await session(), isNull);
      expect(offlineCache.clearCount, 1);
    });

    test('still logs out when revoking fails', () async {
      start(loggedInTokenStore());
      await session();
      auth.failure = const OfflineFailure();

      await controller().logout();

      expect(await session(), isNull);
      expect(store.token, isNull);
    });
  });

  group('checkToken', () {
    test('runs once at the start of the web app', () async {
      start(loggedInTokenStore(), web: true);
      auth.rejectedTokens.add(FakeAuthRepository.deviceToken);

      expect(await session(), isNotNull);
      await pumpEventQueue();

      expect(auth.verified, hasLength(1));
      expect(await session(), isNull);
      expect(store.token, isNull);
    });

    test('at the start keeps the session offline', () async {
      start(loggedInTokenStore(), web: true);
      auth.failure = const OfflineFailure();

      await session();
      await pumpEventQueue();

      expect(await session(), isNotNull);

      // The check is made up for once the server answers again.
      auth
        ..failure = null
        ..rejectedTokens.add(FakeAuthRepository.deviceToken);
      container.read(isOfflineProvider.notifier)
        ..reportServerReachable(false)
        ..reportServerReachable(true);
      await pumpEventQueue();

      expect(await session(), isNull);
    });

    test('ends the session when the token was rejected', () async {
      start(loggedInTokenStore());
      await session();
      auth.rejectedTokens.add(FakeAuthRepository.deviceToken);

      await controller().checkToken();

      expect(await session(), isNull);
      expect(store.token, isNull);
      expect(store.serverUrl, testServerUrl);
      expect(offlineCache.clearCount, 1);
      // Nobody was asked: unsent check-offs wait for the next login.
      expect(offlineCache.keptShoppingQueue, isTrue);
      expect(drafts.clearCount, 1);
    });

    test('keeps the session when the token still works', () async {
      start(loggedInTokenStore());
      await session();

      await controller().checkToken();

      expect(await session(), isNotNull);
    });

    test('keeps the session when the server cannot be reached', () async {
      start(loggedInTokenStore());
      await session();
      auth.failure = const OfflineFailure();

      await controller().checkToken();

      expect(await session(), isNotNull);
    });

    test('checks once for many rejected requests at a time', () async {
      start(loggedInTokenStore());
      await session();

      await Future.wait([
        controller().checkToken(),
        controller().checkToken(),
        controller().checkToken(),
      ]);

      expect(auth.verified, hasLength(1));
    });
  });
}
