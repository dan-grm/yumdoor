import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/app/repository_providers.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/design/components/buttons.dart';
import 'package:yumdoor/design/components/ingredient_row.dart';
import 'package:yumdoor/design/components/timer_chip.dart';
import 'package:yumdoor/design/design.dart';
import 'package:yumdoor/domain/models/diet.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/models/ingredient.dart';
import 'package:yumdoor/domain/models/keyword.dart';
import 'package:yumdoor/domain/models/recipe.dart';
import 'package:yumdoor/domain/models/recipe_step.dart';
import 'package:yumdoor/features/common/loading_indicator.dart';
import 'package:yumdoor/features/recipe/recipe_gallery.dart';
import 'package:yumdoor/features/recipe/recipe_meta.dart';
import 'package:yumdoor/features/recipe/recipe_screen.dart';
import 'package:yumdoor/features/recipe/shopping_sheet.dart';

import '../../fakes/fake_book_user_repositories.dart';
import '../../fakes/fake_connectivity_service.dart';
import '../../fakes/fake_cook_log_repository.dart';
import '../../fakes/fake_offline_cache.dart';
import '../../fakes/fake_recipe_picture_repository.dart';
import '../../fakes/fake_recipe_repository.dart';
import '../../fakes/fake_shopping_repository.dart';
import '../../fixtures/recipes.dart';
import '../fonts.dart';
import '../golden.dart';
import '../harness.dart';

void main() {
  late FakeRecipeRepository repository;
  late FakeShoppingRepository shopping;
  late FakeRecipePictureRepository pictures;
  late FakeConnectivityService connectivity;

  setUpAll(loadBundledFonts);

  setUp(() {
    repository = FakeRecipeRepository([ofenkarotten, longNames]);
    shopping = FakeShoppingRepository();
    pictures = FakeRecipePictureRepository();
    connectivity = FakeConnectivityService();
  });

  Future<GoRouter> pumpRecipe(
    WidgetTester tester,
    int id, {
    ThemeData? theme,
    Size size = phoneSize,
    int? servings,
  }) => pumpRoutes(
    tester,
    location: recipeLocation(id, servings: servings),
    theme: theme,
    size: size,
    overrides: [
      recipeRepositoryProvider.overrideWithValue(repository),
      recipePictureRepositoryProvider.overrideWithValue(pictures),
      offlineCacheProvider.overrideWithValue(FakeOfflineCache()),
      shoppingRepositoryProvider.overrideWithValue(shopping),
      cookLogRepositoryProvider.overrideWithValue(FakeCookLogRepository()),
      bookRepositoryProvider.overrideWithValue(FakeBookRepository()),
      userRepositoryProvider.overrideWithValue(FakeUserRepository()),
      connectivityServiceProvider.overrideWithValue(connectivity),
    ],
    routes: [
      GoRoute(
        path: '/recipe/:id',
        builder: (context, state) => RecipeScreen(
          recipeId: int.parse(state.pathParameters['id']!),
          servings: int.tryParse(state.uri.queryParameters['servings'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/shopping',
        builder: (context, state) => const Text('shopping list'),
      ),
      GoRoute(
        path: '/recipe/:id/cook',
        builder: (context, state) => Text('cook ${state.uri}'),
      ),
      GoRoute(
        path: '/recipe/:id/cooked',
        builder: (context, state) => Text('cooked ${state.uri}'),
      ),
      GoRoute(
        path: '/recipe/:id/edit',
        builder: (context, state) => Text('edit ${state.uri}'),
      ),
    ],
  );

  Future<void> tapTooltip(WidgetTester tester, String tooltip) async {
    final button = find.byTooltip(tooltip);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
  }

  testWidgets('shows the recipe with amounts for its own servings', (
    tester,
  ) async {
    await pumpRecipe(tester, ofenkarotten.id);

    expect(find.text('Ofenkarotten mit Feta'), findsOneWidget);
    expect(
      find.text('15\u00a0Min\u00a0Arbeit · 20\u00a0Min\u00a0Warten'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('15 Min Arbeit, 20 Min Warten'),
      findsOneWidget,
    );
    expect(find.text('4,5 ￼', findRichText: true), findsOneWidget);
    expect(find.bySemanticsLabel('4,5 von 5 Sternen'), findsOneWidget);
    expect(find.text('Vegetarisch'), findsOneWidget);
    expect(find.text('2 Portionen'), findsOneWidget);
    expect(find.text('Karotten'), findsOneWidget);
    expect(find.text('300 g'), findsOneWidget);
    expect(find.text('½ TL'), findsOneWidget);
    expect(find.text('¼ Bund'), findsOneWidget);
    expect(find.text('Salz'), findsOneWidget);
    expect(find.textContaining('Rezept ist für'), findsNothing);
    // Under the headings of the steps; those before the first have none.
    expect(find.text('ANRICHTEN'), findsOneWidget);
    expect(find.textContaining('SCHRITT'), findsNothing);
    // For the "recently viewed" search order.
    expect(repository.views, [ofenkarotten.id]);
  });

  for (final (working, waiting, shown) in [
    (25, 0, '25 Min Arbeit'),
    (0, 90, '90 Min Warten'),
    (0, 0, null),
  ]) {
    testWidgets('with $working min work and $waiting min waiting: $shown', (
      tester,
    ) async {
      repository = FakeRecipeRepository([
        ofenkarotten.copyWith(
          workingTime: Duration(minutes: working),
          waitingTime: Duration(minutes: waiting),
        ),
      ]);
      await pumpRecipe(tester, ofenkarotten.id);

      if (shown == null) {
        expect(find.byType(RecipeTimesLine), findsNothing);
      } else {
        expect(find.bySemanticsLabel(shown), findsOneWidget);
      }
      expect(find.bySemanticsLabel('4,5 von 5 Sternen'), findsOneWidget);
    });
  }

  testWidgets('the times wrap between them at 320 px with large text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpRecipe(tester, ofenkarotten.id, size: const Size(320, 640));

    expect(tester.takeException(), isNull);
    final line = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byType(RecipeTimesLine),
        matching: find.byType(RichText),
      ),
    );
    final text = line.text.toPlainText();
    double top(String part) => line
        .getBoxesForSelection(
          TextSelection(
            baseOffset: text.indexOf(part),
            extentOffset: text.indexOf(part) + part.length,
          ),
        )
        .single
        .top;
    expect(top('20\u00a0Min\u00a0Warten'), greaterThan(top('15')));
  });

  testWidgets('says when it is certainly vegan or vegetarian', (tester) async {
    Recipe having(int id, List<Diet?> diets, {List<Keyword>? keywords}) =>
        Recipe(
          id: id,
          name: 'Rezept',
          keywords: keywords ?? const [],
          steps: [
            RecipeStep(
              id: id,
              ingredients: [
                for (final (i, diet) in diets.indexed)
                  Ingredient(
                    id: i,
                    food: Food(id: i, name: 'Zutat $i', diet: diet),
                  ),
              ],
            ),
          ],
        );

    for (final (diets, shown) in [
      ([Diet.vegan, Diet.vegan], 'Vegan'),
      ([Diet.vegan, Diet.vegetarian], 'Vegetarisch'),
      ([Diet.vegan, null], null),
      ([Diet.vegan, Diet.neither], null),
    ]) {
      repository = FakeRecipeRepository([having(50, diets)]);
      await tester.pumpWidget(const SizedBox());
      await pumpRecipe(tester, 50);
      for (final name in ['Vegan', 'Vegetarisch']) {
        expect(find.text(name), name == shown ? findsOneWidget : findsNothing);
      }
    }

    // Not twice next to a keyword of that name.
    repository = FakeRecipeRepository([
      having(50, [Diet.vegan], keywords: const [Keyword(id: 1, name: 'vegan')]),
    ]);
    await tester.pumpWidget(const SizedBox());
    await pumpRecipe(tester, 50);
    expect(find.text('vegan'), findsOneWidget);
    expect(find.text('Vegan'), findsNothing);
  });

  testWidgets('the servings picker rescales the ingredients', (tester) async {
    await pumpRecipe(tester, ofenkarotten.id);

    await tapTooltip(tester, 'Mehr Portionen');
    await tapTooltip(tester, 'Mehr Portionen');

    expect(find.text('4 Portionen'), findsOneWidget);
    expect(find.text('600 g'), findsOneWidget);
    expect(find.text('2 EL'), findsOneWidget);
    expect(find.text('1 TL'), findsOneWidget);
    expect(find.text('200 g'), findsOneWidget);
    expect(find.text('½ Bund'), findsOneWidget);
    expect(
      find.text('Rezept ist für 2 Portionen, Mengen umgerechnet'),
      findsOneWidget,
    );
    expect(find.text('Kochen starten · 4 Portionen'), findsOneWidget);

    await tapTooltip(tester, 'Weniger Portionen');
    expect(find.text('3 Portionen'), findsOneWidget);
    expect(find.text('450 g'), findsOneWidget);
    expect(find.text('1½ EL'), findsOneWidget);
  });

  testWidgets('servings stop at 1, with the minus button disabled', (
    tester,
  ) async {
    await pumpRecipe(tester, ofenkarotten.id);

    await tapTooltip(tester, 'Weniger Portionen');

    expect(find.text('1 Portion'), findsOneWidget);
    expect(find.text('150 g'), findsOneWidget);
    final minus = tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip('Weniger Portionen'),
        matching: find.byType(IconButton),
      ),
    );
    expect(minus.onPressed, isNull);
  });

  testWidgets('"Kochen starten" opens cooking mode with the servings', (
    tester,
  ) async {
    await pumpRecipe(tester, ofenkarotten.id);

    await tapTooltip(tester, 'Mehr Portionen');
    await tester.tap(find.text('Kochen starten · 3 Portionen'));
    await tester.pumpAndSettle();

    expect(find.text('cook /recipe/7/cook?servings=3'), findsOneWidget);
  });

  testWidgets('starts with the servings it was opened for, as from a plan', (
    tester,
  ) async {
    await pumpRecipe(tester, ofenkarotten.id, servings: 4);

    expect(find.text('4 Portionen'), findsOneWidget);
    expect(find.text('600 g'), findsOneWidget);
    await tester.tap(find.text('Kochen starten · 4 Portionen'));
    await tester.pumpAndSettle();

    expect(find.text('cook /recipe/7/cook?servings=4'), findsOneWidget);
  });

  testWidgets('"Als gekocht markieren" opens the cook log with the servings', (
    tester,
  ) async {
    await pumpRecipe(tester, ofenkarotten.id);

    await tapTooltip(tester, 'Mehr Portionen');
    await tester.ensureVisible(find.text('Als gekocht markieren'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Als gekocht markieren'));
    await tester.pumpAndSettle();

    expect(
      find.text('cooked /recipe/7/cooked?servings=3&pickDate=1'),
      findsOneWidget,
    );
  });

  /// Ofenkarotten with every food in [onHand] on hand ('Salz' is never
  /// bought).
  Recipe withOnHand(Set<String> onHand) => ofenkarotten.copyWith(
    steps: [
      for (final step in ofenkarotten.steps)
        step.copyWith(
          ingredients: [
            for (final ingredient in step.ingredients)
              ingredient.copyWith(
                food: ingredient.food?.copyWith(
                  onHand: onHand.contains(ingredient.food?.name),
                ),
              ),
          ],
        ),
    ],
  );

  Future<void> tapShop(WidgetTester tester) async {
    await tester.tap(find.text('Einkaufen'));
    await tester.pumpAndSettle();
  }

  group('"Einkaufen"', () {
    Finder row(String name) => find.ancestor(
      of: find.descendant(
        of: find.byType(ShoppingSheet),
        matching: find.text(name),
      ),
      matching: find.byType(IngredientRow),
    );
    bool selected(WidgetTester tester, String name) =>
        tester.widget<IngredientRow>(row(name)).selected!;
    Future<void> tapText(WidgetTester tester, String text) async {
      await tester.tap(
        find.descendant(
          of: find.byType(ShoppingSheet),
          matching: find.text(text),
        ),
      );
      await tester.pumpAndSettle();
    }

    PillButton addButton(WidgetTester tester) => tester.widget<PillButton>(
      find.descendant(
        of: find.byType(ShoppingSheet),
        matching: find.byType(PillButton),
      ),
    );

    testWidgets('adds only the chosen ingredients, for the chosen servings', (
      tester,
    ) async {
      repository = FakeRecipeRepository([
        withOnHand({'Olivenöl', 'Kreuzkümmel, gemahlen'}),
      ]);
      await pumpRecipe(tester, ofenkarotten.id);
      await tapTooltip(tester, 'Mehr Portionen');
      await tapTooltip(tester, 'Mehr Portionen');

      await tapShop(tester);
      expect(shopping.added, isEmpty);
      expect(find.text('Für 4 Portionen'), findsOneWidget);
      expect(selected(tester, 'Karotten'), isTrue);
      expect(tester.widget<IngredientRow>(row('Karotten')).amount, '600 g');
      expect(selected(tester, 'Olivenöl'), isFalse);
      expect(
        tester.widget<IngredientRow>(row('Olivenöl')).note,
        endsWith('Normalerweise zuhause'),
      );
      // The heading of the recipe.
      expect(
        find.descendant(
          of: find.byType(ShoppingSheet),
          matching: find.text('ANRICHTEN'),
        ),
        findsOneWidget,
      );
      expect(addButton(tester).label, 'Hinzufügen (4)');

      // Anywhere on the row.
      await tester.tapAt(
        tester.getTopLeft(row('Karotten')) + const Offset(4, 4),
      );
      await tester.pumpAndSettle();
      await tapText(tester, 'Olivenöl');
      await tapText(tester, 'Feta');
      expect(addButton(tester).label, 'Hinzufügen (3)');
      await tapText(tester, 'Hinzufügen (3)');

      expect(shopping.added, [(recipeId: 7, servings: 4.0, mealPlanId: null)]);
      final foods = {
        for (final step in ofenkarotten.steps)
          for (final i in step.ingredients) ?i.food?.id: i.food!.name,
      };
      expect(
        [for (final entry in shopping.addedEntries) foods[entry.foodId]],
        ['Olivenöl', 'Salz', 'Petersilie'],
      );
      expect(shopping.addedEntries.first.amount, 2);
      expect(find.byType(ShoppingSheet), findsNothing);
      expect(
        find.text('3 Artikel zur Einkaufsliste hinzugefügt'),
        findsOneWidget,
      );
    });

    testWidgets('closing the sheet adds nothing', (tester) async {
      await pumpRecipe(tester, ofenkarotten.id);
      await tapShop(tester);

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(find.byType(ShoppingSheet), findsNothing);
      expect(shopping.added, isEmpty);
    });

    testWidgets('selects all or none; none can\'t be added', (tester) async {
      repository = FakeRecipeRepository([
        withOnHand({'Olivenöl'}),
      ]);
      await pumpRecipe(tester, ofenkarotten.id);
      await tapShop(tester);

      await tapText(tester, 'Alle abwählen');
      expect(addButton(tester).label, 'Hinzufügen (0)');
      expect(addButton(tester).onPressed, isNull);
      await tapText(tester, 'Alle auswählen');
      expect(addButton(tester).label, 'Hinzufügen (6)');
      expect(selected(tester, 'Olivenöl'), isTrue);
    });

    testWidgets('"Zur Liste" opens the shopping list', (tester) async {
      await pumpRecipe(tester, ofenkarotten.id);

      await tapShop(tester);
      await tapText(tester, 'Hinzufügen (6)');
      await tester.tap(find.text('Zur Liste'));
      await tester.pumpAndSettle();

      expect(find.text('shopping list'), findsOneWidget);
    });

    testWidgets('a failure keeps the sheet and the choice, to try again', (
      tester,
    ) async {
      shopping.failure = const ServerFailure();
      await pumpRecipe(tester, ofenkarotten.id);

      await tapShop(tester);
      await tapText(tester, 'Feta');
      await tapText(tester, 'Hinzufügen (5)');

      expect(shopping.added, isEmpty);
      expect(
        find.textContaining('Nicht auf die Liste gekommen.'),
        findsOneWidget,
      );
      expect(selected(tester, 'Feta'), isFalse);
      shopping.failure = null;
      await tapText(tester, 'Hinzufügen (5)');
      expect(shopping.added, hasLength(1));
      expect(find.byType(ShoppingSheet), findsNothing);
    });

    testWidgets('shows that it is adding, adds once, then closes', (
      tester,
    ) async {
      final gate = Completer<void>();
      shopping.addRecipeGate = gate.future;
      await pumpRecipe(tester, ofenkarotten.id);
      await tapShop(tester);
      final add = find.text('Hinzufügen (6)');
      await tester.tap(add);
      await tester.pump();

      expect(find.bySemanticsLabel(RegExp('Wird hinzugefügt')), findsOneWidget);
      await tester.tap(add, warnIfMissed: false);
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(ShoppingSheet), findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();
      expect(shopping.added, hasLength(1));
      expect(find.byType(ShoppingSheet), findsNothing);
      expect(
        find.text('6 Artikel zur Einkaufsliste hinzugefügt'),
        findsOneWidget,
      );
    });

    testWidgets('closes also with something open above it', (tester) async {
      final gate = Completer<void>();
      shopping.addRecipeGate = gate.future;
      await pumpRecipe(tester, ofenkarotten.id);
      await tapShop(tester);
      await tester.tap(find.text('Hinzufügen (6)'));
      await tester.pump();
      unawaited(
        showDialog<void>(
          context: tester.element(find.byType(ShoppingSheet)),
          builder: (_) => const Text('above'),
        ),
      );
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(ShoppingSheet, skipOffstage: false), findsNothing);
      expect(find.text('above'), findsOneWidget);
    });

    testWidgets('says so when adding fails after the sheet was dragged away', (
      tester,
    ) async {
      final gate = Completer<void>();
      shopping
        ..failure = const ServerFailure()
        ..addRecipeGate = gate.future;
      await pumpRecipe(tester, ofenkarotten.id);
      await tapShop(tester);
      await tester.tap(find.text('Hinzufügen (6)'));
      await tester.pump();

      await tester.fling(
        find.text('Zur Einkaufsliste'),
        const Offset(0, 600),
        2000,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      gate.complete();
      await tester.pumpAndSettle();

      expect(find.byType(ShoppingSheet), findsNothing);
      expect(
        find.textContaining('Nicht auf die Liste gekommen.'),
        findsOneWidget,
      );
    });

    testWidgets('a recipe that can\'t be read can be tried again', (
      tester,
    ) async {
      await pumpRecipe(tester, ofenkarotten.id);
      final recipe = repository.recipes.remove(ofenkarotten.id)!;
      await tapShop(tester);

      repository.recipes[ofenkarotten.id] = recipe;
      await tapText(tester, 'Nochmal versuchen');
      expect(row('Feta'), findsOneWidget);
    });

    testWidgets('rows are checkboxes of at least 44 px, and it fits 320 px', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpRecipe(tester, longNames.id, size: const Size(320, 640));
      await tapShop(tester);

      expect(tester.takeException(), isNull);
      for (final element in find.byType(IngredientRow).evaluate()) {
        expect(element.size!.height, greaterThanOrEqualTo(44));
      }
      final first = find.descendant(
        of: find.byType(ShoppingSheet),
        matching: find.byType(IngredientRow),
      );
      expect(
        tester.getSemantics(first.first),
        isSemantics(hasCheckedState: true, isChecked: true, hasTapAction: true),
      );
      // Stays in view while the list scrolls.
      expect(
        tester.getRect(find.textContaining('Hinzufügen (')).bottom,
        lessThan(640),
      );
      semantics.dispose();
    });

    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets(
        'sheet in $name',
        skip: goldenSkip != null,
        tags: goldenTags,
        (tester) async {
          repository = FakeRecipeRepository([
            withOnHand({'Olivenöl'}),
          ]);
          await pumpRecipe(tester, ofenkarotten.id, theme: theme);
          await tapShop(tester);
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('../goldens/recipe_shopping_$name.png'),
          );
        },
      );
    }

    testWidgets('is disabled offline, like planning', (tester) async {
      connectivity.isOnline = false;
      await pumpRecipe(tester, ofenkarotten.id);

      TextButton button(String label) => tester.widget<TextButton>(
        find.ancestor(of: find.text(label), matching: find.byType(TextButton)),
      );
      expect(button('Einkaufen').onPressed, isNull);
      expect(button('Planen').onPressed, isNull);
      expect(
        find.textContaining('Offline kannst du nichts ändern.'),
        findsOneWidget,
      );
    });
  });

  testWidgets('"Bearbeiten" opens the editor', (tester) async {
    await pumpRecipe(tester, ofenkarotten.id);

    await tester.ensureVisible(find.text('Bearbeiten'));
    await tester.tap(find.text('Bearbeiten'));
    await tester.pumpAndSettle();

    expect(find.text('edit /recipe/7/edit'), findsOneWidget);
  });

  testWidgets('long German names fit at 390 px', (tester) async {
    await pumpRecipe(tester, longNames.id);
    await tapTooltip(tester, 'Mehr Portionen');

    expect(tester.takeException(), isNull);
    expect(
      find.textContaining('Rote Bete, vorgegart, vakuumverpackt'),
      findsOneWidget,
    );
    expect(find.text('1.543 Vakuumpackungen à 500 Gramm'), findsOneWidget);
    expect(find.text('Für den Walnusskrokant mit Ahornsirup'), findsOneWidget);
  });

  testWidgets('while it loads, the back button is there', (tester) async {
    final router = await pumpRecipe(tester, ofenkarotten.id);
    final gate = repository.fetchGate = Completer<void>();
    unawaited(router.push('/recipe/${longNames.id}'));
    await tester.pump();
    await tester.pump();
    await tester.pump(loadingIndicatorDelay);

    expect(find.byType(LoadingIndicator), findsOneWidget);
    await tester.tap(find.byTooltip('Zurück').hitTestable());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LoadingIndicator), findsNothing);
    expect(find.text('Ofenkarotten mit Feta'), findsOneWidget);
    gate.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('a missing recipe explains itself and can be retried', (
    tester,
  ) async {
    await pumpRecipe(tester, 999);

    expect(
      find.text('Dieses Rezept gibt es nicht, oder du darfst es nicht sehen.'),
      findsOneWidget,
    );

    repository.recipes[999] = ofenkarotten.copyWith(id: 999);
    await tester.tap(find.text('Nochmal versuchen'));
    await tester.pumpAndSettle();

    expect(find.text('Ofenkarotten mit Feta'), findsOneWidget);
  });

  testWidgets('offline failures say so', (tester) async {
    repository.failure = const OfflineFailure();
    await pumpRecipe(tester, ofenkarotten.id);

    expect(
      find.text(
        'Der Server ist gerade nicht erreichbar. Prüf deine Verbindung.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('the description is rendered as Markdown', (tester) async {
    repository.recipes[ofenkarotten.id] = ofenkarotten.copyWith(
      description: 'Süß und **knusprig**.\n\n- passt zu Couscous',
    );
    await pumpRecipe(tester, ofenkarotten.id);

    expect(find.text('Süß und knusprig.', findRichText: true), findsOneWidget);
    expect(find.text('passt zu Couscous', findRichText: true), findsOneWidget);
    expect(find.textContaining('**'), findsNothing);
  });

  group('layout', () {
    for (final size in [phoneSize, landscapeSize, tabletSize]) {
      testWidgets('fits at ${size.width.round()}×${size.height.round()}', (
        tester,
      ) async {
        await pumpRecipe(tester, ofenkarotten.id, size: size);

        expect(tester.takeException(), isNull);
        expect(find.text('Karotten'), findsOneWidget);
        if (size.width >= YumdoorTokens.light.sizeWide) {
          // The steps next to the ingredients, templates and all.
          expect(find.text('Zubereitung'), findsOneWidget);
          expect(
            tester.getTopLeft(find.text('Zubereitung')).dx,
            greaterThan(tester.getTopLeft(find.text('Karotten')).dx),
          );
          expect(
            find.textContaining('Karotten schräg', findRichText: true),
            findsOneWidget,
          );
        } else {
          expect(find.text('Zubereitung'), findsNothing);
        }
      });
    }

    testWidgets('wide: step templates follow the servings picker', (
      tester,
    ) async {
      repository.recipes[ofenkarotten.id] = ofenkarotten.copyWith(
        steps: [
          ofenkarotten.steps[1].copyWith(
            instruction: '{{ ingredients[0] }} schneiden.',
          ),
        ],
      );
      await pumpRecipe(tester, ofenkarotten.id, size: tabletSize);
      expect(
        find.text('300 g Karotten schneiden.', findRichText: true),
        findsOneWidget,
      );

      await tapTooltip(tester, 'Mehr Portionen');
      expect(
        find.text('450 g Karotten schneiden.', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('wide: steps are numbered; steps without text are left out', (
      tester,
    ) async {
      repository.recipes[ofenkarotten.id] = ofenkarotten.copyWith(
        steps: [
          ofenkarotten.steps[0].copyWith(instruction: ''),
          ...ofenkarotten.steps.skip(1),
        ],
      );
      await pumpRecipe(tester, ofenkarotten.id, size: tabletSize);

      expect(find.text('SCHRITT 1'), findsNothing);
      expect(find.text('SCHRITT 2'), findsOneWidget);
      // A named step keeps its number, with the name below.
      expect(find.text('SCHRITT 3'), findsOneWidget);
      expect(find.text('Anrichten'), findsOneWidget);
    });

    testWidgets('wide: durations aren\'t highlighted outside cooking mode', (
      tester,
    ) async {
      await pumpRecipe(tester, ofenkarotten.id, size: tabletSize);

      // Step 2 roasts "25 Minuten"; timers start in cooking mode only.
      expect(find.textContaining('25 Minuten'), findsOneWidget);
      expect(find.byType(TimerHighlight), findsNothing);
    });

    testWidgets('wide without any step text keeps one column', (tester) async {
      repository.recipes[ofenkarotten.id] = ofenkarotten.copyWith(
        steps: [
          for (final step in ofenkarotten.steps)
            step.copyWith(instruction: '', name: ''),
        ],
      );
      await pumpRecipe(tester, ofenkarotten.id, size: tabletSize);

      expect(find.text('Zubereitung'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('long German names fit on a phone in landscape', (
      tester,
    ) async {
      await pumpRecipe(tester, longNames.id, size: landscapeSize);

      expect(tester.takeException(), isNull);
    });
  });

  group('pictures', () {
    final gallery = find.byType(RecipeGallery);

    void put(int count) {
      repository.recipes[ofenkarotten.id] = ofenkarotten.copyWith(
        image: Uri.parse('https://example.com/a_7.jpg'),
      );
      for (var i = 1; i < count; i++) {
        pictures.put(ofenkarotten.id);
      }
    }

    testWidgets('one has no position', (tester) async {
      put(1);
      await pumpRecipe(tester, ofenkarotten.id);
      expect(find.text('1 / 1'), findsNothing);
      await tester.tap(gallery);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Schließen'), findsOneWidget);
      expect(find.byTooltip('Nächstes Bild'), findsNothing);
    });

    testWidgets('none cannot be enlarged', (tester) async {
      await pumpRecipe(tester, ofenkarotten.id);
      await tester.tap(gallery);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Schließen'), findsNothing);
    });

    testWidgets('swiping shows the next; tapping enlarges it', (tester) async {
      put(3);
      await pumpRecipe(tester, ofenkarotten.id);
      expect(find.text('1 / 3'), findsOneWidget);

      await tester.fling(gallery, const Offset(-200, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('2 / 3'), findsOneWidget);
      // Back to the first, not out of the recipe.
      await tester.fling(gallery, const Offset(200, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('1 / 3'), findsOneWidget);
      expect(find.byType(RecipeScreen), findsOneWidget);

      await tester.tap(gallery);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Nächstes Bild'));
      await tester.pumpAndSettle();
      await tester.fling(
        find.byType(InteractiveViewer).first,
        const Offset(-200, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('3 / 3'), findsOneWidget);
      await tester.tap(find.byTooltip('Schließen'));
      await tester.pumpAndSettle();
      // The page shows the one looked at last.
      expect(find.byType(RecipeScreen), findsOneWidget);
      expect(find.text('3 / 3'), findsOneWidget);
    });

    testWidgets('two fingers enlarge it, one then moves it', (tester) async {
      put(2);
      await pumpRecipe(tester, ofenkarotten.id);
      await tester.tap(gallery);
      await tester.pumpAndSettle();
      final viewer = find.byType(InteractiveViewer).first;
      final center = tester.getCenter(viewer);
      final a = await tester.startGesture(center - const Offset(20, 0));
      final b = await tester.startGesture(center + const Offset(20, 0));
      await tester.pump();
      for (var i = 0; i < 5; i++) {
        await a.moveBy(const Offset(-20, 0));
        await b.moveBy(const Offset(20, 0));
        await tester.pump();
      }
      await a.up();
      await b.up();
      await tester.pumpAndSettle();
      double scale() => tester
          .widget<InteractiveViewer>(viewer)
          .transformationController!
          .value
          .getMaxScaleOnAxis();
      expect(scale(), greaterThan(1.5));
      await tester.drag(viewer, const Offset(-100, 0));
      await tester.pumpAndSettle();
      expect(find.text('1 / 2'), findsOneWidget);
      expect(scale(), greaterThan(1.5));
    });

    testWidgets('offline only the title picture', (tester) async {
      put(3);
      connectivity.isOnline = false;
      await pumpRecipe(tester, ofenkarotten.id);
      expect(find.text('1 / 3'), findsNothing);
      expect(pictures.calls, isEmpty);
    });
  });

  group('goldens', skip: goldenSkip, () {
    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets('Markdown description in $name', tags: goldenTags, (
        tester,
      ) async {
        repository.recipes[ofenkarotten.id] = ofenkarotten.copyWith(
          description:
              'Süß, salzig und *knusprig*. Nach einem Rezept von '
              '[Oma Erna](https://example.com/oma).\n\n'
              '- passt zu **Couscous**\n'
              '- schmeckt auch kalt',
        );
        await pumpRecipe(tester, ofenkarotten.id, theme: theme);

        await expectLater(
          find.byType(RecipeScreen),
          matchesGoldenFile('../goldens/recipe_description_$name.png'),
        );
      });

      testWidgets('several pictures in $name', tags: goldenTags, (
        tester,
      ) async {
        repository.recipes[ofenkarotten.id] = ofenkarotten.copyWith(
          image: Uri.parse('https://example.com/a_7.jpg'),
        );
        pictures.put(ofenkarotten.id);
        await pumpRecipe(tester, ofenkarotten.id, theme: theme);
        await expectLater(
          find.byType(RecipeScreen),
          matchesGoldenFile('../goldens/recipe_pictures_$name.png'),
        );
        await tester.tap(find.byType(RecipeGallery));
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../goldens/recipe_picture_full_$name.png'),
        );
      });

      testWidgets('tablet in $name', tags: goldenTags, (tester) async {
        await pumpRecipe(
          tester,
          ofenkarotten.id,
          theme: theme,
          size: tabletSize,
        );

        await expectLater(
          find.byType(RecipeScreen),
          matchesGoldenFile('../goldens/recipe_tablet_$name.png'),
        );
      });
    }
  });
}
