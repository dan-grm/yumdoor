import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/design/components/buttons.dart';
import 'package:yumdoor/design/design.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/models/recipe.dart';
import 'package:yumdoor/domain/models/recipe_draft.dart';
import 'package:yumdoor/domain/models/stored_draft.dart';
import 'package:yumdoor/domain/models/unit.dart';
import 'package:yumdoor/domain/repositories/recipe_page_reader.dart';
import 'package:yumdoor/domain/services/recipe_json_ld.dart';
import 'package:yumdoor/features/editor/editor_field.dart';
import 'package:yumdoor/features/editor/editor_screen.dart';
import 'package:yumdoor/features/editor/import_screen.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/fake_connectivity_service.dart';
import '../../fakes/fake_draft_store.dart';
import '../../fakes/fake_food_keyword_repositories.dart';
import '../../fakes/fake_recipe_page_reader.dart';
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
  late FakeRecipePageReader pages;
  late FakeConnectivityService connectivity;

  setUp(() {
    recipes = FakeRecipeRepository(const []);
    foods = FakeFoodRepository(const [Food(id: 1, name: 'Marone')]);
    drafts = FakeDraftStore();
    pages = FakeRecipePageReader();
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
      recipePages: pages,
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
      GoRoute(
        path: importUrlLocation,
        builder: (context, state) => const ImportScreen.url(),
      ),
      GoRoute(
        path: '/recipe/:id',
        builder: (context, state) =>
            Scaffold(body: Text('recipe ${state.pathParameters['id']}')),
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

  group('from a URL', () {
    const address = 'https://example.org/suppe';
    final urlField = find.descendant(
      of: find.widgetWithText(EditorField, 'URL'),
      matching: find.byType(TextField),
    );

    setUp(() {
      pages.page = RecipePage(
        recipe: const JsonLdRecipe(
          name: 'Maronensuppe',
          ingredients: ['400g Maronen', '1 Zwiebel', 'Salz'],
          steps: [(name: '', instruction: 'Kochen.')],
        ),
        image: Uri.parse('https://example.org/a.jpg'),
      );
    });

    Future<void> openUrl(WidgetTester tester, {ThemeData? theme}) async {
      await pump(tester, theme: theme);
      await tap(tester, 'search');
      await tap(tester, 'Aus URL importieren');
    }

    Future<void> start(WidgetTester tester, String url) async {
      await tester.enterText(urlField, url);
      await tester.pump();
      await tester.tap(button);
      await tester.pump();
    }

    testWidgets('fills in the editor and says what to check', (tester) async {
      await openUrl(tester);
      await start(tester, '  $address ');
      await tester.pumpAndSettle();

      expect(pages.urls, [Uri.parse(address)]);
      expect(find.byType(EditorScreen), findsOneWidget);
      expect(find.text('Maronensuppe'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('Bild 1 von 1, .*beim Speichern')),
        findsOneWidget,
      );
      expect(find.text('a.jpg'), findsOneWidget);
      // Onion and salt are new.
      expect(find.text('2 Angaben bitte prüfen'), findsOneWidget);
      await tap(tester, 'Zutaten');
      expect(find.textContaining('Neue Zutat'), findsNWidgets(2));
      expect(recipes.saves, isEmpty);
      expect(foods.created, isEmpty);

      await tester.tap(find.byTooltip('Als geprüft markieren'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Neue Zutat'), findsNothing);
      expect(find.textContaining('bitte prüfen'), findsNothing);
    });

    testWidgets('"Speichern" saves the source and the photo', (tester) async {
      await openUrl(tester);
      await start(tester, address);
      await tester.pumpAndSettle();
      await tap(tester, 'Speichern');

      expect(recipes.saves.single.draft.sourceUrl, address);
      expect(recipes.importedImages.values, [
        Uri.parse('https://example.org/a.jpg'),
      ]);
      expect(find.textContaining('recipe '), findsOneWidget);
    });

    testWidgets('a photo that cannot be loaded does not stop the import', (
      tester,
    ) async {
      recipes.importFailure = const ServerFailure();
      await openUrl(tester);
      await start(tester, address);
      await tester.pumpAndSettle();
      await tap(tester, 'Speichern');

      expect(recipes.saves, hasLength(1));
      expect(find.textContaining('Rezept gespeichert, aber'), findsOneWidget);
      await tap(tester, 'a.jpg');
      await tap(tester, 'Bild entfernen');
      await tap(tester, 'Speichern');
      expect(recipes.saves, hasLength(2));
      expect(find.textContaining('recipe '), findsOneWidget);
    });

    testWidgets('the photo can be left out', (tester) async {
      await openUrl(tester);
      await start(tester, address);
      await tester.pumpAndSettle();
      await tap(tester, 'a.jpg');
      // Only the server may load it.
      expect(find.text('Zuschneiden'), findsNothing);
      await tap(tester, 'Bild entfernen');
      expect(find.text('a.jpg'), findsNothing);
      await tap(tester, 'Speichern');
      expect(recipes.saves, hasLength(1));
      expect(recipes.importedImages, isEmpty);
    });

    for (final (url, message) in [
      ('chefkoch', 'Das ist keine Webadresse.'),
      ('https://youtu.be/abc', 'YouTube-Links'),
    ]) {
      testWidgets('$url is refused at the field', (tester) async {
        await openUrl(tester);
        await start(tester, url);
        await tester.pumpAndSettle();
        expect(find.textContaining(message), findsOneWidget);
        expect(pages.urls, isEmpty);

        await tester.tap(find.byTooltip('URL löschen'));
        await tester.pump();
        expect(find.textContaining(message), findsNothing);
        expect(tester.widget<TextField>(urlField).controller!.text, '');
      });
    }

    for (final (Exception error, message) in [
      (const RecipePageException(RecipePageProblem.unreachable), 'nicht laden'),
      (const RecipePageException(RecipePageProblem.noRecipe), 'kein Rezept'),
      (
        const RecipePageException(RecipePageProblem.serverError),
        'nicht verarbeiten',
      ),
      (const OfflineFailure(), 'Nicht importiert.'),
    ]) {
      testWidgets('$error keeps the URL, to try again', (tester) async {
        pages.error = error;
        await openUrl(tester);
        await start(tester, address);
        await tester.pumpAndSettle();
        expect(find.textContaining(message), findsOneWidget);
        expect(tester.widget<TextField>(urlField).controller!.text, address);

        pages.error = null;
        await tap(tester, 'Nochmal versuchen');
        expect(find.byType(EditorScreen), findsOneWidget);
      });
    }

    testWidgets('after an error, offers JSON-LD instead', (tester) async {
      pages.error = const RecipePageException(RecipePageProblem.noRecipe);
      await openUrl(tester);
      await start(tester, address);
      await tester.pumpAndSettle();
      await tap(tester, 'Aus JSON-LD importieren');
      expect(field, findsOneWidget);
    });

    testWidgets('can be cancelled while loading, not sent twice', (
      tester,
    ) async {
      pages.gate = Completer();
      await openUrl(tester);
      await start(tester, address);
      expect(find.textContaining('liest die Seite'), findsOneWidget);
      expect(
        tester
            .widget<PillButton>(find.widgetWithText(PillButton, 'Importiert …'))
            .onPressed,
        isNull,
      );

      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(find.textContaining('liest die Seite'), findsNothing);
      expect(find.textContaining('Nicht importiert'), findsNothing);
      expect(tester.widget<TextField>(urlField).controller!.text, address);
      pages.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(EditorScreen), findsNothing);
      expect(pages.urls, hasLength(1));
    });

    testWidgets('a recipe there already can be opened instead', (tester) async {
      recipes.recipes[4] = const Recipe(id: 4, name: 'Maronensuppe');
      await openUrl(tester);
      await start(tester, address);
      await tester.pumpAndSettle();
      expect(find.text('Rezept schon vorhanden'), findsOneWidget);
      expect(find.textContaining('liest die Seite'), findsNothing);
      expect(button, findsNothing);
      await tap(tester, 'Vorhandenes öffnen');
      expect(find.text('recipe 4'), findsOneWidget);
    });

    testWidgets('or imported anyway', (tester) async {
      recipes.recipes[4] = const Recipe(id: 4, name: 'Maronensuppe');
      await openUrl(tester);
      await start(tester, address);
      await tester.pumpAndSettle();
      await tap(tester, 'Trotzdem importieren');
      expect(find.byType(EditorScreen), findsOneWidget);
    });

    group('goldens', skip: goldenSkip, () {
      for (final (name, theme) in [
        ('light', lightTheme),
        ('dark', darkTheme),
      ]) {
        testWidgets('error in $name', tags: goldenTags, (tester) async {
          pages.error = const RecipePageException(RecipePageProblem.noRecipe);
          await openUrl(tester, theme: theme);
          await start(tester, address);
          await tester.pumpAndSettle();
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('../goldens/recipe_import_url_$name.png'),
          );
        });

        testWidgets('review in $name', tags: goldenTags, (tester) async {
          await openUrl(tester, theme: theme);
          await start(tester, address);
          await tester.pumpAndSettle();
          await tap(tester, 'Zutaten');
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('../goldens/recipe_import_review_$name.png'),
          );
        });
      }
    });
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
