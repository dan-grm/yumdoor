import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/app/repository_providers.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/design/components/ingredient_row.dart';
import 'package:yumdoor/design/design.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/services/shopping_items.dart';
import 'package:yumdoor/domain/models/parsed_ingredient.dart';
import 'package:yumdoor/domain/models/recipe.dart';
import 'package:yumdoor/domain/models/recipe_draft.dart';
import 'package:yumdoor/domain/models/unit.dart';
import 'package:yumdoor/features/editor/editor_field.dart';
import 'package:yumdoor/features/editor/editor_screen.dart';
import 'package:yumdoor/features/editor/ingredient_entry.dart';
import 'package:yumdoor/features/editor/ingredient_sheets.dart';
import 'package:yumdoor/features/editor/ingredients_tab.dart';
import 'package:yumdoor/features/recipe/recipe_screen.dart';
import 'package:yumdoor/features/search/search_providers.dart';

import '../../fakes/fake_connectivity_service.dart';
import '../../fakes/fake_draft_store.dart';
import '../../fakes/fake_food_keyword_repositories.dart';
import '../../fakes/fake_ingredient_parser.dart';
import '../../fakes/fake_recipe_picture_repository.dart';
import '../../fakes/fake_recipe_repository.dart';
import '../../fakes/fake_unload_guard.dart';
import '../../fixtures/recipes.dart';
import '../fonts.dart';
import '../golden.dart';
import '../harness.dart';

void main() {
  late FakeRecipeRepository recipes;
  late FakeFoodRepository foods;
  late FakeUnitRepository units;
  late FakeIngredientParser parser;
  late FakeConnectivityService connectivity;
  late FakeDraftStore drafts;

  setUpAll(loadBundledFonts);

  setUp(() {
    recipes = FakeRecipeRepository([ofenkarotten, longNames]);
    foods = FakeFoodRepository(const [
      Food(id: 1, name: 'Karotte', pluralName: 'Karotten'),
      Food(id: 7, name: 'Karottengrün'),
    ]);
    units = FakeUnitRepository(const [
      Unit(id: 1, name: 'g'),
      Unit(id: 2, name: 'EL'),
    ]);
    parser = FakeIngredientParser({
      '200 g Karotten': const ParsedIngredient(
        originalText: '200 g Karotten',
        food: NamedRef(id: 1, name: 'Karotte'),
        unit: NamedRef(id: 1, name: 'g'),
        amount: 200,
      ),
    });
    connectivity = FakeConnectivityService();
    drafts = FakeDraftStore();
  });

  /// The editor of [recipeId] over its recipe screen, on the Zutaten tab.
  Future<void> pumpTab(
    WidgetTester tester, {
    int recipeId = 7,
    ThemeData? theme,
  }) async {
    final router = await pumpRoutes(
      tester,
      location: '/recipe/$recipeId',
      theme: theme,
      overrides: [
        recipeRepositoryProvider.overrideWithValue(recipes),
        recipePictureRepositoryProvider.overrideWithValue(
          FakeRecipePictureRepository(),
        ),
        foodRepositoryProvider.overrideWithValue(foods),
        unitRepositoryProvider.overrideWithValue(units),
        ingredientParserProvider.overrideWithValue(parser),
        connectivityServiceProvider.overrideWithValue(connectivity),
        draftStoreProvider.overrideWithValue(drafts),
        unloadGuardProvider.overrideWithValue(FakeUnloadGuard()),
      ],
      routes: [
        GoRoute(
          path: '/recipe/:id',
          builder: (context, state) =>
              RecipeScreen(recipeId: int.parse(state.pathParameters['id']!)),
          routes: [
            GoRoute(
              path: 'edit',
              builder: (context, state) => EditorScreen(
                recipeId: int.parse(state.pathParameters['id']!),
              ),
            ),
          ],
        ),
      ],
    );
    router.push<void>('/recipe/$recipeId/edit').ignore();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zutaten'));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder entryField() =>
      find.widgetWithText(TextField, 'z. B. 200 g Karotten, geschält');

  /// Types [line] into the entry field and presses Enter.
  Future<void> enterLine(WidgetTester tester, String line) async {
    await tester.ensureVisible(entryField());
    await tester.enterText(entryField(), line);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
  }

  /// Types [text] into the open picker and waits for its search.
  Future<void> typeInPicker(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField).last, text);
    await tester.pump(searchDebounce);
    await tester.pumpAndSettle();
  }

  /// The names of the ingredient rows, in order.
  List<String> rowNames(WidgetTester tester) => [
    for (final row in tester.widgetList<IngredientRow>(
      find.byType(IngredientRow),
    ))
      row.name,
  ];

  IngredientRow row(WidgetTester tester, String name) =>
      tester.widget<IngredientRow>(find.widgetWithText(IngredientRow, name));

  Future<void> menu(WidgetTester tester, String name, String action) async {
    await tap(tester, find.byTooltip('Aktionen für $name'));
    await tap(tester, find.text(action));
  }

  testWidgets('groups the ingredients by step, with the base servings', (
    tester,
  ) async {
    await pumpTab(tester);

    expect(find.text('Mengen für 2 Portionen (Grundrezept)'), findsOneWidget);
    expect(find.text('SCHRITT 2'), findsOneWidget);
    expect(find.text('SCHRITT 3 · ANRICHTEN'), findsOneWidget);
    expect(rowNames(tester), [
      'Karotte',
      'Olivenöl',
      'Kreuzkümmel, gemahlen',
      'Salz',
      'Feta',
      'Petersilie',
    ]);
    expect(row(tester, 'Karotte').amount, '300 g');
    expect(row(tester, 'Kreuzkümmel, gemahlen').amount, '½ TL');
    expect(row(tester, 'Salz').amount, '');
  });

  testWidgets('one step with ingredients is a flat list', (tester) async {
    recipes = FakeRecipeRepository([
      ofenkarotten.copyWith(
        steps: [
          for (final step in ofenkarotten.steps)
            if (step.id == 3) step.copyWith(ingredients: []) else step,
        ],
      ),
    ]);
    await pumpTab(tester);

    expect(find.textContaining('SCHRITT'), findsNothing);
    expect(rowNames(tester), hasLength(4));
  });

  testWidgets('adds a line that parses to the last step', (tester) async {
    await pumpTab(tester);

    await enterLine(tester, '200 g Karotten');

    expect(parser.parsed, ['200 g Karotten']);
    expect(find.text('Karotte hinzugefügt'), findsOneWidget);
    expect(rowNames(tester).last, 'Karotte');
    expect(
      tester
          .widgetList<IngredientRow>(
            find.widgetWithText(IngredientRow, 'Karotte'),
          )
          .last
          .amount,
      '200 g',
    );
    // The field is empty and keeps the focus for the next line.
    final field = tester.widget<TextField>(entryField());
    expect(field.controller!.text, isEmpty);
    expect(field.focusNode!.hasFocus, isTrue);
  });

  testWidgets('a new recipe gets its first ingredients', (tester) async {
    recipes = FakeRecipeRepository(const [Recipe(id: 9, name: 'Leer')]);
    await pumpTab(tester, recipeId: 9);

    expect(
      find.text(
        'Noch keine Zutaten. Gib unten eine Zeile ein, z. B. „200 g Karotten“.',
      ),
      findsOneWidget,
    );
    await enterLine(tester, '200 g Karotten');

    expect(rowNames(tester), ['Karotte']);
    expect(find.textContaining('Noch keine Zutaten'), findsNothing);
  });

  testWidgets('a line that does not parse is kept; a food can be picked', (
    tester,
  ) async {
    await pumpTab(tester);

    await enterLine(tester, 'etwas Grünes');

    expect(
      find.text(
        '„etwas Grünes“ nicht erkannt und als Notiz übernommen. '
        'Tipp die Zeile an, um eine Zutat zu wählen.',
      ),
      findsOneWidget,
    );
    expect(rowNames(tester).last, 'etwas Grünes');

    await tap(tester, find.text('etwas Grünes'));
    expect(find.text('Zutat bearbeiten'), findsOneWidget);
    await tap(tester, find.widgetWithText(EditorPickerField, 'Zutat'));
    await typeInPicker(tester, 'karotte');
    await tap(tester, find.text('Karottengrün'));
    await tap(tester, find.text('Übernehmen'));

    expect(rowNames(tester).last, 'Karottengrün');
    expect(row(tester, 'Karottengrün').note, 'etwas Grünes');
    // Picking an existing food creates nothing.
    expect(foods.created, isEmpty);

    await tap(tester, find.text('Speichern'));
    final saved = recipes.saves.single.draft.steps[2].ingredients.last;
    expect(saved.food, const NamedRef(id: 7, name: 'Karottengrün'));
    // The typed line no longer describes the ingredient.
    expect(saved.originalText, isNull);
  });

  testWidgets('the food picker leaves out shopping items', (tester) async {
    foods.foods.addAll(const [
      Food(id: 50, name: 'Einkaufsartikel', description: shoppingItemsMarker),
      Food(id: 51, name: 'Karottenschäler', parentId: 50),
    ]);
    await pumpTab(tester);

    await enterLine(tester, 'etwas Grünes');
    await tap(tester, find.text('etwas Grünes'));
    await tap(tester, find.widgetWithText(EditorPickerField, 'Zutat'));
    await typeInPicker(tester, 'karotte');

    expect(find.text('Karottengrün'), findsOneWidget);
    expect(find.text('Karottenschäler'), findsNothing);
  });

  testWidgets('a line left in the field is saved with the recipe', (
    tester,
  ) async {
    await pumpTab(tester);

    await tester.ensureVisible(entryField());
    await tester.enterText(entryField(), '200 g Karotten');
    await tap(tester, find.text('Speichern'));

    expect(parser.parsed, ['200 g Karotten']);
    final saved = recipes.saves.single.draft.steps[2].ingredients.last;
    expect(saved.food?.name, 'Karotte');
    expect(find.byType(RecipeScreen), findsOneWidget);
  });

  testWidgets('a line left in the field that fails stops the save', (
    tester,
  ) async {
    await pumpTab(tester);
    parser.failure = const ServerFailure(statusCode: 500);

    await tester.ensureVisible(entryField());
    await tester.enterText(entryField(), '200 g Karotten');
    await tap(tester, find.text('Speichern'));

    expect(recipes.saves, isEmpty);
    expect(find.byType(EditorScreen), findsOneWidget);
    expect(
      find.text('Nicht hinzugefügt. Der Server hat einen Fehler gemeldet.'),
      findsOneWidget,
    );
    expect(
      tester.widget<TextField>(entryField()).controller!.text,
      '200 g Karotten',
    );
  });

  testWidgets('a failed parse keeps the line and says why', (tester) async {
    await pumpTab(tester);
    parser.failure = const ServerFailure(statusCode: 500);

    await enterLine(tester, '200 g Karotten');

    expect(
      find.text('Nicht hinzugefügt. Der Server hat einen Fehler gemeldet.'),
      findsOneWidget,
    );
    expect(
      tester.widget<TextField>(entryField()).controller!.text,
      '200 g Karotten',
    );
    expect(rowNames(tester), hasLength(6));
  });

  testWidgets('edits amount and unit; creates a new unit', (tester) async {
    await pumpTab(tester);

    await tap(tester, find.text('Salz'));
    // "Ohne Menge" is on; turning it off allows an amount.
    await tap(tester, find.text('Ohne Menge'));
    final amount = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(TextField),
    );
    await tester.enterText(amount.first, 'viel');
    await tap(tester, find.text('Übernehmen'));
    expect(find.text('Eine Zahl wie 1,5 oder ½.'), findsOneWidget);

    await tester.enterText(amount.first, '1,5');
    await tap(tester, find.widgetWithText(EditorPickerField, 'Einheit'));
    await typeInPicker(tester, 'Prise');
    await tap(tester, find.text('„Prise“ anlegen'));
    expect(units.created, ['Prise']);
    await tap(tester, find.text('Übernehmen'));

    expect(row(tester, 'Salz').amount, '1½ Prise');
  });

  testWidgets('moves and deletes rows with their menu', (tester) async {
    await pumpTab(tester);

    await menu(tester, 'Olivenöl', 'Nach oben');
    expect(rowNames(tester).take(2), ['Olivenöl', 'Karotte']);

    await menu(tester, 'Olivenöl', 'Nach unten');
    expect(rowNames(tester).take(2), ['Karotte', 'Olivenöl']);

    await menu(tester, 'Karotte', 'Löschen');
    expect(rowNames(tester).first, 'Olivenöl');
    expect(rowNames(tester), hasLength(5));
  });

  testWidgets('the first row cannot move up', (tester) async {
    await pumpTab(tester);

    await tap(tester, find.byTooltip('Aktionen für Karotte'));

    final up = tester.widget<PopupMenuItem<Object?>>(
      find.ancestor(
        of: find.text('Nach oben'),
        matching: find.byWidgetPredicate((w) => w is PopupMenuItem),
      ),
    );
    expect(up.enabled, isFalse);
  });

  testWidgets('adds a section header', (tester) async {
    await pumpTab(tester);

    await tap(tester, find.text('Abschnitt hinzufügen'));
    await tester.enterText(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextField),
      ),
      'Zum Servieren',
    );
    await tester.pump();
    await tap(tester, find.text('Übernehmen'));

    expect(find.text('Zum Servieren'), findsOneWidget);
    expect(find.byTooltip('Aktionen für Zum Servieren'), findsOneWidget);
  });

  testWidgets('saves the ingredients with the recipe', (tester) async {
    await pumpTab(tester);

    await enterLine(tester, '200 g Karotten');
    await menu(tester, 'Feta', 'Löschen');
    await tap(tester, find.text('Speichern'));

    final steps = recipes.saves.single.draft.steps;
    expect(
      [for (final i in steps[2].ingredients) i.food?.name],
      ['Petersilie', 'Karotte'],
    );
    expect(steps[2].ingredients.last.amount, 200);
    expect(steps[1], RecipeDraft.fromRecipe(ofenkarotten).steps[1]);
    expect(find.byType(RecipeScreen), findsOneWidget);
  });

  testWidgets('offline, lines cannot be added', (tester) async {
    await pumpTab(tester);
    connectivity.isOnline = false;
    await tester.pumpAndSettle();

    expect(tester.widget<TextField>(entryField()).enabled, isFalse);
    expect(
      tester
          .widget<IconButton>(
            find.descendant(
              of: find.byType(IngredientEntry),
              matching: find.byType(IconButton),
            ),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('long German names fit at phone width', (tester) async {
    await pumpTab(tester, recipeId: 8);

    expect(find.text('Für den Walnusskrokant mit Ahornsirup'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('several lines in a row, without closing the keyboard', (
    tester,
  ) async {
    await pumpTab(tester);
    await tap(tester, entryField());
    final gate = parser.gate = Completer<void>();

    tester.testTextInput.enterText('200 g Karotten');
    await tester.pump();
    await tester.tap(find.byTooltip('Hinzufügen'));
    await tester.pump();
    // The next one, while the first is still being added.
    expect(tester.widget<TextField>(entryField()).controller!.text, isEmpty);
    tester.testTextInput.enterText('etwas Grünes');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
    tester.testTextInput.log.clear();
    gate.complete();
    await tester.pumpAndSettle();

    expect(parser.parsed, ['200 g Karotten', 'etwas Grünes']);
    expect(rowNames(tester).sublist(6), ['Karotte', 'etwas Grünes']);
    // iOS doesn't open the keyboard again without a tap.
    expect(tester.testTextInput.isVisible, isTrue);
    expect(
      tester.testTextInput.log.map((call) => call.method),
      isNot(
        anyOf(contains('TextInput.hide'), contains('TextInput.clearClient')),
      ),
    );
  });

  testWidgets('the add button opens the keyboard when nothing is typed', (
    tester,
  ) async {
    await pumpTab(tester);
    await tap(tester, find.text('Karotte').first);
    await tap(tester, find.text('Übernehmen'));

    await tap(tester, find.byTooltip('Hinzufügen'));

    expect(tester.testTextInput.isVisible, isTrue);
    expect(parser.parsed, isEmpty);
  });

  testWidgets('after editing a row, a tap on the field opens the keyboard', (
    tester,
  ) async {
    await pumpTab(tester);
    for (var i = 0; i < 2; i++) {
      await enterLine(tester, '200 g Karotten');
      await tap(tester, find.text('Karotte').first);
      await tap(tester, find.widgetWithText(EditorField, 'Menge'));
      await tap(tester, find.text('Übernehmen'));
      // Not on its own: a field that has the focus already gets no keyboard
      // from a tap.
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      await tap(tester, entryField());
      expect(tester.testTextInput.isVisible, isTrue);
    }
  });

  testWidgets('a line that fails while the next is typed is named', (
    tester,
  ) async {
    await pumpTab(tester);
    final gate = parser.gate = Completer<void>();
    parser.failure = const OfflineFailure();
    await tester.ensureVisible(entryField());
    await tester.enterText(entryField(), '200 g Karotten');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.enterText(entryField(), '1 EL Öl');
    gate.complete();
    await tester.pumpAndSettle();

    expect(
      find.textContaining('„200 g Karotten“ nicht hinzugefügt.'),
      findsOneWidget,
    );
    expect(tester.widget<TextField>(entryField()).controller!.text, '1 EL Öl');

    // Adding the next one doesn't hide it; it can be tried again.
    parser
      ..gate = null
      ..failure = null;
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.textContaining('„200 g Karotten“ nicht'), findsOneWidget);
    await tap(tester, find.byTooltip('„200 g Karotten“ erneut versuchen'));
    expect(find.textContaining('„200 g Karotten“ nicht'), findsNothing);
    expect(rowNames(tester), contains('Karotte'));
    expect(rowNames(tester), hasLength(8));
  });

  testWidgets('a failed line is tried again before saving, or discarded', (
    tester,
  ) async {
    await pumpTab(tester);
    final gate = parser.gate = Completer<void>();
    parser.failure = const ServerFailure(statusCode: 500);
    await tester.ensureVisible(entryField());
    await tester.enterText(entryField(), '200 g Karotten');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.enterText(entryField(), '1 EL Öl');
    gate.complete();
    await tester.pumpAndSettle();
    await tester.enterText(entryField(), '');
    await tap(tester, find.text('Speichern'));
    expect(recipes.saves, isEmpty);
    // Back in the empty field.
    expect(
      tester.widget<TextField>(entryField()).controller!.text,
      '200 g Karotten',
    );
  });

  testWidgets('a waiting line is added although the tab was left', (
    tester,
  ) async {
    await pumpTab(tester);
    final gate = parser.gate = Completer<void>();
    await tester.ensureVisible(entryField());
    for (final line in ['200 g Karotten', '1 EL Öl']) {
      await tester.enterText(entryField(), line);
      await tester.testTextInput.receiveAction(TextInputAction.done);
    }
    await tester.pump();
    await tester.ensureVisible(find.text('Schritte'));
    await tester.tap(find.text('Schritte'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(IngredientsTab), findsNothing);
    gate.complete();
    await tester.pumpAndSettle();
    expect(parser.parsed, ['200 g Karotten', '1 EL Öl']);
    await tap(tester, find.text('Zutaten'));
    expect(rowNames(tester), hasLength(8));
  });

  testWidgets('only an amount is not an ingredient', (tester) async {
    await pumpTab(tester);
    for (final amount in ['200', '1,5', '1 1/2', '½']) {
      await enterLine(tester, amount);
      expect(
        find.text('Hier fehlt die Zutat, z. B. „200 g Mehl“.'),
        findsOneWidget,
      );
      expect(tester.widget<TextField>(entryField()).controller!.text, amount);
    }
    expect(parser.parsed, isEmpty);
  });

  group('closing the entry sheet with a line typed in it', () {
    Future<void> openSheet(WidgetTester tester) async {
      await pumpTab(tester);
      showIngredientEntrySheet(
        tester.element(find.byType(IngredientsTab)),
        recipeId: 7,
        step: 0,
      ).ignore();
      await tester.pumpAndSettle();
      await tester.enterText(entryField().last, '200 g Karotten');
      await tester.pump();
    }

    testWidgets('"Fertig" adds it', (tester) async {
      await openSheet(tester);
      await tap(tester, find.text('Fertig'));

      expect(find.text('Fertig'), findsNothing);
      expect(rowNames(tester).first, 'Karotte');
      expect(rowNames(tester), hasLength(7));
    });

    testWidgets('a tap outside adds it', (tester) async {
      await openSheet(tester);
      await tester.tapAt(const Offset(195, 40));
      await tester.pumpAndSettle();

      expect(find.text('Fertig'), findsNothing);
      expect(rowNames(tester), hasLength(7));
    });

    testWidgets('it stays open if that fails, and can be closed then', (
      tester,
    ) async {
      parser.failure = const ServerFailure(statusCode: 500);
      await openSheet(tester);
      await tap(tester, find.text('Fertig'));

      expect(find.text('Fertig'), findsOneWidget);
      expect(find.textContaining('Nicht hinzugefügt.'), findsOneWidget);
      expect(
        tester.widget<TextField>(entryField().last).controller!.text,
        '200 g Karotten',
      );
      await tester.tapAt(const Offset(195, 40));
      await tester.pumpAndSettle();
      expect(find.text('Fertig'), findsNothing);
      expect(rowNames(tester), hasLength(6));
    });
  });

  testWidgets('"Fertig" twice closes only the sheet, or gives up', (
    tester,
  ) async {
    await pumpTab(tester);
    Future<void> open() async {
      showIngredientEntrySheet(
        tester.element(find.byType(IngredientsTab)),
        recipeId: 7,
        step: 0,
      ).ignore();
      await tester.pumpAndSettle();
      await tester.enterText(entryField().last, '200 g Karotten');
      await tester.pump();
    }

    await open();
    final gate = parser.gate = Completer<void>();
    await tester.tap(find.text('Fertig'));
    await tester.pump();
    await tester.tap(find.text('Fertig'));
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('Fertig'), findsNothing);
    expect(find.byType(IngredientsTab), findsOneWidget);
    expect(rowNames(tester), hasLength(7));

    await open();
    parser.failure = const ServerFailure(statusCode: 500);
    await tap(tester, find.text('Fertig'));
    expect(find.text('Fertig'), findsOneWidget);
    await tap(tester, find.text('Fertig'));
    expect(find.text('Fertig'), findsNothing);
    expect(find.byType(IngredientsTab), findsOneWidget);
  });

  testWidgets('the entry sheet adds lines to one step', (tester) async {
    await pumpTab(tester);

    showIngredientEntrySheet(
      tester.element(find.byType(IngredientsTab)),
      recipeId: 7,
      step: 0,
    ).ignore();
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Zutat hinzufügen'),
      ),
      findsOneWidget,
    );
    await tester.enterText(entryField().last, '200 g Karotten');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tap(tester, find.text('Fertig'));

    // Now three steps have ingredients; the first one comes first.
    expect(find.text('SCHRITT 1'), findsOneWidget);
    expect(rowNames(tester).first, 'Karotte');
    expect(rowNames(tester), hasLength(7));
  });

  testWidgets('an unchanged amount stays exact', (tester) async {
    recipes = FakeRecipeRepository([
      ofenkarotten.copyWith(
        steps: [
          for (final step in ofenkarotten.steps)
            step.copyWith(
              ingredients: [
                for (final i in step.ingredients)
                  i.id == 2 ? i.copyWith(amount: 1.125) : i,
              ],
            ),
        ],
      ),
    ]);
    await pumpTab(tester);
    expect(row(tester, 'Olivenöl').amount, '1,125 EL');

    await tap(tester, find.text('Olivenöl'));
    final fields = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.last, 'kaltgepresst');
    await tap(tester, find.text('Übernehmen'));
    await tap(tester, find.text('Speichern'));

    final saved = recipes.saves.single.draft.steps[1].ingredients[1];
    expect(saved.amount, 1.125);
    expect(saved.note, 'kaltgepresst');
  });

  group('goldens', skip: goldenSkip, () {
    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets('Zutaten in $name', tags: goldenTags, (tester) async {
        await pumpTab(tester, recipeId: 8, theme: theme);

        await expectLater(
          find.byType(EditorScreen),
          matchesGoldenFile('../goldens/editor_ingredients_$name.png'),
        );
      });

      testWidgets('Zutat bearbeiten in $name', tags: goldenTags, (
        tester,
      ) async {
        await pumpTab(tester, theme: theme);
        await tap(tester, find.text('Salz'));

        // The sheet is above the screen, in the app's overlay.
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../goldens/editor_ingredient_sheet_$name.png'),
        );
      });
    }
  });
}
