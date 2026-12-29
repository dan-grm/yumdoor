import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/app/locale.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/app/session.dart';
import 'package:yumdoor/domain/models/cooking_timer.dart';
import 'package:yumdoor/features/cooking/cooking_providers.dart';
import 'package:yumdoor/platform/timers/timer_alert_service.dart';

import '../../../fakes/app_overrides.dart';
import '../../../fakes/fake_alert_channels.dart';
import '../../../fakes/in_memory_local_store.dart';

void main() {
  late InMemoryLocalStore store;
  late FakeAlertChannels alerts;
  late ProviderContainer container;
  var now = DateTime.utc(2026, 11, 14, 18);

  setUp(() {
    store = InMemoryLocalStore();
    alerts = FakeAlertChannels();
    container = ProviderContainer(
      overrides: [
        ...appOverrides(
          tokenStore: loggedInTokenStore(),
          localStore: store,
          timerAlerts: ChannelTimerAlertService(alerts),
        ),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);
    container.read(localeOverrideProvider.notifier).set(const Locale('de'));
  });

  CookingTimersController controller() =>
      container.read(cookingTimersControllerProvider(7).notifier);
  List<CookingTimer> timers() =>
      container.read(cookingTimersControllerProvider(7));

  test('two timers started at the same moment get their own ids', () async {
    await controller().start(label: 'A', duration: const Duration(minutes: 1));
    await controller().start(label: 'B', duration: const Duration(minutes: 1));

    expect(timers().map((t) => t.id).toSet(), hasLength(2));
    controller().remove(timers().first.id);
    expect(timers().map((t) => t.label), ['B']);
  });

  test('finished timers alert together, with their own tags', () async {
    alerts
      ..notificationAccess = NotificationAccess.granted
      ..isVisible = false;
    await controller().start(label: 'A', duration: const Duration(minutes: 1));
    await controller().start(label: 'B', duration: const Duration(minutes: 1));
    controller().nameRecipe('Suppe');

    now = now.add(const Duration(minutes: 1));
    await controller().tick();

    expect(alerts.notifications.map((n) => (n.$1, n.$2)), [
      ('A ist fertig', 'Suppe'),
      ('B ist fertig', 'Suppe'),
    ]);
    expect(alerts.notifications.map((n) => n.$3).toSet(), hasLength(2));

    controller().remove(timers().first.id);
    expect(alerts.notifications.map((n) => n.$1), ['B ist fertig']);
  });

  test('saved timers come back at app start, without cooking mode', () async {
    await controller().start(label: 'A', duration: const Duration(minutes: 1));
    // A reload: a new app with the same storage.
    final reloaded = ProviderContainer(
      overrides: [
        ...appOverrides(
          tokenStore: loggedInTokenStore(),
          localStore: store,
          timerAlerts: ChannelTimerAlertService(alerts),
        ),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(reloaded.dispose);
    reloaded.read(localeOverrideProvider.notifier).set(const Locale('de'));

    expect(reloaded.read(allTimersProvider), hasLength(1));
    expect(reloaded.exists(cookingTimersControllerProvider(7)), isTrue);
    now = now.add(const Duration(minutes: 1));
    await reloaded.read(cookingTimersControllerProvider(7).notifier).tick();
    expect(alerts.chimes, 1);
  });

  test('rings every 5 s, with a notification every 30 s', () async {
    alerts
      ..notificationAccess = NotificationAccess.granted
      ..isVisible = false;
    await controller().start(label: 'A', duration: const Duration(minutes: 1));
    now = now.add(const Duration(minutes: 1));
    final shown = <int>[];
    for (var i = 0; i < 7; i++) {
      alerts.notifications.clear();
      await controller().tick();
      if (alerts.notifications.isNotEmpty) shown.add(i);
      now = now.add(const Duration(seconds: 5));
    }

    expect(alerts.chimes, 7);
    expect(shown, [0, 6]);
  });

  test('turning a timer off stops its sound', () async {
    await controller().start(label: 'A', duration: const Duration(minutes: 1));
    now = now.add(const Duration(minutes: 1));
    await controller().tick();
    controller().remove(timers().single.id);

    expect(alerts.stops, 1);
  });

  test('a sound that failed is reported until it works again', () async {
    alerts.soundFails = true;
    await controller().start(label: 'A', duration: const Duration(minutes: 1));
    now = now.add(const Duration(minutes: 1));
    expect(container.read(timerSoundProvider), isTrue);
    await controller().tick();
    expect(container.read(timerSoundProvider), isFalse);

    alerts.soundFails = false;
    now = now.add(const Duration(seconds: 5));
    await controller().tick();
    expect(container.read(timerSoundProvider), isTrue);
  });

  test('knows the timers of every recipe', () async {
    await controller().start(label: 'A', duration: const Duration(minutes: 1));
    await container
        .read(cookingTimersControllerProvider(8).notifier)
        .start(label: 'B', duration: const Duration(minutes: 1));

    expect(
      container.read(allTimersProvider).map((t) => (t.recipeId, t.timer.label)),
      [(7, 'A'), (8, 'B')],
    );
  });

  test('forget closes only its own notifications', () async {
    alerts
      ..notificationAccess = NotificationAccess.granted
      ..isVisible = false;
    await controller().start(label: 'A', duration: const Duration(minutes: 1));
    final other = container.read(cookingTimersControllerProvider(8).notifier);
    await other.start(label: 'B', duration: const Duration(minutes: 1));
    now = now.add(const Duration(minutes: 1));
    await controller().tick();
    await other.tick();

    controller().forget();

    expect(alerts.notifications.map((n) => n.$1), ['B ist fertig']);
  });

  test('forget stops and forgets every timer', () async {
    await controller().start(label: 'A', duration: const Duration(minutes: 1));

    controller().forget();
    now = now.add(const Duration(minutes: 2));
    await controller().tick();

    expect(timers(), isEmpty);
    expect(alerts.chimes, 0);
    expect(store.values.keys.where((k) => !k.startsWith('settings.')), isEmpty);
  });

  test('logout ends the timers', () async {
    await container.read(sessionControllerProvider.future);
    await controller().start(label: 'A', duration: const Duration(minutes: 1));

    await container.read(sessionControllerProvider.notifier).logout();

    expect(timers(), isEmpty);
    expect(store.values.keys.where((k) => !k.startsWith('settings.')), isEmpty);
  });
}
