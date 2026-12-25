import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/design/design.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/models/keyword.dart';
import 'package:yumdoor/domain/models/season_settings.dart';
import 'package:yumdoor/features/settings/season_screen.dart';
import 'package:yumdoor/features/settings/settings_screen.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/fake_connectivity_service.dart';
import '../../fakes/fake_food_keyword_repositories.dart';
import '../../fakes/fake_season_repository.dart';
import '../../fakes/in_memory_local_store.dart';
import '../fonts.dart';
import '../golden.dart';
import '../harness.dart';

void main() {
  late FakeKeywordRepository keywords;
  late FakeFoodRepository foods;
  late FakeSeasonRepository server;

  setUpAll(loadBundledFonts);

  setUp(() {
    keywords = FakeKeywordRepository(const [
      Keyword(id: 1, name: 'Weihnachten'),
      Keyword(id: 2, name: 'Frühling'),
      Keyword(id: 3, name: 'Eintopf'),
    ]);
    foods = FakeFoodRepository(const [
      Food(id: 1, name: 'Rosenkohl'),
      Food(id: 2, name: 'Grünkohl'),
      Food(id: 3, name: 'Lauch'),
      Food(id: 4, name: 'Orange', pluralName: 'Orangen'),
    ]);
    server = FakeSeasonRepository();
  });

  Future<void> pump(
    WidgetTester tester, {
    String location = seasonPath,
    ThemeData? theme,
    FakeConnectivityService? connectivity,
    InMemoryLocalStore? store,
  }) => pumpRoutes(
    tester,
    location: location,
    theme: theme,
    overrides: [
      ...appOverrides(
        tokenStore: loggedInTokenStore(),
        keywords: keywords,
        foods: foods,
        season: server,
        connectivity: connectivity,
        localStore: store,
      ),
      clockProvider.overrideWithValue(() => DateTime(2026, 12, 15)),
    ],
    routes: [
      GoRoute(
        path: settingsPath,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: seasonPath,
        builder: (context, state) => const SeasonScreen(),
      ),
    ],
  );

  Future<void> pick(WidgetTester tester, String chip, String name) async {
    await tester.tap(find.byTooltip(chip));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), name);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.tap(find.text(name).last);
    await tester.pumpAndSettle();
  }

  testWidgets('opens from the settings, which only show the entry', (
    tester,
  ) async {
    await pump(tester, location: settingsPath);
    await tester.scrollUntilVisible(
      find.text('Saison'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Dezember'), findsNothing);

    await tester.tap(find.text('Saison'));
    await tester.pumpAndSettle();
    expect(find.byType(SeasonScreen), findsOneWidget);
  });

  testWidgets('starts with the current month and its defaults that exist', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Weihnachten'), findsOneWidget);
    expect(find.text('Grünkohl'), findsOneWidget);
    expect(find.text('Rosenkohl'), findsOneWidget);
    // Not in this space.
    expect(find.text('Maronen'), findsNothing);
    expect(keywords.created, isEmpty);
    expect(foods.created, isEmpty);
    expect(
      tester.getTopLeft(find.text('Dezember')).dy,
      lessThan(tester.getTopLeft(find.text('Januar')).dy),
    );
    // Grünkohl, Rosenkohl, Lauch, in January and February.
    expect(find.text('3 Einträge'), findsWidgets);
    expect(find.text('Lauch'), findsNothing);
    expect(find.text('Auf Vorschlag zurücksetzen'), findsNothing);

    await tester.tap(find.text('Januar'));
    await tester.pumpAndSettle();
    expect(find.text('Lauch'), findsOneWidget);
  });

  testWidgets('adds, removes and resets', (tester) async {
    await pump(tester);

    await tester.tap(find.byTooltip('Grünkohl aus Dezember entfernen'));
    await tester.pumpAndSettle();
    expect(find.text('Grünkohl'), findsNothing);
    expect(server.stored!.month(12).removedFoods, {'grünkohl'});

    await pick(tester, 'Zutat für Dezember hinzufügen', 'Orange');
    await pick(tester, 'Stichwort für Dezember hinzufügen', 'Eintopf');
    expect(server.stored!.month(12).foods, {4: 'Orange'});
    expect(server.stored!.month(12).keywords, {3: 'Eintopf'});
    expect(find.text('Orange'), findsOneWidget);

    await tester.tap(find.text('Auf Vorschlag zurücksetzen'));
    await tester.pumpAndSettle();
    expect(find.text('Dezember zurücksetzen?'), findsOneWidget);
    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle();
    expect(find.text('Orange'), findsOneWidget);

    await tester.tap(find.text('Auf Vorschlag zurücksetzen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zurücksetzen'));
    await tester.pumpAndSettle();
    expect(find.text('Orange'), findsNothing);
    expect(find.text('Grünkohl'), findsOneWidget);
    expect(server.stored!.isEmpty, isTrue);
  });

  testWidgets('says so and takes it back when saving fails', (tester) async {
    await pump(tester);
    server.failure = const ServerFailure();
    await tester.tap(find.byTooltip('Grünkohl aus Dezember entfernen'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Nicht gespeichert'), findsOneWidget);
    expect(find.text('Grünkohl'), findsOneWidget);
  });

  testWidgets('offline, shows what it last was, read-only', (tester) async {
    final store = InMemoryLocalStore();
    await pump(tester, store: store);
    expect(find.text('Grünkohl'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());

    final looked = foods.queries.length;
    foods.failure = const OfflineFailure();
    keywords.failure = const OfflineFailure();
    server.failure = const OfflineFailure();
    final connectivity = FakeConnectivityService()..isOnline = false;
    await pump(tester, store: store, connectivity: connectivity);
    await tester.tap(
      find.byTooltip('Grünkohl aus Dezember entfernen'),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();
    expect(find.text('Grünkohl'), findsOneWidget);
    expect(server.saves, 0);
    expect(find.text('3 Einträge'), findsWidgets);

    // Looks again once the server can be reached.
    foods
      ..failure = null
      ..queries.length = looked;
    keywords.failure = null;
    server.failure = null;
    connectivity.isOnline = true;
    await tester.pumpAndSettle();
    expect(foods.queries.length, greaterThan(looked));
    expect(find.text('Grünkohl'), findsOneWidget);
  });

  group('goldens', skip: goldenSkip, () {
    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets('seasons in $name', tags: goldenTags, (tester) async {
        server.stored = const SeasonSettings().add(
          12,
          SeasonItemKind.food,
          4,
          name: 'Orange',
        );
        await pump(tester, theme: theme);
        await expectLater(
          find.byType(SeasonScreen),
          matchesGoldenFile('../goldens/season_$name.png'),
        );
      });
    }
  });
}
