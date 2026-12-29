import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/design/theme.dart';
import 'package:yumdoor/features/cooking/cooking_providers.dart';
import 'package:yumdoor/features/cooking/timer_banner.dart';
import 'package:yumdoor/l10n/l10n.dart';
import 'package:yumdoor/platform/timers/timer_alert_service.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/fake_alert_channels.dart';
import '../fonts.dart';
import '../golden.dart';
import '../harness.dart';

void main() {
  late FakeAlertChannels alerts;
  late DateTime now;

  setUp(() {
    alerts = FakeAlertChannels(runsInBackground: false);
    now = DateTime.utc(2026, 11, 14, 18);
  });

  /// The banner around the whole app, as in YumdoorApp, on some screen.
  Future<ProviderContainer> pump(
    WidgetTester tester, {
    ThemeData? theme,
  }) async {
    tester.view
      ..physicalSize = phoneSize
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...appOverrides(timerAlerts: ChannelTimerAlertService(alerts)),
          clockProvider.overrideWithValue(() => now),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: const Locale('de'),
          theme: theme ?? lightTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => TimerBanner(child: child!),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  builder: (_) => const Text('Blatt'),
                ),
                child: const Text('Irgendwo'),
              ),
            ),
          ),
        ),
      ),
    );
    return ProviderScope.containerOf(tester.element(find.text('Irgendwo')));
  }

  Future<void> start(ProviderContainer container, int recipe, String label) =>
      container
          .read(cookingTimersControllerProvider(recipe).notifier)
          .start(label: label, duration: const Duration(minutes: 1));

  Future<void> pass(WidgetTester tester, Duration time) async {
    now = now.add(time);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
  }

  testWidgets('a finished timer can be turned off anywhere', (tester) async {
    final container = await pump(tester);
    await start(container, 7, 'Nudeln');
    await start(container, 8, 'Soße');
    await tester.pump();
    expect(find.text('Ausschalten'), findsNothing);

    // Also above an open sheet.
    await tester.tap(find.text('Irgendwo'));
    await tester.pumpAndSettle();
    await pass(tester, const Duration(minutes: 1));
    expect(find.text('Nudeln ist fertig'), findsOneWidget);
    expect(find.text('Soße ist fertig'), findsOneWidget);
    expect(find.text('Blatt'), findsOneWidget);

    await tester.tap(find.text('Ausschalten').first);
    await tester.pump();
    expect(find.text('Nudeln ist fertig'), findsNothing);
    expect(find.text('Soße ist fertig'), findsOneWidget);
    final chimes = alerts.chimes;
    await pass(tester, const Duration(seconds: 5));
    expect(alerts.chimes, chimes + 1);

    await tester.tap(find.text('Ausschalten'));
    await tester.pump();
    await pass(tester, const Duration(minutes: 1));
    expect(alerts.chimes, chimes + 1);
    expect(container.read(allTimersProvider), isEmpty);
  });

  testWidgets('taps unlock the sound while there is a timer', (tester) async {
    final container = await pump(tester);
    await tester.tapAt(const Offset(200, 600));
    expect(alerts.unlocks, 0);

    await start(container, 7, 'Nudeln');
    await tester.pump();
    final unlocks = alerts.unlocks;
    await tester.tapAt(const Offset(200, 600));
    expect(alerts.unlocks, unlocks + 1);

    container.read(cookingTimersControllerProvider(7).notifier).forget();
    await tester.pump();
  });

  testWidgets('says that the sound is blocked, until it works', (tester) async {
    alerts.soundFails = true;
    final container = await pump(tester);
    await start(container, 7, 'Nudeln');
    await pass(tester, const Duration(minutes: 1));
    expect(find.textContaining('Tippe auf den Bildschirm'), findsOneWidget);

    alerts.soundFails = false;
    await pass(tester, const Duration(seconds: 5));
    expect(find.textContaining('Tippe auf den Bildschirm'), findsNothing);
    container.read(cookingTimersControllerProvider(7).notifier).forget();
    await tester.pump();
  });

  testWidgets('a device without sound says so', (tester) async {
    alerts.canPlaySound = false;
    final container = await pump(tester);
    await start(container, 7, 'Nudeln');
    await pass(tester, const Duration(minutes: 1));
    expect(find.textContaining('kann hier keinen Ton'), findsOneWidget);
    container.read(cookingTimersControllerProvider(7).notifier).forget();
    await tester.pump();
  });

  group('goldens', () {
    setUpAll(loadBundledFonts);
    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets('ringing in $name', tags: goldenTags, (tester) async {
        alerts.soundFails = true;
        final container = await pump(tester, theme: theme);
        await start(container, 7, 'Nudeln');
        await start(container, 8, 'Tomatensoße einkochen lassen');
        await pass(tester, const Duration(minutes: 1));

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../goldens/timer_banner_$name.png'),
        );
        for (final id in [7, 8]) {
          container.read(cookingTimersControllerProvider(id).notifier).forget();
        }
        await tester.pump();
      });
    }
  });
}
