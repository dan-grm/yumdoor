import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/design/components/buttons.dart';
import 'package:yumdoor/design/components/filter_chips.dart';
import 'package:yumdoor/design/design.dart';
import 'package:yumdoor/domain/models/diet.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/features/diet/food_diets_screen.dart';
import 'package:yumdoor/features/settings/settings_screen.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/fake_connectivity_service.dart';
import '../../fakes/fake_food_keyword_repositories.dart';
import '../fonts.dart';
import '../golden.dart';
import '../harness.dart';

void main() {
  late FakeFoodRepository foods;

  setUpAll(loadBundledFonts);

  setUp(() {
    foods = FakeFoodRepository(const [
      Food(id: 1, name: 'Karotte', pluralName: 'Karotten'),
      Food(id: 2, name: 'Butter'),
      Food(id: 3, name: 'Pesto'),
      Food(id: 4, name: 'Speck'),
      Food(id: 5, name: 'Salz', diet: Diet.vegan),
      Food(id: 6, name: 'Küchenrolle'),
    ])..uses = {1: 2, 2: 7, 3: 1, 4: 3, 5: 20};
  });

  Future<GoRouter> pump(
    WidgetTester tester, {
    String location = foodDietsPath,
    ThemeData? theme,
    FakeConnectivityService? connectivity,
  }) => pumpRoutes(
    tester,
    location: location,
    theme: theme,
    overrides: appOverrides(
      tokenStore: loggedInTokenStore(),
      foods: foods,
      connectivity: connectivity,
    ),
    routes: [
      GoRoute(
        path: settingsPath,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: foodDietsPath,
        builder: (context, state) => const FoodDietsScreen(),
      ),
    ],
  );

  /// The [label] chip of the food called [food].
  Finder chip(String food, String label) => find.descendant(
    of: find.ancestor(of: find.text(food), matching: find.byType(Column)).first,
    matching: find.widgetWithText(ChoiceFilterChip, label),
  );

  bool selected(WidgetTester tester, String food, String label) =>
      tester.widget<ChoiceFilterChip>(chip(food, label)).selected;

  Diet? dietOf(int id) => foods.foods.singleWhere((f) => f.id == id).diet;

  testWidgets('opens from the settings', (tester) async {
    await pump(tester, location: settingsPath);
    await tester.scrollUntilVisible(find.text('Zutaten einordnen'), 200);
    await tester.tap(find.text('Zutaten einordnen'));
    await tester.pumpAndSettle();

    expect(find.byType(FoodDietsScreen), findsOneWidget);
  });

  testWidgets('lists the open foods of recipes, most used first', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('4 noch offen'), findsOneWidget);
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Butter'), lessThan(top('Speck')));
    expect(top('Speck'), lessThan(top('Karotte')));
    expect(find.text('Vorschlag: Vegetarisch'), findsOneWidget);
    expect(find.text('Vorschlag: Nein'), findsOneWidget);
    // Classified already, and in no recipe.
    expect(find.text('Salz'), findsNothing);
    expect(find.text('Küchenrolle'), findsNothing);

    await tester.tap(find.text('Alle'));
    await tester.pumpAndSettle();
    expect(selected(tester, 'Salz', 'Vegan'), isTrue);
    expect(find.text('Küchenrolle'), findsNothing);
  });

  testWidgets('classifies one, corrects it and takes it back', (tester) async {
    await pump(tester);

    await tester.tap(chip('Butter', 'Vegan'));
    await tester.pumpAndSettle();
    expect(dietOf(2), Diet.vegan);
    expect(find.text('3 noch offen'), findsOneWidget);
    // Still there, to correct it.
    expect(selected(tester, 'Butter', 'Vegan'), isTrue);

    await tester.tap(chip('Butter', 'Vegetarisch'));
    await tester.pumpAndSettle();
    expect(dietOf(2), Diet.vegetarian);

    await tester.tap(chip('Butter', 'Vegetarisch'));
    await tester.pumpAndSettle();
    expect(dietOf(2), isNull);
    expect(find.text('4 noch offen'), findsOneWidget);
  });

  testWidgets('accepts the suggestions at once', (tester) async {
    await pump(tester);

    await tester.tap(find.text('3 Vorschläge übernehmen'));
    await tester.pumpAndSettle();

    expect(dietOf(1), Diet.vegan);
    expect(dietOf(2), Diet.vegetarian);
    expect(dietOf(4), Diet.neither);
    expect(dietOf(3), isNull);
    expect(find.text('1 noch offen'), findsOneWidget);
    expect(find.byType(PillButton), findsNothing);
    // What is left to decide is on top.
    expect(find.text('Butter'), findsNothing);
    expect(find.text('Pesto'), findsOneWidget);
  });

  testWidgets('only accepts those of the foods searched for', (tester) async {
    await pump(tester);

    await tester.enterText(find.byType(TextField), 'karot');
    await tester.pumpAndSettle();
    expect(find.text('Butter'), findsNothing);
    await tester.tap(find.text('1 Vorschlag übernehmen'));
    await tester.pumpAndSettle();
    expect(foods.diets, [(foodId: 1, diet: Diet.vegan)]);

    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.pumpAndSettle();
    expect(find.text('Keine Zutat gefunden'), findsOneWidget);
  });

  testWidgets('says so and changes back when saving fails', (tester) async {
    foods.dietFails = (id) => id == 2;
    await pump(tester);

    await tester.tap(chip('Butter', 'Vegan'));
    await tester.pumpAndSettle();
    expect(find.text('Das konnte nicht gespeichert werden.'), findsOneWidget);
    expect(selected(tester, 'Butter', 'Vegan'), isFalse);
    expect(find.text('4 noch offen'), findsOneWidget);

    await tester.tap(find.text('3 Vorschläge übernehmen'));
    await tester.pumpAndSettle();
    expect(find.text('Das konnte nicht gespeichert werden.'), findsOneWidget);
    // Can be tried again.
    expect(find.textContaining('übernehmen'), findsWidgets);
    expect(dietOf(2), isNull);
  });

  testWidgets('changes nothing offline', (tester) async {
    await pump(tester, connectivity: FakeConnectivityService(isOnline: false));

    await tester.tap(chip('Butter', 'Vegan'), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(foods.diets, isEmpty);
    expect(
      tester.widget<PillButton>(find.byType(PillButton)).onPressed,
      isNull,
    );
  });

  testWidgets('shows a failure and tries again', (tester) async {
    foods.failure = const ServerFailure();
    await pump(tester);
    expect(find.text('Butter'), findsNothing);

    foods.failure = null;
    await tester.tap(find.text('Nochmal versuchen'));
    await tester.pumpAndSettle();
    expect(find.text('Butter'), findsOneWidget);
  });

  testWidgets('tells guests that they can\'t', (tester) async {
    foods.failure = const UnauthorizedFailure();
    await pump(tester);

    expect(
      find.text('Als Gast kannst du Zutaten nicht einordnen.'),
      findsOneWidget,
    );
  });

  testWidgets('says when everything is classified', (tester) async {
    foods = FakeFoodRepository(const [
      Food(id: 5, name: 'Salz', diet: Diet.vegan),
    ]);
    await pump(tester);

    expect(find.text('Alles eingeordnet'), findsOneWidget);
    expect(
      find.text('Alle Zutaten eurer Rezepte sind eingeordnet.'),
      findsOneWidget,
    );
  });

  testWidgets('fits at 320 px with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(tester);
    tester.view.physicalSize = const Size(320, 640);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  group('goldens', skip: goldenSkip, () {
    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets('classify in $name', tags: goldenTags, (tester) async {
        await pump(tester, theme: theme);
        await tester.tap(chip('Butter', 'Vegetarisch'));
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../goldens/food_diets_$name.png'),
        );
      });
    }
  });
}
