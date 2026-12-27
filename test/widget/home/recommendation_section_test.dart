import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/models/ingredient.dart';
import 'package:yumdoor/domain/models/keyword.dart';
import 'package:yumdoor/domain/models/recipe.dart';
import 'package:yumdoor/domain/models/recipe_step.dart';
import 'package:yumdoor/features/home/recommendation_section.dart';
import 'package:yumdoor/features/home/seasonal_section.dart';
import 'package:yumdoor/features/recommendations/seasonal_providers.dart';
import 'package:yumdoor/features/recommendations/seasonal_screen.dart';
import 'package:yumdoor/features/recommendations/suggestion_actions.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/app/recommendation_memory_store.dart';
import 'package:yumdoor/app/router.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/design/components/buttons.dart';
import 'package:yumdoor/design/design.dart';
import 'package:yumdoor/domain/models/calendar_day.dart';
import 'package:yumdoor/domain/models/recipe_summary.dart';
import 'package:yumdoor/domain/models/recommendation.dart';
import 'package:yumdoor/domain/models/recommendation_memory.dart';
import 'package:yumdoor/domain/models/season_settings.dart';
import 'package:yumdoor/domain/models/user_ref.dart';
import 'package:yumdoor/domain/services/recommendation_provider.dart';
import 'package:yumdoor/features/home/home_screen.dart';
import 'package:yumdoor/features/recommendations/reason_text.dart';
import 'package:yumdoor/features/recommendations/recommendation_providers.dart';
import 'package:yumdoor/features/recommendations/recommendations_screen.dart';
import 'package:yumdoor/features/recommendations/shown_recorder.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/fake_connectivity_service.dart';
import '../../fakes/fake_food_keyword_repositories.dart';
import '../../fakes/fake_recipe_repository.dart';
import '../../fakes/fake_season_repository.dart';
import '../../fakes/in_memory_local_store.dart';
import '../fonts.dart';
import '../golden.dart';
import '../harness.dart';

/// A [RecommendationProvider] that answers with [result].
class _FakeRecommender implements RecommendationProvider {
  _FakeRecommender(this.result);

  List<Recommendation> result;
  Failure? failure;
  Completer<void>? gate;
  final contexts = <RecommendationContext>[];
  final limits = <int>[];

  /// Answers instead of [result] when set.
  List<Recommendation> Function(RecommendationContext)? builder;

  @override
  String get id => 'fake';

  @override
  Future<List<Recommendation>> recommend(
    RecommendationContext context, {
    int limit = 10,
  }) async {
    contexts.add(context);
    limits.add(limit);
    if (gate case final gate?) await gate.future;
    if (failure case final failure?) throw failure;
    return builder?.call(context) ?? result;
  }
}

/// Counts the writes per key.
class _CountingLocalStore extends InMemoryLocalStore {
  final writes = <String, int>{};

  @override
  void write(String key, String value) {
    writes[key] = (writes[key] ?? 0) + 1;
    super.write(key, value);
  }
}

RecipeSummary _recipe(int id, String name) =>
    RecipeSummary(id: id, name: name, servings: 2);

const _season = SeasonItem(kind: SeasonItemKind.keyword, id: 5, name: 'Herbst');
final _anna = const UserRef(id: 2, name: 'Anna', username: 'anna');

final _lentils = Recommendation(
  recipe: _recipe(31, 'Linseneintopf'),
  score: 0.9,
  reasons: [
    const RecommendationReason.highlyRated(4.5),
    // Wednesday, 18 November: 21 days ago.
    RecommendationReason.notCookedSince(DateTime(2026, 10, 28)),
    const RecommendationReason.inSeason(_season),
  ],
);
final _stew = Recommendation(
  recipe: _recipe(32, 'Kürbiscurry'),
  score: 0.7,
  reasons: [
    RecommendationReason.cookedRecentlyBy(_anna, DateTime(2026, 11, 17)),
  ],
);
final _similar = Recommendation(
  recipe: _recipe(33, 'Pilzpfanne'),
  score: 0.5,
  reasons: [RecommendationReason.similarTo(_recipe(20, 'Kürbis-Risotto'))],
);
final _free = Recommendation(
  recipe: _recipe(34, 'Quiche'),
  score: 0.4,
  reasons: const [RecommendationReason.freeText('Weil Freitag ist')],
);

void main() {
  setUpAll(loadBundledFonts);

  late _FakeRecommender recommender;
  late InMemoryLocalStore store;
  late DateTime now;
  late FakeRecipeRepository recipes;
  FakeFoodRepository? foods;
  FakeKeywordRepository? keywords;

  setUp(() {
    recommender = _FakeRecommender([_lentils, _stew, _similar, _free]);
    store = InMemoryLocalStore();
    now = DateTime(2026, 11, 18, 16, 5);
    recipes = FakeRecipeRepository(const []);
    foods = null;
    keywords = null;
  });

  Future<GoRouter> pumpHome(
    WidgetTester tester, {
    FakeConnectivityService? connectivity,
    ThemeData? theme,
    String location = '/',
    SeasonSettings? seasonal,
  }) async {
    return pumpRoutes(
      tester,
      location: location,
      theme: theme,
      overrides: [
        ...appOverrides(
          tokenStore: loggedInTokenStore(),
          connectivity: connectivity,
          localStore: store,
          season: FakeSeasonRepository(seasonal),
          recipes: recipes,
          foods: foods,
          keywords: keywords,
        ),
        recommenderProvider.overrideWithValue(recommender),
        clockProvider.overrideWithValue(() => now),
      ],
      routes: [
        tabsRoute(),
        GoRoute(
          path: '/recipe/:id',
          builder: (context, state) =>
              Scaffold(body: Text('recipe ${state.uri}')),
        ),
        GoRoute(
          path: recommendationsPath,
          builder: (context, state) => const RecommendationsScreen(),
        ),
        GoRoute(
          path: seasonalPath,
          builder: (context, state) => const SeasonalScreen(),
        ),
      ],
    );
  }

  Finder reason(String text) =>
      find.byWidgetPredicate((w) => w is ReasonText && w.text == text);

  final withSeason = const SeasonSettings().add(
    11,
    SeasonItemKind.keyword,
    5,
    name: 'Herbst',
  );

  testWidgets('shows cards with the first reason', (tester) async {
    await pumpHome(tester, seasonal: withSeason);

    expect(find.text('Vorschläge für dich'), findsOneWidget);
    expect(find.text('Linseneintopf'), findsOneWidget);
    expect(reason('4,5 ★ · 3 Wochen nicht gekocht'), findsOneWidget);
    expect(find.text('Kürbiscurry'), findsOneWidget);
    expect(find.text('Anna hat das gestern gekocht'), findsOneWidget);
    expect(
      find.text('Weil dir „Kürbis-Risotto“ geschmeckt hat'),
      findsOneWidget,
    );
    expect(find.text('Weil Freitag ist'), findsOneWidget);
    // Only the first reason; the list screen has all of them.
    expect(find.text('Passt zum November'), findsNothing);
    // Today's plan is still there.
    expect(find.text('Guten Tag'), findsOneWidget);
    expect(recommender.limits.single, 20);
    expect(recommender.contexts.single.userId, 1);
  });

  testWidgets('a card opens its recipe', (tester) async {
    await pumpHome(tester, seasonal: withSeason);

    await tester.tap(find.text('Linseneintopf'));
    await tester.pumpAndSettle();

    expect(find.text('recipe /recipe/31'), findsOneWidget);
  });

  testWidgets('"Mehr" lists the suggestions with all their reasons', (
    tester,
  ) async {
    final router = await pumpHome(tester, seasonal: withSeason);

    await tester.tap(find.text('Mehr'));
    await tester.pumpAndSettle();

    expect(find.byType(RecommendationsScreen), findsOneWidget);
    expect(find.text('Vorschläge'), findsOneWidget);
    expect(find.text('Linseneintopf'), findsOneWidget);
    expect(reason('4,5 ★ · 3 Wochen nicht gekocht'), findsOneWidget);
    expect(find.text('Passt zum November'), findsOneWidget);
    expect(find.text('Quiche'), findsOneWidget);
    // Computed once, shared with the start screen.
    expect(recommender.contexts, hasLength(1));

    await tester.tap(find.text('Pilzpfanne'));
    await tester.pumpAndSettle();
    expect(find.text('recipe /recipe/33'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Zurück'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('"Mehr" shows up to twenty', (tester) async {
    recommender.result = [
      for (var i = 0; i < 20; i++)
        Recommendation(recipe: _recipe(100 + i, 'Rezept $i'), score: 0.5),
    ];
    await pumpHome(tester, seasonal: withSeason);

    // The start screen shows ten.
    expect(find.textContaining(RegExp(r'^Rezept \d+$')), findsNWidgets(10));

    await tester.tap(find.text('Mehr'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Rezept 19'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Rezept 19'), findsOneWidget);
  });

  group('in season', () {
    const pumpkin = Food(id: 9, name: 'Kürbis');
    Recipe seasonal(int id, String name, {bool byFood = false}) => Recipe(
      id: id,
      name: name,
      workingTime: const Duration(minutes: 25),
      keywords: [if (!byFood) const Keyword(id: 5, name: 'Herbst')],
      steps: [
        if (byFood)
          RecipeStep(
            id: id,
            ingredients: [Ingredient(id: id, food: pumpkin)],
          ),
      ],
    );
    final settings = withSeason.add(11, SeasonItemKind.food, 9, name: 'Kürbis');

    setUp(() {
      foods = FakeFoodRepository(const [pumpkin]);
      keywords = FakeKeywordRepository(const [Keyword(id: 5, name: 'Herbst')]);
      recipes = FakeRecipeRepository([
        seasonal(31, 'Linseneintopf'),
        seasonal(50, 'Maronensuppe'),
        seasonal(51, 'Ofenkürbis', byFood: true),
        const Recipe(id: 52, name: 'Spargelsalat'),
      ]);
    });

    Finder inSection(String text) => find.descendant(
      of: find.byType(SeasonalSection),
      matching: find.text(text),
    );

    testWidgets('has its own section below, without what is above', (
      tester,
    ) async {
      await pumpHome(tester, seasonal: settings);

      expect(inSection('Saisonal im November'), findsOneWidget);
      expect(inSection('Maronensuppe'), findsOneWidget);
      expect(inSection('Ofenkürbis'), findsOneWidget);
      expect(find.text('Spargelsalat'), findsNothing);
      // Suggested above already.
      expect(find.text('Linseneintopf'), findsOneWidget);
      expect(inSection('Linseneintopf'), findsNothing);
      expect(
        tester.getTopLeft(find.text('Saisonal im November')).dy,
        greaterThan(tester.getTopLeft(find.text('Vorschläge für dich')).dy),
      );
      expect(find.text('Saison einrichten'), findsNothing);
    });

    testWidgets('repeats a suggestion if there is nothing else', (
      tester,
    ) async {
      recipes = FakeRecipeRepository([seasonal(31, 'Linseneintopf')]);
      await pumpHome(tester, seasonal: settings);

      expect(inSection('Linseneintopf'), findsOneWidget);
    });

    testWidgets('has no section without a match, nor any hint', (tester) async {
      recipes = FakeRecipeRepository([
        const Recipe(id: 52, name: 'Spargelsalat'),
      ]);
      await pumpHome(tester);

      expect(find.textContaining('Saison'), findsNothing);
      expect(find.text('Was andere kochen'), findsOneWidget);
    });

    testWidgets('follows the month', (tester) async {
      await pumpHome(tester, seasonal: settings);
      expect(find.text('Saisonal im November'), findsOneWidget);

      now = DateTime(2026, 12, 1, 8);
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(find.text('Saisonal im November'), findsNothing);
      expect(find.text('Maronensuppe'), findsNothing);
    });

    testWidgets('"Mehr" shows all but the hidden ones', (tester) async {
      await pumpHome(tester, seasonal: settings);
      final more = inSection('Mehr');
      await tester.ensureVisible(more);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Aktionen für Maronensuppe'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nicht mehr vorschlagen'));
      await tester.pumpAndSettle();
      expect(inSection('Maronensuppe'), findsNothing);
      expect(inSection('Ofenkürbis'), findsOneWidget);

      await tester.pump(suggestionSnackBarDuration);
      await tester.pumpAndSettle();
      await tester.tap(more);
      await tester.pumpAndSettle();
      expect(find.byType(SeasonalScreen), findsOneWidget);
      expect(find.text('Linseneintopf'), findsOneWidget);
      expect(find.text('Ofenkürbis'), findsOneWidget);
      expect(find.text('Maronensuppe'), findsNothing);
    });

    testWidgets('loads every page', (tester) async {
      recipes = FakeRecipeRepository([
        for (var i = 0; i < 130; i++) seasonal(1000 + i, 'Rezept $i'),
      ]);
      await pumpHome(tester, seasonal: settings);
      expect(
        find.descendant(
          of: find.byType(SeasonalSection),
          matching: find.byType(SuggestionCard),
        ),
        findsNWidgets(10),
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(HomeScreen)),
      );
      expect(
        container
            .read(seasonalRecipesProvider(CalendarDay(2026, 11, 18)))
            .value,
        hasLength(130),
      );
    });

    testWidgets('a failure can be tried again', (tester) async {
      recipes
        ..failure = const ServerFailure()
        ..failWhen = (query) => query.anyKeywordIds.isNotEmpty;
      await pumpHome(tester, seasonal: settings);
      expect(find.textContaining('Saisonale Rezepte konnten'), findsOneWidget);

      recipes.failure = null;
      final retry = inSection('Nochmal versuchen');
      await tester.ensureVisible(retry);
      await tester.pumpAndSettle();
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(inSection('Maronensuppe'), findsOneWidget);
    });

    testWidgets('offline there is no section', (tester) async {
      await pumpHome(
        tester,
        seasonal: settings,
        connectivity: FakeConnectivityService(isOnline: false),
      );
      expect(find.textContaining('Saisonal'), findsNothing);
    });

    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets(
        'goldens in $name',
        skip: goldenSkip != null,
        tags: goldenTags,
        (tester) async {
          await pumpHome(tester, theme: theme, seasonal: settings);
          await tester.drag(find.byType(ListView).first, const Offset(0, -700));
          await tester.pumpAndSettle();
          await expectLater(
            find.byType(HomeScreen),
            matchesGoldenFile('../goldens/home_seasonal_$name.png'),
          );
          await tester.tap(inSection('Mehr'));
          await tester.pumpAndSettle();
          await expectLater(
            find.byType(SeasonalScreen),
            matchesGoldenFile('../goldens/seasonal_$name.png'),
          );
        },
      );
    }
  });

  testWidgets('shows placeholders while loading', (tester) async {
    recommender.gate = Completer();
    await pumpHome(tester, seasonal: withSeason);

    expect(find.text('Vorschläge für dich'), findsOneWidget);
    expect(find.text('Linseneintopf'), findsNothing);
    expect(find.byType(DecoratedBox), findsWidgets);
    expect(find.text('Mehr'), findsNothing);

    recommender.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Linseneintopf'), findsOneWidget);
  });

  testWidgets('what others cooked waits for the cards, but stays once shown', (
    tester,
  ) async {
    recommender.gate = Completer();
    await pumpHome(tester, seasonal: withSeason);
    expect(find.text('Was andere kochen'), findsNothing);
    recommender.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Was andere kochen'), findsOneWidget);
  });

  testWidgets('back online, what others cooked stays while cards load', (
    tester,
  ) async {
    recommender.gate = Completer();
    final connectivity = FakeConnectivityService(isOnline: false);
    await pumpHome(tester, seasonal: withSeason, connectivity: connectivity);
    expect(find.text('Was andere kochen'), findsOneWidget);

    connectivity.isOnline = true;
    await tester.pumpAndSettle();
    expect(find.text('Linseneintopf'), findsNothing);
    expect(find.text('Was andere kochen'), findsOneWidget);
    recommender.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Linseneintopf'), findsOneWidget);
  });

  testWidgets('a failure shows in the section and can be retried', (
    tester,
  ) async {
    recommender.failure = const ServerFailure();
    await pumpHome(tester, seasonal: withSeason);

    expect(find.textContaining('Vorschläge konnten nicht'), findsOneWidget);
    // The rest of the start screen is fine.
    expect(find.text('Guten Tag'), findsOneWidget);
    expect(find.text('Für heute ist nichts geplant.'), findsOneWidget);

    recommender.failure = null;
    await tester.tap(find.text('Nochmal versuchen'));
    await tester.pumpAndSettle();
    expect(find.text('Linseneintopf'), findsOneWidget);
    expect(find.textContaining('Vorschläge konnten nicht'), findsNothing);
  });

  testWidgets('offline, the section is one line saying why', (tester) async {
    await pumpHome(
      tester,
      connectivity: FakeConnectivityService(isOnline: false),
      seasonal: withSeason,
    );

    expect(
      find.text('Vorschläge brauchen eine Verbindung zum Server.'),
      findsOneWidget,
    );
    expect(find.text('Vorschläge für dich'), findsNothing);
    expect(find.text('Linseneintopf'), findsNothing);
    expect(recommender.contexts, isEmpty);
  });

  testWidgets('computes once per day and again on pull to refresh', (
    tester,
  ) async {
    await pumpHome(tester, seasonal: withSeason);
    expect(recommender.contexts, hasLength(1));

    // Another tab and back.
    await tester.tap(find.text('Einkauf'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(recommender.contexts, hasLength(1));

    recommender.result = [_free];
    await tester.fling(find.byType(ListView).first, const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(recommender.contexts, hasLength(2));
    expect(find.text('Linseneintopf'), findsNothing);
    expect(find.text('Quiche'), findsOneWidget);

    // The next day.
    now = DateTime(2026, 11, 19, 8);
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(recommender.contexts, hasLength(3));
  });

  testWidgets('words reasons by how long ago they were', (tester) async {
    // A rating on its own and a reason from a week ago.
    recommender.result = [
      Recommendation(
        recipe: _recipe(40, 'Eins'),
        score: 0.5,
        reasons: const [RecommendationReason.highlyRated(4)],
      ),
      Recommendation(
        recipe: _recipe(41, 'Zwei'),
        score: 0.4,
        reasons: [
          RecommendationReason.cookedRecentlyBy(_anna, DateTime(2026, 11, 8)),
        ],
      ),
      Recommendation(
        recipe: _recipe(42, 'Drei'),
        score: 0.3,
        reasons: [RecommendationReason.notCookedSince(DateTime(2026, 8, 1))],
      ),
    ];
    await pumpHome(tester, seasonal: withSeason);

    expect(reason('4 ★'), findsOneWidget);
    expect(find.text('Anna hat das letzte Woche gekocht'), findsOneWidget);
    expect(find.text('3 Monate nicht gekocht'), findsOneWidget);
  });

  testWidgets('words never cooked and newly added recipes', (tester) async {
    recommender.result = [
      Recommendation(
        recipe: _recipe(43, 'Shakshuka'),
        score: 0.25,
        reasons: [RecommendationReason.newlyAdded(DateTime(2026, 11, 12, 9))],
      ),
      Recommendation(
        recipe: _recipe(44, 'Ofengemüse'),
        score: 0.15,
        reasons: const [RecommendationReason.neverCooked()],
      ),
    ];
    await pumpHome(tester, seasonal: withSeason);

    expect(reason('Neu seit 12. Nov.'), findsOneWidget);
    expect(reason('Noch nie gekocht'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('records suggestions as shown', () {
    final memoryKey = LocalRecommendationMemoryStore.keyFor(testServerUrl, 1);
    final today = CalendarDay(2026, 11, 18);

    RecommendationMemory memory() =>
        RecommendationMemory.fromJson(store.read(memoryKey) ?? '') ??
        const RecommendationMemory.empty();

    testWidgets('once per recipe and day, when on screen', (tester) async {
      final counting = _CountingLocalStore();
      store = counting;
      await pumpHome(tester, seasonal: withSeason);
      // Only once it stayed on screen for a moment.
      expect(memory().isEmpty, isTrue);
      await tester.pump(ShownRecorder.dwell);

      // The first card is on screen, the last one not yet.
      expect(memory().shownDays(31), [today]);
      expect(memory().shownDays(34), isEmpty);

      await tester.drag(find.text('Linseneintopf'), const Offset(-1000, 0));
      await tester.pumpAndSettle();
      await tester.pump(ShownRecorder.dwell);
      for (final id in [31, 32, 33, 34]) {
        expect(memory().shownDays(id), [today], reason: '$id');
      }
      expect(counting.writes[memoryKey], 4);

      // Shown again the same day: another tab and back, and the list.
      await tester.tap(find.text('Einkauf'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mehr'));
      await tester.pumpAndSettle();
      await tester.pump(ShownRecorder.dwell);
      expect(find.byType(RecommendationsScreen), findsOneWidget);
      for (final id in [31, 32, 33, 34]) {
        expect(memory().shownDays(id), [today], reason: '$id');
      }
      expect(counting.writes[memoryKey], 4);

      // The next day counts again.
      await tester.tap(find.byTooltip('Zurück'));
      await tester.pumpAndSettle();
      now = DateTime(2026, 11, 19, 8);
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      await tester.pump(ShownRecorder.dwell);
      expect(memory().shownDays(31), [today, today.addDays(1)]);
    });

    testWidgets('not while the app is in the background', (tester) async {
      await pumpHome(tester, seasonal: withSeason);

      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump(ShownRecorder.dwell);
      expect(memory().isEmpty, isTrue);

      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump(ShownRecorder.dwell);
      expect(memory().shownDays(31), [today]);
    });

    testWidgets('not while offline', (tester) async {
      await pumpHome(
        tester,
        seasonal: withSeason,
        connectivity: FakeConnectivityService(isOnline: false),
      );
      await tester.pump(ShownRecorder.dwell);

      expect(memory().isEmpty, isTrue);
    });
  });

  group('other suggestions', () {
    // A different list for every round.
    void byRound() {
      recommender.builder = (context) => [
        Recommendation(
          recipe: _recipe(200 + context.round, 'Runde ${context.round}'),
          score: 0.5,
        ),
      ];
    }

    testWidgets('shows another list, on both screens', (tester) async {
      byRound();
      await pumpHome(tester, seasonal: withSeason);
      expect(find.text('Runde 0'), findsOneWidget);

      await tester.tap(find.byTooltip('Andere Vorschläge'));
      await tester.pumpAndSettle();
      expect(find.text('Runde 0'), findsNothing);
      expect(find.text('Runde 1'), findsOneWidget);

      await tester.tap(find.text('Mehr'));
      await tester.pumpAndSettle();
      expect(find.text('Runde 1'), findsOneWidget);

      await tester.tap(find.byTooltip('Andere Vorschläge'));
      await tester.pumpAndSettle();
      expect(find.text('Runde 2'), findsOneWidget);

      await tester.tap(find.byTooltip('Zurück'));
      await tester.pumpAndSettle();
      expect(find.text('Runde 2'), findsOneWidget);
      expect(recommender.contexts.map((c) => c.round), [0, 1, 2]);
    });

    testWidgets('shows a loading state while recomputing', (tester) async {
      byRound();
      await pumpHome(tester, seasonal: withSeason);
      recommender.gate = Completer();

      await tester.tap(find.byTooltip('Andere Vorschläge'));
      await tester.pump();
      expect(find.text('Runde 0'), findsNothing);
      expect(find.text('Runde 1'), findsNothing);

      recommender.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Runde 1'), findsOneWidget);
    });

    testWidgets('pull to refresh keeps the round', (tester) async {
      byRound();
      await pumpHome(tester, seasonal: withSeason);
      await tester.tap(find.byTooltip('Andere Vorschläge'));
      await tester.pumpAndSettle();

      await tester.fling(
        find.byType(ListView).first,
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();
      expect(recommender.contexts.map((c) => c.round), [0, 1, 1]);
      expect(find.text('Runde 1'), findsOneWidget);
    });

    testWidgets('is disabled offline on the list', (tester) async {
      await pumpHome(
        tester,
        location: recommendationsPath,
        connectivity: FakeConnectivityService(isOnline: false),
        seasonal: withSeason,
      );

      final button = tester.widget<RoundIconButton>(
        find.widgetWithIcon(RoundIconButton, Icons.shuffle_rounded),
      );
      expect(button.onPressed, isNull);
    });
  });

  group('hiding suggestions', () {
    final memoryKey = LocalRecommendationMemoryStore.keyFor(testServerUrl, 1);

    RecommendationMemory memory() =>
        RecommendationMemory.fromJson(store.read(memoryKey) ?? '') ??
        const RecommendationMemory.empty();

    setUp(() {
      recommender.builder = (context) => [
        for (final r in recommender.result)
          if (!context.excludedRecipeIds.contains(r.recipe.id)) r,
      ];
    });

    Future<void> choose(WidgetTester tester, String name, String action) async {
      await tester.ensureVisible(find.byTooltip('Aktionen für $name'));
      await tester.tap(find.byTooltip('Aktionen für $name'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
    }

    for (final onList in [false, true]) {
      final where = onList ? 'on the list' : 'on the start screen';

      testWidgets('"Heute nicht" hides the card and undo restores it $where', (
        tester,
      ) async {
        await pumpHome(
          tester,
          seasonal: withSeason,
          location: onList ? recommendationsPath : '/',
        );
        expect(find.text('Linseneintopf'), findsOneWidget);

        await choose(tester, 'Linseneintopf', 'Heute nicht');

        expect(find.text('Linseneintopf'), findsNothing);
        expect(find.text('Kürbiscurry'), findsOneWidget);
        expect(find.text('Linseneintopf heute ausgeblendet.'), findsOneWidget);
        expect(recommender.contexts.last.excludedRecipeIds, {31});
        expect(memory().hiddenOn(CalendarDay(2026, 11, 18)), {31});
        expect(memory().blocked, isEmpty);

        await tester.tap(find.text('Rückgängig'));
        await tester.pumpAndSettle();

        expect(find.text('Linseneintopf'), findsOneWidget);
        expect(recommender.contexts.last.excludedRecipeIds, isEmpty);
        expect(memory().hiddenOn(CalendarDay(2026, 11, 18)), isEmpty);
      });

      testWidgets(
        '"Nicht mehr vorschlagen" hides the card and undo restores it $where',
        (tester) async {
          await pumpHome(
            tester,
            seasonal: withSeason,
            location: onList ? recommendationsPath : '/',
          );

          await choose(tester, 'Kürbiscurry', 'Nicht mehr vorschlagen');

          expect(find.text('Kürbiscurry'), findsNothing);
          expect(
            find.text('Kürbiscurry wird nicht mehr vorgeschlagen.'),
            findsOneWidget,
          );
          expect(memory().blocked, {32});
          expect(memory().blockedName(32), 'Kürbiscurry');
          // Still hidden the next day.
          expect(memory().isHidden(32, CalendarDay(2026, 11, 25)), isTrue);

          await tester.tap(find.text('Rückgängig'));
          await tester.pumpAndSettle();

          expect(find.text('Kürbiscurry'), findsOneWidget);
          expect(memory().blocked, isEmpty);
        },
      );
    }

    testWidgets('the start screen is refilled with the next suggestion', (
      tester,
    ) async {
      recommender.result = [
        for (var i = 0; i < 12; i++)
          Recommendation(recipe: _recipe(100 + i, 'Rezept $i'), score: 0.5),
      ];
      await pumpHome(tester, seasonal: withSeason);
      expect(find.textContaining(RegExp(r'^Rezept \d+$')), findsNWidgets(10));
      expect(find.text('Rezept 10'), findsNothing);

      await choose(tester, 'Rezept 0', 'Heute nicht');

      expect(find.text('Rezept 0'), findsNothing);
      expect(find.textContaining(RegExp(r'^Rezept \d+$')), findsNWidgets(10));
      expect(find.text('Rezept 10'), findsOneWidget);
    });

    testWidgets('the card menu fits 390 px in German', (tester) async {
      await pumpHome(tester, seasonal: withSeason);
      await tester.tap(find.byTooltip('Aktionen für Linseneintopf'));
      await tester.pumpAndSettle();

      expect(find.text('Heute nicht'), findsOneWidget);
      expect(find.text('Nicht mehr vorschlagen'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('goldens', skip: goldenSkip, () {
    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets('start with suggestions in $name', tags: goldenTags, (
        tester,
      ) async {
        await pumpHome(tester, theme: theme, seasonal: withSeason);
        await tester.drag(find.byType(ListView).first, const Offset(0, -300));
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(HomeScreen),
          matchesGoldenFile('../goldens/home_suggestions_$name.png'),
        );
      });
    }

    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets('card menu in $name', tags: goldenTags, (tester) async {
        await pumpHome(tester, theme: theme, seasonal: withSeason);
        await tester.drag(find.byType(ListView).first, const Offset(0, -300));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Aktionen für Linseneintopf'));
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../goldens/home_suggestion_menu_$name.png'),
        );
      });
    }

    testWidgets('all suggestions', tags: goldenTags, (tester) async {
      await pumpHome(
        tester,
        location: recommendationsPath,
        seasonal: withSeason,
      );

      await expectLater(
        find.byType(RecommendationsScreen),
        matchesGoldenFile('../goldens/recommendations_light.png'),
      );
    });
  });
}
