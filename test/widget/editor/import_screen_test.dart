import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/design/components/buttons.dart';
import 'package:yumdoor/design/design.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/models/recipe_draft.dart';
import 'package:yumdoor/domain/models/stored_draft.dart';
import 'package:yumdoor/domain/models/unit.dart';
import 'package:yumdoor/features/editor/editor_field.dart';
import 'package:yumdoor/features/editor/editor_screen.dart';
import 'package:yumdoor/features/editor/import_screen.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/fake_connectivity_service.dart';
import '../../fakes/fake_draft_store.dart';
import '../../fakes/fake_food_keyword_repositories.dart';
import '../../fakes/fake_recipe_repository.dart';
import '../fonts.dart';
import '../golden.dart';
import '../harness.dart';

final _soup = jsonEncode({
  '@graph': [
    {
      '@type': 'Recipe',
      'name': 'Maronensuppe',
      'recipeYield': '4 Portionen',
      'prepTime': 'PT15M',
      'recipeIngredient': ['400g geschälte und gegarte Maronen', 'Salz'],
      'recipeInstructions': ['Kochen.', 'Pürieren.'],
    },
  ],
});

void main() {
  setUpAll(loadBundledFonts);

  late FakeRecipeRepository recipes;
  late FakeFoodRepository foods;
  late FakeDraftStore drafts;
  late FakeConnectivityService connectivity;

  setUp(() {
    recipes = FakeRecipeRepository(const []);
    foods = FakeFoodRepository(const [Food(id: 1, name: 'Marone')]);
    drafts = FakeDraftStore();
    connectivity = FakeConnectivityService();
  });

  Future<GoRouter> pump(WidgetTester tester, {ThemeData? theme}) => pumpRoutes(
    tester,
    location: '/search',
    theme: theme,
    overrides: appOverrides(
      recipes: recipes,
      foods: foods,
      units: FakeUnitRepository(const [Unit(id: 5, name: 'g')]),
      drafts: drafts,
      connectivity: connectivity,
    ),
    routes: [
      GoRoute(
        path: '/search',
        builder: (context, state) => Scaffold(
          body: TextButton(
            onPressed: () => addRecipe(context),
            child: const Text('search'),
          ),
        ),
      ),
      GoRoute(
        path: newRecipeLocation,
        builder: (context, state) => const EditorScreen(),
        onExit: confirmEditorExit,
      ),
      GoRoute(
        path: importRecipeLocation,
        builder: (context, state) => const ImportScreen(),
      ),
    ],
  );

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  final field = find.descendant(
    of: find.widgetWithText(EditorField, 'JSON-LD'),
    matching: find.byType(TextField),
  );
  final button = find.widgetWithText(PillButton, 'Importieren');

  Future<void> openImport(WidgetTester tester, {ThemeData? theme}) async {
    await pump(tester, theme: theme);
    await tap(tester, 'search');
    await tap(tester, 'Aus JSON-LD importieren');
  }

  Future<void> import(WidgetTester tester, String text) async {
    await tester.enterText(field, text);
    await tester.pump();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  String pasted(WidgetTester tester) =>
      tester.widget<TextField>(field).controller!.text;

  testWidgets('a new recipe can still be written by hand', (tester) async {
    await pump(tester);
    await tap(tester, 'search');
    await tap(tester, 'Neu erstellen');
    expect(find.byType(EditorScreen), findsOneWidget);
  });

  testWidgets('fills in the editor, saving nothing', (tester) async {
    await openImport(tester);
    await import(tester, _soup);

    expect(find.byType(EditorScreen), findsOneWidget);
    expect(find.text('Maronensuppe'), findsOneWidget);
    await tap(tester, 'Zutaten');
    expect(find.text('Marone'), findsOneWidget);
    expect(find.textContaining('geschälte und gegarte'), findsOneWidget);
    expect(recipes.saves, isEmpty);
    expect(foods.created, isEmpty);

    // Kept like a draft written by hand.
    await tester.pump(const Duration(seconds: 2));
    expect(drafts.drafts[null]!.draft.name, 'Maronensuppe');

    // Leaving asks, and leads back to where it started.
    await tap(tester, 'Abbrechen');
    expect(find.text('Änderungen verwerfen?'), findsOneWidget);
    await tap(tester, 'Verwerfen');
    expect(find.text('search'), findsOneWidget);
    expect(drafts.drafts, isEmpty);
  });

  testWidgets('"Speichern" creates the recipe', (tester) async {
    await openImport(tester);
    await import(tester, _soup);
    await tester.tap(find.text('Speichern'));
    await tester.pump();
    final draft = recipes.saves.single.draft;
    expect(draft.name, 'Maronensuppe');
    expect(
      draft.steps.first.ingredients.first.food,
      const NamedRef(id: 1, name: 'Marone'),
    );
  });

  for (final (text, message) in [
    ('{"@type": "Recipe"', 'kein gültiges JSON'),
    ('{"@type": "WebPage"}', 'steckt kein Rezept'),
  ]) {
    testWidgets('$text is kept, with why', (tester) async {
      await openImport(tester);
      await import(tester, text);
      expect(find.textContaining(message), findsOneWidget);
      expect(pasted(tester), text);

      await import(tester, _soup);
      expect(find.byType(EditorScreen), findsOneWidget);
    });
  }

  testWidgets('a failed request keeps the text', (tester) async {
    foods.failure = const OfflineFailure();
    await openImport(tester);
    await import(tester, _soup);
    expect(find.textContaining('Nicht importiert.'), findsOneWidget);
    expect(pasted(tester), _soup);
  });

  testWidgets('needs a text, and the server', (tester) async {
    await openImport(tester);
    expect(tester.widget<PillButton>(button).onPressed, isNull);
    await tester.enterText(field, _soup);
    await tester.pump();
    expect(tester.widget<PillButton>(button).onPressed, isNotNull);
    connectivity.isOnline = false;
    await tester.pumpAndSettle();
    expect(tester.widget<PillButton>(button).onPressed, isNull);
  });

  testWidgets('asks before it replaces an unsaved draft', (tester) async {
    drafts.drafts[null] = StoredDraft(
      draft: const RecipeDraft(name: 'Omas Kuchen'),
      savedAt: DateTime(2026, 12, 20),
    );
    await openImport(tester);
    await import(tester, _soup);
    expect(find.text('Entwurf ersetzen?'), findsOneWidget);
    await tap(tester, 'Abbrechen');
    expect(pasted(tester), _soup);
    expect(drafts.drafts[null]!.draft.name, 'Omas Kuchen');

    await tester.tap(button);
    await tester.pumpAndSettle();
    await tap(tester, 'Ersetzen');
    // Not offered again.
    expect(find.text('Maronensuppe'), findsOneWidget);
    expect(find.text('Entwurf wiederherstellen'), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    expect(drafts.drafts[null]!.draft.name, 'Maronensuppe');
  });

  group('goldens', skip: goldenSkip, () {
    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets('import in $name', tags: goldenTags, (tester) async {
        await openImport(tester, theme: theme);
        await import(tester, '{"@type": "WebPage"}');
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../goldens/recipe_import_$name.png'),
        );
      });
    }

    testWidgets('choice', tags: goldenTags, (tester) async {
      await pump(tester, theme: lightTheme);
      await tap(tester, 'search');
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../goldens/recipe_add_light.png'),
      );
    });
  });
}
