import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/app/router.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/design/design.dart';
import 'package:yumdoor/domain/models/calendar_day.dart';
import 'package:yumdoor/domain/models/meal_plan.dart';
import 'package:yumdoor/domain/models/meal_type.dart';
import 'package:yumdoor/domain/models/recipe_summary.dart';
import 'package:yumdoor/domain/models/user_ref.dart';
import 'package:yumdoor/features/planner/planner_screen.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/fake_book_user_repositories.dart';
import '../../fakes/fake_connectivity_service.dart';
import '../../fakes/in_memory_local_store.dart';
import '../../fakes/fake_meal_plan_repository.dart';
import '../../fakes/fake_recipe_repository.dart';
import '../../fixtures/recipes.dart';
import '../fonts.dart';
import '../golden.dart';
import '../harness.dart';

const _breakfast = MealType(id: 1, name: 'Frühstück', order: 0);
const _lunch = MealType(id: 2, name: 'Mittagessen', order: 1);
const _dinner = MealType(id: 3, name: 'Abendessen', order: 2);

MealPlan _plan(
  int id,
  int day,
  MealType type, {
  String? recipe,
  String title = '',
  double servings = 4,
  int? toDay,
  int createdBy = 1,
}) => MealPlan(
  id: id,
  recipe: recipe == null ? null : RecipeSummary(id: id + 100, name: recipe),
  title: title,
  servings: servings,
  fromDay: CalendarDay(2026, 11, day),
  toDay: CalendarDay(2026, 11, toDay ?? day),
  mealType: type,
  createdBy: createdBy,
);

void main() {
  setUpAll(loadBundledFonts);

  /// Wednesday; the week runs from Monday the 16th to Sunday the 22nd.
  final today = DateTime(2026, 11, 18, 12);
  late DateTime now;

  final plans = [
    _plan(1, 16, _dinner, recipe: 'Linsen-Bolognese'),
    _plan(2, 18, _dinner, recipe: 'Ofenkarotten mit Feta'),
    _plan(3, 19, _dinner, recipe: 'Flammkuchen', createdBy: 2),
    _plan(4, 19, _lunch, recipe: 'Karotten-Ingwer-Suppe', servings: 2),
    _plan(5, 21, _dinner, title: 'Pizza bestellen'),
    _plan(6, 20, _lunch, title: 'Reste', toDay: 21),
    // Next week.
    _plan(7, 24, _breakfast, recipe: 'Porridge', servings: 1),
  ];

  late FakeMealPlanRepository repository;

  setUp(() {
    now = today;
    repository = FakeMealPlanRepository([...plans]);
  });

  Future<GoRouter> pumpPlanner(
    WidgetTester tester, {
    String location = '/plan',
    ThemeData? theme,
    FakeUserRepository? users,
    InMemoryLocalStore? store,
    FakeConnectivityService? connectivity,
    Size size = const Size(390, 1200),
  }) => pumpRoutes(
    tester,
    // Tall enough for the whole week, whose days are taller with the add
    // buttons.
    size: size,
    location: location,
    theme: theme,
    overrides: [
      ...appOverrides(
        mealPlans: repository,
        recipes: FakeRecipeRepository([
          for (final id in [101, 102, 103, 104, 107])
            ofenkarotten.copyWith(id: id),
        ]),
        users:
            users ??
            FakeUserRepository(const [
              UserRef(id: 1, name: 'Anna'),
              UserRef(id: 2, name: 'Ben'),
            ]),
        localStore: store,
        connectivity: connectivity,
      ),
      clockProvider.overrideWithValue(() => now),
    ],
    routes: [
      tabsRoute(),
      GoRoute(
        path: '/recipe/:id',
        builder: (context, state) =>
            Scaffold(body: Text('recipe ${state.pathParameters['id']}')),
      ),
    ],
  );

  /// How often the current week was loaded.
  int loads() => repository.listCalls
      .where((call) => call.from == CalendarDay(2026, 11, 16))
      .length;

  testWidgets('shows the week with its meals by day', (tester) async {
    await pumpPlanner(tester);

    expect(find.text('16. Nov. – 22. Nov.'), findsOneWidget);
    expect(find.text('Diese Woche'), findsOneWidget);
    expect(repository.listCalls.first, (
      from: CalendarDay(2026, 11, 16),
      to: CalendarDay(2026, 11, 22),
    ));
    // The weeks next to it, to swipe to.
    expect(repository.listCalls.skip(1).map((call) => call.from), [
      CalendarDay(2026, 11, 9),
      CalendarDay(2026, 11, 23),
    ]);
    expect(find.text('Linsen-Bolognese'), findsOneWidget);
    expect(find.text('Abendessen · 4 Port.'), findsWidgets);
    expect(find.text('Mittagessen · 2 Port.'), findsOneWidget);
    // Next week's meal isn't shown.
    expect(find.text('Porridge'), findsNothing);
    // German weeks start on Monday.
    expect(
      tester.getTopLeft(find.text('Mo')).dy,
      lessThan(tester.getTopLeft(find.text('So')).dy),
    );
  });

  testWidgets('orders the meals of a day by meal type', (tester) async {
    await pumpPlanner(tester);

    expect(
      tester.getTopLeft(find.text('Karotten-Ingwer-Suppe')).dy,
      lessThan(tester.getTopLeft(find.text('Flammkuchen')).dy),
    );
  });

  testWidgets('empty days offer to plan a recipe', (tester) async {
    await pumpPlanner(tester);

    // Tuesday and Sunday have no meals.
    // Opening the picker is covered by plan_from_day_test.
    expect(find.text('Rezept planen'), findsNWidgets(2));
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets("the buttons are as tall as the days' blocks, text x$scale", (
      tester,
    ) async {
      repository.plans.removeWhere((plan) => plan.id != 5);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpPlanner(tester, size: const Size(320, 2000));

      Rect block(int day) => tester.getRect(
        find
            .ancestor(
              of: find.text('$day', skipOffstage: false),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final buttons = find.ancestor(
        of: find.text('Rezept planen'),
        matching: find.byType(InkWell),
      );
      for (final (i, day) in [16, 17, 18, 19, 20, 22].indexed) {
        final button = tester.getRect(buttons.at(i));
        expect(button.top, moreOrLessEquals(block(day).top), reason: '$day');
        expect(button.bottom, moreOrLessEquals(block(day).bottom));
        expect(button.height, greaterThanOrEqualTo(44));
        final text = tester.getCenter(find.text('Rezept planen').at(i));
        expect(text.dy, moreOrLessEquals(button.center.dy, epsilon: 1));
        expect(text.dx, moreOrLessEquals(button.center.dx, epsilon: 1));
      }
      final card = find.ancestor(
        of: find.text('Pizza bestellen'),
        matching: find.byType(Material),
      );
      expect(tester.getRect(card.first).top, moreOrLessEquals(block(21).top));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a plan without a recipe shows its title and is not tappable', (
    tester,
  ) async {
    final router = await pumpPlanner(tester);

    await tester.tap(find.text('Pizza bestellen'));
    await tester.pumpAndSettle();

    expect(find.text('Pizza bestellen'), findsOneWidget);
    expect(router.state.uri.toString(), '/plan');
  });

  testWidgets('a plan of several days is on each of them', (tester) async {
    await pumpPlanner(tester);

    expect(find.text('Reste'), findsNWidgets(2));
  });

  testWidgets('tapping a planned recipe opens it for the planned servings', (
    tester,
  ) async {
    final router = await pumpPlanner(tester);

    await tester.tap(find.text('Ofenkarotten mit Feta'));
    await tester.pumpAndSettle();
    expect(router.state.uri.toString(), '/recipe/102?servings=4');
    expect(find.text('recipe 102'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Karotten-Ingwer-Suppe'));
    await tester.pumpAndSettle();
    expect(router.state.uri.toString(), '/recipe/104?servings=2');
  });

  testWidgets('browses to the next and the previous week and back', (
    tester,
  ) async {
    await pumpPlanner(tester);

    await tester.tap(find.byTooltip('Nächste Woche'));
    await tester.pumpAndSettle();
    expect(find.text('23. Nov. – 29. Nov.'), findsOneWidget);
    expect(find.text('Porridge'), findsOneWidget);
    expect(find.text('Linsen-Bolognese'), findsNothing);
    expect(find.text('Diese Woche'), findsNothing);
    expect(repository.listCalls.last.from, CalendarDay(2026, 11, 30));

    await tester.tap(find.byTooltip('Vorherige Woche'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Vorherige Woche'));
    await tester.pumpAndSettle();
    expect(find.text('9. Nov. – 15. Nov.'), findsOneWidget);
    expect(
      find.text('In dieser Woche ist noch nichts geplant.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Zu dieser Woche'));
    await tester.pumpAndSettle();
    expect(find.text('16. Nov. – 22. Nov.'), findsOneWidget);
    expect(find.text('Diese Woche'), findsOneWidget);
    expect(find.text('Linsen-Bolognese'), findsOneWidget);
  });

  group('swiping', () {
    const thisWeek = '16. Nov. – 22. Nov.';
    const nextWeek = '23. Nov. – 29. Nov.';
    const lastWeek = '9. Nov. – 15. Nov.';

    testWidgets('left shows the next week, right the one before', (
      tester,
    ) async {
      final router = await pumpPlanner(tester);

      // On a card, which stays closed.
      await tester.fling(
        find.text('Ofenkarotten mit Feta'),
        const Offset(-200, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text(nextWeek), findsOneWidget);
      expect(find.text('Porridge'), findsOneWidget);
      expect(find.text('Linsen-Bolognese'), findsNothing);
      expect(router.state.uri.toString(), '/plan?day=2026-11-23');

      for (final week in [thisWeek, lastWeek]) {
        await tester.fling(find.byType(ListView), const Offset(200, 0), 1000);
        await tester.pumpAndSettle();
        expect(find.text(week), findsOneWidget);
      }
      expect(router.state.uri.toString(), '/plan?day=2026-11-09');
    });

    testWidgets('a fast swipe changes one week', (tester) async {
      await pumpPlanner(tester);
      await tester.fling(find.byType(ListView), const Offset(-300, 0), 9000);
      await tester.pumpAndSettle();
      expect(find.text(nextWeek), findsOneWidget);
    });

    testWidgets('follows the finger and snaps back if too short', (
      tester,
    ) async {
      final router = await pumpPlanner(tester);
      final meal = find.text('Linsen-Bolognese');
      final before = tester.getTopLeft(meal);
      final header = tester.getTopLeft(find.text('Wochenplan'));

      final gesture = await tester.startGesture(const Offset(200, 500));
      await gesture.moveBy(const Offset(-30, 0));
      await gesture.moveBy(const Offset(-60, 0));
      await tester.pump();
      expect(tester.getTopLeft(meal).dx, lessThan(before.dx - 50));
      expect(tester.getTopLeft(find.text('Wochenplan')), header);
      // The next week is there already.
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.pump(const Duration(seconds: 1));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(tester.getTopLeft(meal), before);
      expect(find.text(thisWeek), findsOneWidget);
      expect(router.state.uri.toString(), '/plan');
    });

    testWidgets('scrolling down does not change the week', (tester) async {
      await pumpPlanner(tester, size: const Size(390, 700));
      final gesture = await tester.startGesture(const Offset(200, 450));
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(const Offset(-8, -20));
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(find.text(thisWeek), findsOneWidget);
    });

    testWidgets('from the edges it is left to the system', (tester) async {
      await pumpPlanner(tester);
      await tester.flingFrom(const Offset(5, 500), const Offset(250, 0), 1000);
      await tester.pumpAndSettle();
      await tester.flingFrom(
        const Offset(385, 500),
        const Offset(-250, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text(thisWeek), findsOneWidget);
    });

    testWidgets('crosses the year', (tester) async {
      await pumpPlanner(tester, location: '/plan?day=2026-12-31');
      expect(find.text('28. Dez. – 3. Jan. 2027'), findsOneWidget);
      await tester.fling(find.byType(ListView), const Offset(-200, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('4. Jan. 2027 – 10. Jan. 2027'), findsOneWidget);
    });

    testWidgets('comes back from a recipe to the same week', (tester) async {
      final router = await pumpPlanner(tester);
      await tester.fling(find.byType(ListView), const Offset(-200, 0), 1000);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Porridge'));
      await tester.pumpAndSettle();
      expect(find.text('recipe 107'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text(nextWeek), findsOneWidget);
    });

    testWidgets('with reduced motion the week is just there', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpPlanner(tester);
      final left = tester.getTopLeft(find.text('Linsen-Bolognese')).dx;

      final gesture = await tester.startGesture(const Offset(300, 500));
      await gesture.moveBy(const Offset(-30, 0));
      await gesture.moveBy(const Offset(-120, 0));
      await tester.pump();
      expect(tester.getTopLeft(find.text('Linsen-Bolognese')).dx, left);
      await gesture.up();
      await tester.pump();
      await tester.pump();
      expect(find.text(nextWeek), findsOneWidget);
      expect(tester.getTopLeft(find.text('Porridge')).dx, left);
    });

    testWidgets('the buttons can be tapped quickly', (tester) async {
      final router = await pumpPlanner(tester);
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byTooltip('Nächste Woche'));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpAndSettle();
      expect(find.text('7. Dez. – 13. Dez.'), findsOneWidget);
      expect(router.state.uri.toString(), '/plan?day=2026-12-07');
    });
  });

  testWidgets('opens at the week of the day in the location', (tester) async {
    final router = await pumpPlanner(tester, location: '/plan?day=2026-11-26');

    expect(find.text('23. Nov. – 29. Nov.'), findsOneWidget);
    expect(find.text('Porridge'), findsOneWidget);

    // Browsing changes the location, so the same day can be shown again.
    await tester.tap(find.byTooltip('Nächste Woche'));
    await tester.pumpAndSettle();
    expect(find.text('30. Nov. – 6. Dez.'), findsOneWidget);
    expect(router.state.uri.toString(), '/plan?day=2026-11-30');
    router.go('/plan?day=2026-11-26');
    await tester.pumpAndSettle();
    expect(find.text('23. Nov. – 29. Nov.'), findsOneWidget);

    await tester.tap(find.byTooltip('Vorherige Woche'));
    await tester.pumpAndSettle();
    expect(router.state.uri.toString(), '/plan');
    expect(find.text('Diese Woche'), findsOneWidget);
  });

  testWidgets('follows the clock into a new week', (tester) async {
    now = DateTime(2026, 11, 22, 23);
    await pumpPlanner(tester);
    expect(find.text('16. Nov. – 22. Nov.'), findsOneWidget);

    now = DateTime(2026, 11, 23);
    await tester.pump(const Duration(hours: 1));
    await tester.pumpAndSettle();
    expect(find.text('23. Nov. – 29. Nov.'), findsOneWidget);
    expect(find.text('Diese Woche'), findsOneWidget);
    expect(find.text('Porridge'), findsOneWidget);

    // Back in the app a week later.
    now = DateTime(2026, 11, 30, 8);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(find.text('30. Nov. – 6. Dez.'), findsOneWidget);
    expect(find.text('Diese Woche'), findsOneWidget);
  });

  testWidgets('an invalid day in the location shows this week', (tester) async {
    await pumpPlanner(tester, location: '/plan?day=morgen');

    expect(find.text('16. Nov. – 22. Nov.'), findsOneWidget);
  });

  testWidgets('shows the failure and retries', (tester) async {
    repository.failure = const ServerFailure();
    await pumpPlanner(tester);

    expect(find.text('Nochmal versuchen'), findsOneWidget);
    expect(find.text('Linsen-Bolognese'), findsNothing);
    // The week buttons still work.
    expect(find.byTooltip('Nächste Woche'), findsOneWidget);

    repository.failure = null;
    await tester.tap(find.text('Nochmal versuchen'));
    await tester.pumpAndSettle();

    expect(find.text('Nochmal versuchen'), findsNothing);
    expect(find.text('Linsen-Bolognese'), findsOneWidget);
  });

  testWidgets('pull to refresh loads the week again', (tester) async {
    await pumpPlanner(tester);
    expect(loads(), 1);

    repository.plans.add(_plan(8, 22, _dinner, recipe: 'Neues Rezept'));
    await tester.fling(
      find.text('Linsen-Bolognese'),
      const Offset(0, 300),
      1000,
    );
    await tester.pumpAndSettle();

    expect(loads(), 2);
    expect(find.text('Neues Rezept'), findsOneWidget);
  });

  group('offline', () {
    final cachedAt = DateTime(2026, 11, 17, 19, 30);

    testWidgets('shows the week as last loaded and says when', (tester) async {
      repository.cachedAt = cachedAt;
      await pumpPlanner(
        tester,
        connectivity: FakeConnectivityService(isOnline: false),
      );

      expect(find.text('Offline · Stand vom 17. Nov., 19:30'), findsOneWidget);
      expect(find.text('Linsen-Bolognese'), findsOneWidget);
      expect(find.text('Pizza bestellen'), findsOneWidget);
      // Changes stay disabled.
      final menu = tester.widget<PopupMenuButton<Object?>>(
        find.byWidgetPredicate(
          (widget) =>
              widget is PopupMenuButton &&
              widget.tooltip == 'Optionen für Linsen-Bolognese',
        ),
      );
      expect(menu.enabled, isFalse);
    });

    testWidgets('loads the week from the server once back online', (
      tester,
    ) async {
      repository.cachedAt = cachedAt;
      final connectivity = FakeConnectivityService(isOnline: false);
      await pumpPlanner(tester, connectivity: connectivity);
      expect(loads(), 1);

      repository.cachedAt = null;
      connectivity.isOnline = true;
      await tester.pumpAndSettle();

      expect(loads(), 2);
      expect(find.textContaining('Offline · Stand vom'), findsNothing);
      expect(find.text('Linsen-Bolognese'), findsOneWidget);
    });

    testWidgets('a cached week after a timeout is read-only and retried', (
      tester,
    ) async {
      // The request timed out: the app doesn't count as offline.
      repository.cachedAt = cachedAt;
      await pumpPlanner(tester);

      expect(find.text('Offline · Stand vom 17. Nov., 19:30'), findsOneWidget);
      final menu = tester.widget<PopupMenuButton<Object?>>(
        find.byWidgetPredicate(
          (widget) =>
              widget is PopupMenuButton &&
              widget.tooltip == 'Optionen für Linsen-Bolognese',
        ),
      );
      expect(menu.enabled, isFalse);

      repository.cachedAt = null;
      await tester.pump(const Duration(seconds: 15));
      await tester.pumpAndSettle();
      expect(loads(), 2);
      expect(find.textContaining('Offline · Stand vom'), findsNothing);
    });

    testWidgets('a week never loaded says it is offline', (tester) async {
      final connectivity = FakeConnectivityService(isOnline: false);
      repository.failure = const OfflineFailure();
      await pumpPlanner(tester, connectivity: connectivity);
      expect(find.text('Linsen-Bolognese'), findsNothing);

      // Tried again by itself once the connection is back.
      repository.failure = null;
      connectivity.isOnline = true;
      await tester.pumpAndSettle();
      expect(find.text('Linsen-Bolognese'), findsOneWidget);
    });
  });

  group('household', () {
    final users = FakeUserRepository(const [
      UserRef(id: 1, name: 'Anna'),
      UserRef(id: 2, name: 'Ben'),
    ]);

    setUp(() {
      repository.plans
        ..clear()
        ..addAll([
          _plan(1, 18, _dinner, recipe: 'Eigenes Gericht'),
          _plan(2, 19, _dinner, recipe: 'Bens Gericht', createdBy: 2),
          _plan(3, 20, _dinner, recipe: 'Fremdes Gericht', createdBy: 9),
        ]);
    });

    testWidgets('says the plans are shared and names who planned', (
      tester,
    ) async {
      await pumpPlanner(tester, users: users);

      expect(find.text('Geteilt mit deinem Haushalt'), findsOneWidget);
      expect(find.text('Geplant von Ben'), findsOneWidget);
      expect(find.text('Von jemand anderem geplant'), findsOneWidget);
      // Own plans have no note.
      expect(find.textContaining('Geplant von Anna'), findsNothing);
      expect(find.text('Eigenes Gericht'), findsOneWidget);
    });

    testWidgets('"Nur meine" hides the plans of others', (tester) async {
      await pumpPlanner(tester, users: users);

      await tester.tap(find.text('Nur meine'));
      await tester.pumpAndSettle();

      expect(find.text('Eigenes Gericht'), findsOneWidget);
      expect(find.text('Bens Gericht'), findsNothing);
      expect(find.text('Fremdes Gericht'), findsNothing);

      await tester.tap(find.text('Alle'));
      await tester.pumpAndSettle();
      expect(find.text('Bens Gericht'), findsOneWidget);
    });

    testWidgets('remembers the filter on this device', (tester) async {
      final store = InMemoryLocalStore();
      await pumpPlanner(tester, users: users, store: store);
      await tester.tap(find.text('Nur meine'));
      await tester.pumpAndSettle();

      // A reload with the same storage.
      await tester.pumpWidget(const SizedBox());
      await pumpPlanner(tester, users: users, store: store);

      expect(find.text('Bens Gericht'), findsNothing);
      expect(find.text('Eigenes Gericht'), findsOneWidget);
    });

    testWidgets('shows everything without notes if users are unknown', (
      tester,
    ) async {
      await pumpPlanner(
        tester,
        users: FakeUserRepository()..failure = const ServerFailure(),
      );
      await tester.tap(find.text('Nur meine'));
      await tester.pumpAndSettle();

      expect(find.text('Bens Gericht'), findsOneWidget);
      expect(find.textContaining('Geplant von'), findsNothing);
    });
  });

  group('goldens', skip: goldenSkip, () {
    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets('mockup 10 in $name', tags: goldenTags, (tester) async {
        await pumpPlanner(tester, theme: theme);

        await expectLater(
          find.byType(PlannerScreen),
          matchesGoldenFile('../goldens/planner_$name.png'),
        );
      });
    }

    testWidgets('offline in light', tags: goldenTags, (tester) async {
      repository.cachedAt = DateTime(2026, 11, 17, 19, 30);
      await pumpPlanner(
        tester,
        theme: lightTheme,
        connectivity: FakeConnectivityService(isOnline: false),
      );

      await expectLater(
        find.byType(PlannerScreen),
        matchesGoldenFile('../goldens/planner_offline_light.png'),
      );
    });
  });
}
