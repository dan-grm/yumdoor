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
      Food(id: 7, name: 'Zucker'),
    ])..uses = {1: 2, 2: 7, 3: 1, 4: 3, 5: 20, 7: 9};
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

  /// The button that accepts the group headed [heading].
  Finder accept(String heading) => find.descendant(
    of: find
        .ancestor(of: find.text(heading), matching: find.byType(Wrap))
        .first,
    matching: find.byType(PillButton),
  );

  testWidgets('groups the open foods by suggestion, most used first', (
    tester,
  ) async {
    await pump(tester);
    tester.view.physicalSize = const Size(390, 1600);
    await tester.pumpAndSettle();

    expect(find.text('5 noch offen'), findsOneWidget);
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    final order = [
      'Vegan · 2',
      'Zucker',
      'Karotte',
      'Vegetarisch · 1',
      'Butter',
      'Weder noch · 1',
      'Speck',
      'Kein Vorschlag · 1',
      'Pesto',
    ].map(top).toList();
    expect(order, [...order]..sort());
    // Classified already, and in no recipe.
    expect(find.text('Salz'), findsNothing);
    expect(find.text('Küchenrolle'), findsNothing);

    await tester.tap(find.text('Alle'));
    await tester.pumpAndSettle();
    expect(top('Noch offen · 5'), lessThan(top('Pesto')));
    expect(find.text('Vorschlag: Weder noch'), findsOneWidget);
    expect(find.byType(PillButton), findsNothing);
    expect(top('Pesto'), lessThan(top('Vegan · 1')));
    expect(top('Vegan · 1'), lessThan(top('Salz')));
    expect(selected(tester, 'Salz', 'Vegan'), isTrue);
    expect(find.text('Küchenrolle'), findsNothing);
  });

  testWidgets('classifies one, corrects it and takes it back', (tester) async {
    await pump(tester);

    await tester.tap(chip('Butter', 'Vegan'));
    await tester.pumpAndSettle();
    expect(dietOf(2), Diet.vegan);
    expect(find.text('4 noch offen'), findsOneWidget);
    // Still there, to correct it.
    expect(selected(tester, 'Butter', 'Vegan'), isTrue);

    await tester.tap(chip('Butter', 'Vegetarisch'));
    await tester.pumpAndSettle();
    expect(dietOf(2), Diet.vegetarian);

    await tester.tap(chip('Butter', 'Vegetarisch'));
    await tester.pumpAndSettle();
    expect(dietOf(2), isNull);
    expect(find.text('5 noch offen'), findsOneWidget);
  });

  testWidgets('accepts one group, leaving what was corrected', (tester) async {
    await pump(tester);

    final before = tester.getTopLeft(find.text('Zucker')).dy;
    await tester.tap(chip('Zucker', 'Nein'));
    await tester.pumpAndSettle();
    // Doesn't move to another group.
    expect(tester.getTopLeft(find.text('Zucker')).dy, before);

    await tester.tap(accept('Vegan · 2'));
    await tester.pumpAndSettle();

    expect(foods.diets, [
      (foodId: 7, diet: Diet.neither),
      (foodId: 1, diet: Diet.vegan),
    ]);
    expect(find.text('Karotte'), findsNothing);
    expect(find.text('Zucker'), findsOneWidget);
    expect(accept('Vegan · 1'), findsNothing);
    expect(accept('Vegetarisch · 1'), findsOneWidget);
    expect(accept('Kein Vorschlag · 1'), findsNothing);
    expect(find.text('3 noch offen'), findsOneWidget);
  });

  testWidgets('the heading stays while its group is scrolled', (tester) async {
    foods = FakeFoodRepository([
      for (var i = 1; i < 30; i++) Food(id: i, name: 'Karotte $i'),
    ])..uses = {for (var i = 1; i < 30; i++) i: 1};
    await pump(tester);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -1200));
    await tester.pumpAndSettle();
    expect(find.text('Karotte 1'), findsNothing);
    expect(accept('Vegan · 29').hitTestable(), findsOneWidget);
  });

  testWidgets('only accepts those of the foods searched for', (tester) async {
    await pump(tester);

    await tester.enterText(find.byType(TextField), 'karot');
    await tester.pumpAndSettle();
    expect(find.text('Butter'), findsNothing);
    await tester.tap(accept('Vegan · 1'));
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
    expect(find.text('5 noch offen'), findsOneWidget);

    await tester.tap(accept('Vegetarisch · 1'));
    await tester.pumpAndSettle();
    expect(find.text('Das konnte nicht gespeichert werden.'), findsOneWidget);
    // Can be tried again.
    expect(accept('Vegetarisch · 1'), findsOneWidget);
    expect(dietOf(2), isNull);
  });

  testWidgets('changes nothing offline', (tester) async {
    await pump(tester, connectivity: FakeConnectivityService(isOnline: false));

    await tester.tap(chip('Butter', 'Vegan'), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(foods.diets, isEmpty);
    for (final button in tester.widgetList<PillButton>(
      find.byType(PillButton),
    )) {
      expect(button.onPressed, isNull);
    }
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
