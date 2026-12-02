import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:yumdoor/app/app.dart';
import 'package:yumdoor/app/app_info.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/design/design.dart';
import 'package:yumdoor/domain/models/user_ref.dart';
import 'package:yumdoor/features/auth/login_screen.dart';
import 'package:yumdoor/features/home/home_screen.dart';
import 'package:yumdoor/features/settings/settings_screen.dart';
import 'package:yumdoor/design/components/filter_chips.dart';
import 'package:yumdoor/platform/web_renderer/web_renderer.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/fake_book_user_repositories.dart';
import '../../fakes/fake_connectivity_service.dart';
import '../../fakes/fake_link_opener.dart';
import '../../fakes/fake_server_repository.dart';
import '../../fakes/fake_web_renderer.dart';
import '../../fakes/in_memory_local_store.dart';
import '../fonts.dart';
import '../golden.dart';
import '../harness.dart';

void main() {
  late FakeUserRepository users;
  late FakeServerRepository server;
  late FakeConnectivityService connectivity;
  late FakeLinkOpener linkOpener;

  setUpAll(loadBundledFonts);

  setUp(() {
    users = FakeUserRepository(const [
      UserRef(id: 2, name: 'Ben Beispiel', username: 'ben'),
      UserRef(id: 1, name: 'Anna Beispiel', username: 'anna'),
    ]);
    server = FakeServerRepository();
    connectivity = FakeConnectivityService();
    linkOpener = FakeLinkOpener();
  });

  List<Override> overrides({InMemoryLocalStore? localStore}) => appOverrides(
    localStore: localStore,
    tokenStore: loggedInTokenStore(),
    users: users,
    server: server,
    connectivity: connectivity,
    linkOpener: linkOpener,
  );

  /// The whole app on the start screen, at phone size.
  Future<void> pumpApp(WidgetTester tester, {InMemoryLocalStore? store}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = phoneSize;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.localesTestValue = const [Locale('de')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides(localStore: store),
        child: const YumdoorApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openSettings(WidgetTester tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Einstellungen'));
    await tester.pumpAndSettle();
  }

  testWidgets('opens from the start screen header and shows the account', (
    tester,
  ) async {
    await openSettings(tester);

    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Anna Beispiel'), findsOneWidget);
    expect(find.text('anna'), findsOneWidget);
    expect(find.text('tandoor.example.com'), findsOneWidget);
    expect(find.text('2.6.15'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('AGPL-3.0'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(appVersion), findsOneWidget);
    expect(find.text('AGPL-3.0'), findsOneWidget);
    expect(find.textContaining('nie dein Passwort'), findsOneWidget);
  });

  testWidgets('back returns to the start screen', (tester) async {
    await openSettings(tester);

    await tester.tap(find.byTooltip('Zurück'));
    await tester.pumpAndSettle();

    expect(find.byType(SettingsScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('switches the theme', (tester) async {
    await openSettings(tester);
    Brightness brightness() =>
        Theme.of(tester.element(find.byType(SettingsScreen))).brightness;
    final system = tester.platformDispatcher.platformBrightness;

    await tester.tap(find.text('Dunkel'));
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.dark);

    await tester.tap(find.text('Hell'));
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.light);

    await tester.tap(find.text('System').first);
    await tester.pumpAndSettle();
    expect(brightness(), system);
  });

  testWidgets('switches the language', (tester) async {
    await openSettings(tester);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Account'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);

    await tester.tap(find.text('Deutsch'));
    await tester.pumpAndSettle();

    expect(find.text('Einstellungen'), findsOneWidget);
  });

  testWidgets('remembers theme and language after a restart', (tester) async {
    final store = InMemoryLocalStore();
    await pumpApp(tester, store: store);
    await tester.tap(find.byTooltip('Einstellungen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dunkel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    // A new app (new ProviderScope) on the same store.
    await tester.pumpWidget(const SizedBox());
    await pumpApp(tester, store: store);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.byType(SettingsScreen))).brightness,
      Brightness.dark,
    );
  });

  testWidgets('logging out ends the session and opens login', (tester) async {
    await openSettings(tester);

    await tester.tap(find.text('Abmelden'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(SettingsScreen), findsNothing);
  });

  testWidgets('opens the source code link', (tester) async {
    await openSettings(tester);

    await tester.scrollUntilVisible(
      find.text('github.com/dan-grm/yumdoor'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('github.com/dan-grm/yumdoor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('github.com/dan-grm/yumdoor'));
    await tester.pump();

    expect(linkOpener.opened, [sourceCodeUrl]);
  });

  testWidgets('works offline and says what it cannot show', (tester) async {
    users.failure = const OfflineFailure();
    server.failure = const OfflineFailure();
    connectivity.isOnline = false;
    await openSettings(tester);

    expect(find.text('tandoor.example.com'), findsOneWidget);
    expect(find.text('nicht verfügbar'), findsNWidgets(3));
    expect(find.text(appVersion), findsOneWidget);
    // Not disabled: logging out works offline.
    await tester.tap(find.text('Abmelden'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('has no overflow with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openSettings(tester);

    expect(tester.takeException(), isNull);
  });

  testWidgets('shows no renderer rows in native apps', (tester) async {
    await openSettings(tester);

    expect(find.text('Grafik'), findsNothing);
    expect(find.text('WebAssembly ausprobieren'), findsNothing);
  });

  group('web renderer', () {
    Future<void> openSettingsWith(
      WidgetTester tester,
      FakeWebRenderer renderer,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = phoneSize;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.localesTestValue = const [Locale('de')];
      await pumpRoutes(
        tester,
        location: settingsPath,
        overrides: [
          ...appOverrides(
            tokenStore: loggedInTokenStore(),
            users: users,
            server: server,
            connectivity: connectivity,
            linkOpener: linkOpener,
            webRenderer: renderer,
          ),
        ],
        routes: [
          GoRoute(
            path: settingsPath,
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      );
      await tester.scrollUntilVisible(
        find.text('AGPL-3.0'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
    }

    Future<void> choose(WidgetTester tester, String label) async {
      final chip = find.widgetWithText(ChoiceFilterChip, label);
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();
    }

    testWidgets('names the running build, without a trial in Chrome', (
      tester,
    ) async {
      await openSettingsWith(tester, FakeWebRenderer(running: WebBuild.wasm));

      expect(find.text('Grafik'), findsOneWidget);
      expect(find.text('WebAssembly'), findsOneWidget);
      expect(find.text('WebAssembly ausprobieren'), findsNothing);
    });

    testWidgets('switches the WebKit trial on and off', (tester) async {
      final renderer = FakeWebRenderer(
        running: WebBuild.javaScript,
        offersTrial: true,
      );
      await openSettingsWith(tester, renderer);

      expect(find.text('JavaScript'), findsOneWidget);
      expect(find.text('WebAssembly ausprobieren'), findsOneWidget);
      expect(find.textContaining('lädt die App neu'), findsOneWidget);

      // The selected choice does nothing; the other one switches.
      await choose(tester, 'Standard');
      await choose(tester, 'WebAssembly');
      expect(renderer.switches, [true]);
    });

    testWidgets('turns the trial off from the WebAssembly build', (
      tester,
    ) async {
      final renderer = FakeWebRenderer(
        running: WebBuild.wasm,
        offersTrial: true,
        trialOn: true,
      );
      await openSettingsWith(tester, renderer);

      await choose(tester, 'Standard');
      expect(renderer.switches, [false]);
    });

    testWidgets('explains instead of switching while offline', (tester) async {
      connectivity.isOnline = false;
      await openSettingsWith(
        tester,
        FakeWebRenderer(running: WebBuild.javaScript, offersTrial: true),
      );

      expect(find.text('WebAssembly ausprobieren'), findsNothing);
      expect(find.textContaining('nur online'), findsOneWidget);
    });
  });

  group('goldens', skip: goldenSkip, () {
    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets('settings in $name', tags: goldenTags, (tester) async {
        await pumpRoutes(
          tester,
          location: settingsPath,
          theme: theme,
          overrides: [
            ...overrides(),
            // The seasonal keywords start with the current month.
            clockProvider.overrideWithValue(() => DateTime(2026, 11, 18, 12)),
          ],
          routes: [
            GoRoute(
              path: settingsPath,
              builder: (context, state) => const SettingsScreen(),
            ),
          ],
        );

        await expectLater(
          find.byType(SettingsScreen),
          matchesGoldenFile('../goldens/settings_$name.png'),
        );
      });
    }
  });
}
