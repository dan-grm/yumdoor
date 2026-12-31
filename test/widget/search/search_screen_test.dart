import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/app/repository_providers.dart';
import 'package:yumdoor/app/router.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/design/components/filter_chips.dart';
import 'package:yumdoor/design/components/buttons.dart';
import 'package:yumdoor/design/components/recipe_card.dart';
import 'package:yumdoor/design/design.dart';
import 'package:yumdoor/domain/models/diet.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/models/ingredient.dart';
import 'package:yumdoor/domain/models/keyword.dart';
import 'package:yumdoor/domain/models/recipe.dart';
import 'package:yumdoor/domain/models/recipe_book.dart';
import 'package:yumdoor/domain/models/recipe_query.dart';
import 'package:yumdoor/domain/models/recipe_sort.dart';
import 'package:yumdoor/domain/models/recipe_step.dart';
import 'package:yumdoor/domain/models/saved_filter.dart';
import 'package:yumdoor/domain/models/user_ref.dart';
import 'package:yumdoor/domain/services/shopping_items.dart';
import 'package:yumdoor/features/diet/food_diets_screen.dart';
import 'package:yumdoor/features/search/filter_name_chips.dart';
import 'package:yumdoor/features/search/saved_filter_form.dart';
import 'package:yumdoor/features/search/search_location.dart';
import 'package:yumdoor/features/search/search_providers.dart';
import 'package:yumdoor/features/search/search_screen.dart';

import '../../fakes/fake_book_user_repositories.dart';
import '../../fakes/fake_connectivity_service.dart';
import '../../fakes/fake_food_keyword_repositories.dart';
import '../../fakes/fake_recipe_repository.dart';
import '../../fakes/fake_saved_filter_repository.dart';
import '../../fixtures/recipes.dart';
import '../fonts.dart';
import '../golden.dart';
import '../harness.dart';

void main() {
  late FakeRecipeRepository recipes;
  final foods = FakeFoodRepository(const [
    Food(id: 1, name: 'Karotte', pluralName: 'Karotten'),
    Food(id: 2, name: 'Olivenöl'),
    Food(id: 20, name: 'Kartoffel', pluralName: 'Kartoffeln'),
  ]);
  final keywords = FakeKeywordRepository(const [
    Keyword(id: 1, name: 'Vegetarisch'),
    Keyword(id: 2, name: 'Ofen'),
  ]);

  late FakeBookRepository books;
  late FakeUserRepository users;
  late FakeSavedFilterRepository savedFilters;

  setUpAll(loadBundledFonts);

  setUp(() {
    recipes = FakeRecipeRepository([ofenkarotten, longNames]);
    books = FakeBookRepository(const [
      RecipeBook(
        id: 4,
        name: 'Unsere Lieblingsrezepte',
        owner: UserRef(id: 2, name: 'Anna'),
        own: true,
      ),
      RecipeBook(
        id: 7,
        name: 'Backen',
        owner: UserRef(id: 2, name: 'Anna'),
        own: true,
      ),
    ]);
    users = FakeUserRepository(const [
      UserRef(id: 1, name: 'Admin'),
      UserRef(id: 2, name: 'Anna'),
    ]);
    savedFilters = FakeSavedFilterRepository();
  });

  Future<GoRouter> pumpSearch(
    WidgetTester tester, {
    String location = searchPath,
    ThemeData? theme,
    FakeKeywordRepository? keywordRepository,
    FakeConnectivityService? connectivity,
  }) => pumpRoutes(
    tester,
    location: location,
    theme: theme,
    overrides: [
      recipeRepositoryProvider.overrideWithValue(recipes),
      foodRepositoryProvider.overrideWithValue(foods),
      keywordRepositoryProvider.overrideWithValue(
        keywordRepository ?? keywords,
      ),
      bookRepositoryProvider.overrideWithValue(books),
      userRepositoryProvider.overrideWithValue(users),
      savedFilterRepositoryProvider.overrideWithValue(savedFilters),
      if (connectivity != null)
        connectivityServiceProvider.overrideWithValue(connectivity),
    ],
    routes: [
      // The real tabs, so the goldens show the bottom navigation.
      tabsRoute(),
      GoRoute(
        path: '/recipe/:id',
        builder: (context, state) => Text('recipe ${state.uri}'),
      ),
      GoRoute(
        path: foodDietsPath,
        builder: (context, state) => const Text('classify'),
      ),
    ],
  );

  String location(GoRouter router) =>
      router.routerDelegate.currentConfiguration.uri.toString();

  Finder searchField() => find.byType(TextField);

  /// The searches by name (or without text), leaving out the food and
  /// keyword searches of the universal search and those for the saved
  /// searches of books.
  List<SearchCall> nameSearches() => [
    for (final search in recipes.searches)
      if (search.query.anyFoodIds.isEmpty &&
          search.query.anyKeywordIds.isEmpty &&
          search.query.savedSearchOfBook == null)
        search,
  ];

  /// Taps a chip, scrolling the chip row to it first.
  Future<void> tapTooltip(WidgetTester tester, String tooltip) async {
    final chip = find.byTooltip(tooltip);
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
  }

  Future<void> pickFilter(
    WidgetTester tester,
    String opener,
    String pick, {
    String? type,
  }) async {
    await tapTooltip(tester, opener);
    await tester.pumpAndSettle();
    if (type != null) {
      await tester.enterText(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(TextField),
        ),
        type,
      );
      await tester.pump(searchDebounce);
      await tester.pumpAndSettle();
    }
    await tester.tap(
      find.descendant(of: find.byType(BottomSheet), matching: find.text(pick)),
    );
    await tester.pumpAndSettle();
    // The sheet for foods and keywords stays open for more.
    if (find.text('Fertig').evaluate().isNotEmpty) {
      await tester.tap(find.text('Fertig'));
      await tester.pumpAndSettle();
    }
  }

  testWidgets('lists all recipes without a query', (tester) async {
    await pumpSearch(tester);

    expect(
      find.descendant(
        of: find.byType(SearchScreen),
        matching: find.text('Suchen'),
      ),
      findsOneWidget,
    );
    expect(find.text('2 Rezepte'), findsOneWidget);
    expect(find.text('Ofenkarotten mit Feta'), findsOneWidget);
    expect(find.text('35 Min · 4,5 ￼', findRichText: true), findsOneWidget);
    expect(find.textContaining('Rote-Bete-Carpaccio'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('searches once typing pauses and keeps the text in the URL', (
    tester,
  ) async {
    final router = await pumpSearch(tester);

    await tester.enterText(searchField(), 'Ofe');
    await tester.pump(searchDebounce ~/ 2);
    await tester.enterText(searchField(), 'Ofen ');
    await tester.pump(searchDebounce ~/ 2);
    expect(recipes.searches, hasLength(1));

    await tester.pump(searchDebounce);
    await tester.pumpAndSettle();

    expect(nameSearches().map((s) => s.query.text), ['', 'Ofen']);
    expect(location(router), '/search?q=Ofen');
    expect(find.text('1 Rezept'), findsOneWidget);
    expect(find.textContaining('Rote-Bete-Carpaccio'), findsNothing);
    // The field keeps what was typed, trailing space included.
    expect(tester.widget<TextField>(searchField()).controller!.text, 'Ofen ');
  });

  testWidgets('the ingredient list has room above the keyboard', (
    tester,
  ) async {
    await pumpSearch(tester);
    await tapTooltip(tester, 'Zutat hinzufügen');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Olivenöl'));
    await tester.pumpAndSettle();
    final list = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(ListView),
    );
    addTearDown(tester.view.resetViewInsets);
    for (final (size, keyboard) in const [
      (Size(390, 844), 336.0),
      (Size(375, 667), 260.0),
      (Size(844, 390), 200.0),
    ]) {
      tester.view
        ..physicalSize = size
        ..viewInsets = FakeViewPadding(bottom: keyboard);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getSize(list).height, greaterThanOrEqualTo(48));
      expect(
        tester.getBottomLeft(list).dy,
        lessThanOrEqualTo(size.height - keyboard),
      );
      // The field stays the same one, so the keyboard stays open.
      expect(tester.testTextInput.hasAnyClients, isTrue);
    }
  });

  testWidgets('finds recipes by ingredient and keyword and says why', (
    tester,
  ) async {
    await pumpSearch(tester, location: '/search?q=Oliven%C3%B6l');

    expect(find.text('1 Rezept'), findsOneWidget);
    expect(find.text('Ofenkarotten mit Feta'), findsOneWidget);
    expect(find.text('enthält Olivenöl'), findsOneWidget);

    await tester.enterText(searchField(), 'vegetarisch');
    await tester.pump(searchDebounce);
    await tester.pumpAndSettle();

    expect(find.text('Ofenkarotten mit Feta'), findsOneWidget);
    expect(find.text('Stichwort: Vegetarisch'), findsOneWidget);
    expect(find.textContaining('enthält'), findsNothing);
  });

  testWidgets('lists food alternatives and echoes a filter once', (
    tester,
  ) async {
    recipes = FakeRecipeRepository([
      const Recipe(
        id: 40,
        name: 'Gratin',
        steps: [
          RecipeStep(
            id: 1,
            ingredients: [
              Ingredient(id: 1, food: Food(id: 1, name: 'Karotte')),
              Ingredient(id: 2, food: Food(id: 20, name: 'Kartoffel')),
            ],
          ),
        ],
      ),
    ]);

    // Server results don't say which of the matching foods a recipe has.
    await pumpSearch(tester, location: '/search?q=kar');
    expect(find.text('enthält Karotten oder Kartoffeln'), findsOneWidget);

    // The food filter is one of the matching foods: named once.
    await pumpSearch(tester, location: '/search?q=Karotte&food=1');
    expect(find.text('enthält Karotten'), findsNWidgets(2)); // chip and pill
  });

  testWidgets('a name match needs no reason', (tester) async {
    await pumpSearch(tester, location: '/search?q=Ofen');

    expect(find.text('Ofenkarotten mit Feta'), findsOneWidget);
    // It also has the keyword "Ofen", but the name says enough.
    expect(find.text('Stichwort: Ofen'), findsNothing);
  });

  testWidgets('a newer search cancels the one in flight', (tester) async {
    await pumpSearch(tester);
    recipes.gate = Completer();

    await tester.enterText(searchField(), 'Ofen');
    await tester.pump(searchDebounce);
    await tester.pump();
    await tester.enterText(searchField(), 'Rote');
    await tester.pump(searchDebounce);
    await tester.pump();

    final searches = nameSearches();
    expect(searches.map((s) => s.query.text), ['', 'Ofen', 'Rote']);
    expect(searches[1].cancel!.isCancelled, isTrue);
    expect(searches[2].cancel!.isCancelled, isFalse);

    recipes.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.textContaining('Rote-Bete-Carpaccio'), findsOneWidget);
    expect(find.text('Ofenkarotten mit Feta'), findsNothing);
  });

  testWidgets('adds a food filter from the picker', (tester) async {
    final router = await pumpSearch(tester);

    await pickFilter(tester, 'Zutat hinzufügen', 'Karotte', type: 'kar');

    expect(foods.queries.last, 'kar');
    expect(location(router), '/search?food=1');
    expect(find.text('1 Rezept'), findsOneWidget);
    // The chip, and the pill on the result that echoes it.
    expect(find.text('enthält Karotten'), findsNWidgets(2));
    expect(find.text('Ofenkarotten mit Feta'), findsOneWidget);
  });

  testWidgets('the food picker leaves out shopping items', (tester) async {
    const shoppingItems = [
      Food(id: 50, name: 'Einkaufsartikel', description: shoppingItemsMarker),
      Food(id: 51, name: 'Kartoffelsack', parentId: 50),
    ];
    foods.foods.addAll(shoppingItems);
    addTearDown(() => foods.foods.removeWhere(shoppingItems.contains));
    await pumpSearch(tester);

    await tapTooltip(tester, 'Zutat hinzufügen');
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextField),
      ),
      'kar',
    );
    await tester.pump(searchDebounce);
    await tester.pumpAndSettle();

    final sheet = find.byType(BottomSheet);
    expect(
      find.descendant(of: sheet, matching: find.text('Kartoffel')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('Kartoffelsack')),
      findsNothing,
    );
  });

  testWidgets('a second food narrows the search (AND)', (tester) async {
    final router = await pumpSearch(tester, location: '/search?food=1');

    await pickFilter(tester, 'Zutat hinzufügen', 'Kartoffel', type: 'kar');

    expect(location(router), '/search?food=1&food=20');
    expect(recipes.searches.last.query.foodIds, {1, 20});
    expect(find.text('Keine Rezepte gefunden'), findsOneWidget);
    expect(
      find.text('Probier weniger Filter oder einen anderen Suchtext.'),
      findsOneWidget,
    );
  });

  group('the food picker with more foods than one page', () {
    final many = [
      for (var i = 0; i < 130; i++)
        Food(id: 100 + i, name: 'Zutat ${'$i'.padLeft(3, '0')}'),
    ];
    final sheet = find.byType(BottomSheet);
    final list = find.descendant(of: sheet, matching: find.byType(ListView));
    Finder row(String name) =>
        find.descendant(of: list, matching: find.text(name));

    setUp(() {
      foods.foods.addAll(many);
      foods.pages.clear();
    });
    tearDown(() {
      foods.foods.removeWhere(many.contains);
      foods.failure = null;
    });

    testWidgets('all can be reached by scrolling, by name', (tester) async {
      final router = await pumpSearch(tester);
      await tapTooltip(tester, 'Zutat hinzufügen');
      await tester.pumpAndSettle();
      final names = <String>[];
      for (var i = 0; i < 80; i++) {
        for (final text in tester.widgetList<Text>(
          find.descendant(of: list, matching: find.byType(Text)),
        )) {
          if (!names.contains(text.data)) names.add(text.data!);
        }
        await tester.drag(list, const Offset(0, -200));
        await tester.pumpAndSettle();
      }

      expect(names, [
        for (final food in [
          ...foods.foods,
        ]..sort((a, b) => a.name.compareTo(b.name)))
          food.name,
      ]);
      expect(foods.pages, [1, 2, 3]);
      // Any of them filters the recipes.
      await tester.tap(row('Zutat 129'));
      await tester.pump();
      await tester.tap(find.text('Fertig'));
      await tester.pumpAndSettle();
      expect(location(router), '/search?food=229');
      expect(recipes.searches.last.query.foodIds, {229});
    });

    testWidgets('typing finds foods that are not loaded yet; chosen ones '
        'stay', (tester) async {
      final router = await pumpSearch(tester, location: '/search?food=1');
      await tapTooltip(tester, 'Zutat hinzufügen');
      await tester.pumpAndSettle();
      expect(tester.getSemantics(row('Karotte')), isSemantics(isChecked: true));
      expect(row('Zutat 129'), findsNothing);

      final field = find.descendant(
        of: sheet,
        matching: find.byType(TextField),
      );
      await tester.enterText(field, 'zutat 129');
      await tester.pump(searchDebounce);
      await tester.pumpAndSettle();
      await tester.tap(row('Zutat 129'));
      await tester.pump();
      // Both show above the list, whatever is typed.
      final chips = find.descendant(
        of: sheet,
        matching: find.byType(FoodFilterChip),
      );
      expect(chips, findsNWidgets(2));
      await tester.enterText(field, '');
      await tester.pump(searchDebounce);
      await tester.pumpAndSettle();
      expect(chips, findsNWidgets(2));

      // A tap on a chosen one takes it away again; closing the sheet any way
      // keeps the choice.
      await tester.tap(row('Karotte'));
      await tester.pump();
      expect(chips, findsOneWidget);
      await tester.tapAt(const Offset(195, 20));
      await tester.pumpAndSettle();
      expect(location(router), '/search?food=229');
    });

    testWidgets('a page that fails keeps the others and can be retried', (
      tester,
    ) async {
      await pumpSearch(tester);
      await tapTooltip(tester, 'Zutat hinzufügen');
      await tester.pumpAndSettle();
      foods.failure = const OfflineFailure();
      await tester.dragUntilVisible(
        find.descendant(of: list, matching: find.text('Nochmal versuchen')),
        list,
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: list, matching: find.byType(Text)),
        findsAtLeast(3),
      );

      foods.failure = null;
      await tester.tap(find.text('Nochmal versuchen'));
      await tester.pumpAndSettle();
      expect(find.text('Nochmal versuchen'), findsNothing);
      expect(foods.pages, [1, 2, 2]);
    });
  });

  testWidgets('adds a keyword filter', (tester) async {
    final router = await pumpSearch(tester);

    await pickFilter(tester, 'Stichwort hinzufügen', 'Vegetarisch');

    expect(location(router), '/search?keyword=1');
    // The keyword, next to the diet of the same name.
    expect(find.text('Vegetarisch'), findsNWidgets(2));
    expect(find.text('1 Rezept'), findsOneWidget);
  });

  testWidgets('tapping a chip removes its filter', (tester) async {
    final router = await pumpSearch(
      tester,
      location: '/search?food=1&keyword=1',
    );
    expect(find.text('1 Rezept'), findsOneWidget);

    await tapTooltip(tester, 'enthält Karotten entfernen');
    await tester.pumpAndSettle();
    expect(location(router), '/search?keyword=1');
    expect(find.text('enthält Karotten'), findsNothing);

    await tapTooltip(tester, 'Vegetarisch entfernen');
    await tester.pumpAndSettle();
    expect(location(router), '/search');
    expect(find.text('2 Rezepte'), findsOneWidget);
  });

  testWidgets('changes the sort order and keeps it in the URL', (tester) async {
    final router = await pumpSearch(tester);

    expect(find.text('Sortiert: nach Name'), findsOneWidget);
    await tester.tap(find.text('Sortiert: nach Name'));
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    expect(
      find.descendant(of: sheet, matching: find.text('Sortieren')),
      findsOneWidget,
    );
    // Without text there is nothing to be relevant to.
    expect(find.text('Passend zur Suche'), findsNothing);
    expect(
      find.descendant(of: sheet, matching: find.byIcon(Icons.check_rounded)),
      findsOneWidget,
    );
    await tester.tap(find.text('Beste Bewertung'));
    await tester.pumpAndSettle();

    expect(location(router), '/search?sort=rating');
    expect(recipes.searches.last.query.sort, RecipeSort.rating);
    expect(find.text('Sortiert: nach Bewertung'), findsOneWidget);

    await tester.tap(find.text('Sortiert: nach Bewertung'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Am häufigsten gekocht'));
    await tester.pumpAndSettle();
    expect(location(router), '/search?sort=most_cooked');
    expect(find.text('Sortiert: am häufigsten gekocht'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps an order chosen on purpose, also the default', (
    tester,
  ) async {
    final router = await pumpSearch(tester);

    await tester.tap(find.text('Sortiert: nach Name'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Name (A–Z)'));
    await tester.pumpAndSettle();
    expect(location(router), '/search?sort=name');

    await tester.enterText(searchField(), 'Feta');
    await tester.pump(searchDebounce);
    await tester.pumpAndSettle();
    expect(location(router), '/search?q=Feta&sort=name');
    expect(find.text('Sortiert: nach Name'), findsOneWidget);
  });

  testWidgets('offers relevance with text, the default there', (tester) async {
    final router = await pumpSearch(tester, location: '/search?q=Feta');

    await tester.tap(find.text('Sortiert: passend'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zufällig'));
    await tester.pumpAndSettle();
    expect(location(router), '/search?q=Feta&sort=random');

    await tester.tap(find.text('Sortiert: zufällig'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Passend zur Suche'));
    await tester.pumpAndSettle();
    expect(location(router), '/search?q=Feta&sort=relevance');
    expect(find.text('Sortiert: passend'), findsOneWidget);
  });

  testWidgets('adds and removes the rating filter', (tester) async {
    final router = await pumpSearch(tester);

    await tapTooltip(tester, 'Nach Bewertung filtern');
    await tester.pumpAndSettle();
    expect(
      find.text('Zählt nur deine eigenen Kochprotokolle.'),
      findsOneWidget,
    );
    await tester.tap(find.text('ab 4 Sternen'));
    await tester.pumpAndSettle();

    expect(location(router), '/search?rating=4');
    expect(recipes.searches.last.query.minRating, 4);
    expect(find.text('Von dir bewertet: ab 4 Sternen'), findsOneWidget);

    await tapTooltip(tester, 'Von dir bewertet: ab 4 Sternen entfernen');
    await tester.pumpAndSettle();
    expect(location(router), '/search');
    expect(find.text('Bewertung'), findsOneWidget);
  });

  group('quick', () {
    Recipe taking(int id, String name, int working, int waiting) => Recipe(
      id: id,
      name: name,
      workingTime: Duration(minutes: working),
      waitingTime: Duration(minutes: waiting),
    );

    setUp(() {
      recipes = FakeRecipeRepository([
        taking(1, 'Spiegelei', 10, 0),
        taking(2, 'Nudeln', 10, 20),
        taking(3, 'Auflauf', 10, 21),
        taking(4, 'Ohne Zeit', 0, 0),
      ]);
    });

    testWidgets('is the first chip and filters by total time', (tester) async {
      final router = await pumpSearch(tester);
      final chip = find.byTooltip('Schnelle Rezepte, höchstens 30 Minuten');
      expect(
        tester.getTopLeft(chip).dx,
        lessThan(tester.getTopLeft(find.byType(AddFilterChip).first).dx),
      );
      expect(tester.getSize(chip).height, greaterThanOrEqualTo(44));
      expect(tester.getSemantics(chip), isSemantics(isToggled: false));

      await tester.tap(chip);
      await tester.pumpAndSettle();

      expect(location(router), '/search?quick=1');
      expect(tester.getSemantics(chip), isSemantics(isToggled: true));
      expect(find.text('Spiegelei'), findsOneWidget);
      expect(find.text('Nudeln'), findsOneWidget);
      expect(find.text('Auflauf'), findsNothing);
      expect(find.text('Ohne Zeit'), findsNothing);
      expect(find.text('2 Rezepte'), findsOneWidget);
      // Tandoor can't store it.
      expect(find.text('Suche speichern'), findsNothing);

      await tester.tap(find.text('Nudeln'));
      await tester.pumpAndSettle();
      router.pop();
      await tester.pumpAndSettle();
      expect(tester.getSemantics(chip), isSemantics(isToggled: true));

      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(location(router), '/search');
      expect(find.text('Auflauf'), findsOneWidget);
    });

    testWidgets('offers to take it away when nothing is found', (tester) async {
      final router = await pumpSearch(
        tester,
        location: '/search?q=auflauf&quick=1',
      );
      expect(find.text('Keine schnellen Rezepte gefunden'), findsOneWidget);

      await tester.tap(find.text('Filter „Schnell“ entfernen'));
      await tester.pumpAndSettle();
      expect(location(router), '/search?q=auflauf');
      expect(find.text('Auflauf'), findsOneWidget);
    });
  });

  group('a diet', () {
    Recipe having(int id, String name, List<Diet?> diets) => Recipe(
      id: id,
      name: name,
      steps: [
        RecipeStep(
          id: id,
          ingredients: [
            for (final (i, diet) in diets.indexed)
              Ingredient(
                id: id * 10 + i,
                food: Food(id: id * 10 + i, name: 'Zutat', diet: diet),
              ),
          ],
        ),
      ],
    );

    setUp(() {
      recipes = FakeRecipeRepository([
        having(1, 'Linsensuppe', [Diet.vegan]),
        having(2, 'Käsespätzle', [Diet.vegan, Diet.vegetarian]),
        having(3, 'Gulasch', [Diet.neither, null]),
        having(4, 'Curry', [Diet.vegan, null]),
      ]);
    });

    testWidgets('shows what certainly suits and how much is unclear', (
      tester,
    ) async {
      final router = await pumpSearch(tester);

      await tapTooltip(tester, 'Nur vegane Rezepte');
      await tester.pumpAndSettle();
      expect(location(router), '/search?diet=vegan');
      expect(find.text('Linsensuppe'), findsOneWidget);
      expect(find.text('Käsespätzle'), findsNothing);
      expect(find.text('Curry'), findsNothing);
      expect(find.text('1 Rezept'), findsOneWidget);
      expect(find.textContaining('1 Rezept ist unklar'), findsOneWidget);
      // Tandoor can't store it.
      expect(find.text('Suche speichern'), findsNothing);
      expect(find.textContaining('nicht speichern'), findsOneWidget);

      // One or the other.
      await tapTooltip(tester, 'Nur vegetarische Rezepte, auch vegane');
      await tester.pumpAndSettle();
      expect(location(router), '/search?diet=vegetarian');
      expect(find.text('Linsensuppe'), findsOneWidget);
      expect(find.text('Käsespätzle'), findsOneWidget);
      expect(find.text('Gulasch'), findsNothing);

      await tapTooltip(tester, 'Nur vegetarische Rezepte, auch vegane');
      await tester.pumpAndSettle();
      expect(location(router), '/search');
      expect(find.text('Gulasch'), findsOneWidget);
      expect(find.textContaining('unklar'), findsNothing);
    });

    testWidgets('leads to the ingredients, also when nothing is found', (
      tester,
    ) async {
      await pumpSearch(tester, location: '/search?q=curry&diet=vegan');

      expect(find.text('Linsensuppe'), findsNothing);
      expect(find.textContaining('1 Rezept ist unklar'), findsOneWidget);
      await tester.tap(find.text('Einordnen'));
      await tester.pumpAndSettle();
      expect(find.text('classify'), findsOneWidget);
    });

    testWidgets('offline, goes by what is stored', (tester) async {
      recipes.fromCache = true;
      await pumpSearch(tester, location: '/search?diet=vegan');

      expect(find.text('Linsensuppe'), findsOneWidget);
      expect(find.textContaining('beim letzten Öffnen'), findsOneWidget);
      await tester.tap(find.text('Einordnen'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('classify'), findsNothing);
    });

    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets(
        'golden in $name',
        tags: goldenTags,
        skip: goldenSkip != null,
        (tester) async {
          await pumpSearch(
            tester,
            location: '/search?diet=vegan',
            theme: theme,
          );
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('../goldens/search_diet_$name.png'),
          );
        },
      );
    }
  });

  testWidgets('adds and removes the last cooked filter', (tester) async {
    final router = await pumpSearch(tester);

    await tapTooltip(tester, 'Nach letztem Kochen filtern');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nicht seit 2 Wochen'));
    await tester.pumpAndSettle();

    final day = recipes.searches.last.query.lastCookedBefore!;
    final today = DateTime.now();
    expect(
      DateTime(today.year, today.month, today.day).difference(day).inDays,
      inInclusiveRange(13, 14),
    );
    expect(location(router), startsWith('/search?cooked_before='));
    expect(find.textContaining('Von dir zuletzt gekocht bis'), findsOneWidget);

    final chip = find.textContaining('Von dir zuletzt gekocht bis');
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(location(router), '/search');
    expect(recipes.searches.last.query.lastCookedBefore, isNull);
  });

  testWidgets('adds and removes the times cooked filters', (tester) async {
    final router = await pumpSearch(tester);

    await tapTooltip(tester, 'Nach Kochhäufigkeit filtern');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nie gekocht'));
    await tester.pumpAndSettle();
    expect(location(router), '/search?never=1');
    expect(recipes.searches.last.query.neverCooked, isTrue);
    expect(find.text('Von dir nie gekocht'), findsOneWidget);

    await tapTooltip(tester, 'Von dir nie gekocht entfernen');
    await tester.pumpAndSettle();
    expect(location(router), '/search');

    await tapTooltip(tester, 'Nach Kochhäufigkeit filtern');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oft gekocht (mind. 5-mal)'));
    await tester.pumpAndSettle();
    expect(location(router), '/search?times_min=5');
    expect(recipes.searches.last.query.minTimesCooked, 5);

    await tapTooltip(tester, 'Von dir mind. 5-mal gekocht entfernen');
    await tester.pumpAndSettle();
    expect(location(router), '/search');
  });

  testWidgets('says offline results can not count how often', (tester) async {
    recipes.fromCache = true;
    await pumpSearch(tester, location: '/search?times_min=5');

    expect(
      find.textContaining('Offline lässt sich nicht zählen'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('says it can not sort by most cooked offline', (tester) async {
    recipes.fromCache = true;
    await pumpSearch(tester, location: '/search?sort=most_cooked');

    expect(find.textContaining('nicht nach „am häufigsten'), findsOneWidget);
  });

  testWidgets('the longest sort order fits with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpSearch(tester, location: '/search?sort=most_cooked');

    await tester.scrollUntilVisible(
      find.textContaining('am häufigsten'),
      100,
      scrollable: find
          .byWidgetPredicate((w) => w is Scrollable && w.axis == Axis.vertical)
          .last,
    );
    expect(find.textContaining('am häufigsten'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('adds and removes the cookable filters', (tester) async {
    final router = await pumpSearch(tester);

    await tapTooltip(tester, 'Nach Vorrat filtern');
    await tester.pumpAndSettle();
    expect(find.textContaining('in deinem Haushalt vorrätig'), findsOneWidget);
    await tester.tap(find.text('Jetzt kochbar'));
    await tester.pumpAndSettle();
    expect(location(router), '/search?missing=0');
    expect(recipes.searches.last.query.maxMissingFoods, 0);

    await tapTooltip(tester, 'Jetzt kochbar entfernen');
    await tester.pumpAndSettle();
    expect(location(router), '/search');
    expect(recipes.searches.last.query.maxMissingFoods, isNull);

    await tapTooltip(tester, 'Nach Vorrat filtern');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Höchstens 1 Zutat fehlt'));
    await tester.pumpAndSettle();
    expect(location(router), '/search?missing=1');
    expect(recipes.searches.last.query.maxMissingFoods, 1);

    await tapTooltip(tester, 'Höchstens 1 Zutat fehlt entfernen');
    await tester.pumpAndSettle();
    expect(location(router), '/search');
  });

  testWidgets('adds books, leaving out those already chosen', (tester) async {
    final router = await pumpSearch(tester);

    await pickFilter(tester, 'Nach Kochbuch filtern', 'Backen');
    expect(location(router), '/search?book=7');
    expect(nameSearches().last.query.bookIds, {7});
    expect(find.text('Buch: Backen'), findsOneWidget);

    await tapTooltip(tester, 'Nach Kochbuch filtern');
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    expect(
      find.descendant(of: sheet, matching: find.text('Backen')),
      findsNothing,
    );
    await tester.tap(
      find.descendant(
        of: sheet,
        matching: find.text('Unsere Lieblingsrezepte'),
      ),
    );
    await tester.pumpAndSettle();
    expect(location(router), '/search?book=7&book=4');
    expect(nameSearches().last.query.bookIds, {4, 7});

    await tapTooltip(tester, 'Buch: Backen entfernen');
    await tester.pumpAndSettle();
    expect(location(router), '/search?book=4');
  });

  testWidgets('the book sheet says when there are no books', (tester) async {
    books = FakeBookRepository();
    // A link with a book that isn't (any longer) the user's.
    await pumpSearch(tester, location: '/search?book=4');

    await tapTooltip(tester, 'Nach Kochbuch filtern');
    await tester.pumpAndSettle();

    expect(find.text('Du hast noch keine Kochbücher.'), findsOneWidget);
  });

  testWidgets('the book sheet offers to retry a failed load', (tester) async {
    books.failure = const OfflineFailure();
    await pumpSearch(tester);

    await tapTooltip(tester, 'Nach Kochbuch filtern');
    await tester.pumpAndSettle();
    books.failure = null;
    await tester.tap(find.text('Nochmal versuchen'));
    await tester.pumpAndSettle();

    expect(find.text('Backen'), findsOneWidget);
  });

  testWidgets('says when every book is chosen already', (tester) async {
    await pumpSearch(tester, location: '/search?book=4&book=7');

    await tapTooltip(tester, 'Nach Kochbuch filtern');
    await tester.pumpAndSettle();

    expect(
      find.text('Alle deine Bücher sind schon ausgewählt.'),
      findsOneWidget,
    );
  });

  testWidgets('names book and creator chips once back online', (tester) async {
    final connectivity = FakeConnectivityService(isOnline: false);
    books.failure = const OfflineFailure();
    users.failure = const OfflineFailure();
    await pumpSearch(
      tester,
      location: '/search?book=4&created_by=2',
      connectivity: connectivity,
    );
    expect(find.text('Unbekannter Filter'), findsNWidgets(2));

    books.failure = null;
    users.failure = null;
    connectivity.isOnline = true;
    await tester.pumpAndSettle();

    expect(find.text('Buch: Unsere Lieblingsrezepte'), findsOneWidget);
    expect(find.text('Erstellt von Anna'), findsOneWidget);
  });

  testWidgets('adds and removes the creator filter', (tester) async {
    final router = await pumpSearch(tester);

    await pickFilter(tester, 'Nach Ersteller filtern', 'Anna');
    expect(location(router), '/search?created_by=2');
    expect(recipes.searches.last.query.createdBy, 2);
    expect(find.text('Erstellt von Anna'), findsOneWidget);
    // One creator at a time.
    expect(find.byTooltip('Nach Ersteller filtern'), findsNothing);

    await tapTooltip(tester, 'Erstellt von Anna entfernen');
    await tester.pumpAndSettle();
    expect(location(router), '/search');
    expect(find.byTooltip('Nach Ersteller filtern'), findsOneWidget);
  });

  testWidgets('restores book and creator chips from the URL', (tester) async {
    await pumpSearch(
      tester,
      location: '/search?missing=1&book=4&book=99&created_by=2',
    );

    expect(find.text('Höchstens 1 Zutat fehlt'), findsOneWidget);
    expect(find.text('Buch: Unsere Lieblingsrezepte'), findsOneWidget);
    // Book 99 doesn't exist (any more), or isn't shared with the user.
    expect(find.text('Unbekannter Filter'), findsOneWidget);
    expect(find.text('Erstellt von Anna'), findsOneWidget);
    expect(nameSearches().single.query.bookIds, {4, 99});
    // Filters that are set come before the "+" chips.
    expect(
      tester.getTopLeft(find.text('Erstellt von Anna')).dx,
      lessThan(tester.getTopLeft(find.byTooltip('Zutat hinzufügen')).dx),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('explains the offline cookable and book filters', (tester) async {
    recipes.fromCache = true;
    await pumpSearch(tester, location: '/search?missing=0');
    expect(
      find.textContaining('Offline zählt der Vorrat vom letzten Öffnen'),
      findsOneWidget,
    );

    recipes = FakeRecipeRepository(const [])..fromCache = true;
    await pumpSearch(tester, location: '/search?book=4&missing=0');
    expect(
      find.textContaining('Offline zählt der Vorrat vom letzten Öffnen'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Offline ist nicht bekannt, welche Rezepte in einem Buch stehen.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('restores text and filters from the URL', (tester) async {
    await pumpSearch(tester, location: '/search?q=Ofen&keyword=1&food=99');

    expect(tester.widget<TextField>(searchField()).controller!.text, 'Ofen');
    // The keyword, next to the diet of the same name.
    expect(find.text('Vegetarisch'), findsNWidgets(2));
    // Food 99 doesn't exist (any more).
    expect(find.text('Unbekannter Filter'), findsOneWidget);
    expect(nameSearches().single.query.foodIds, {99});
  });

  testWidgets('loads more results while scrolling', (tester) async {
    recipes = FakeRecipeRepository([
      for (var i = 1; i <= searchPageSize + 5; i++)
        Recipe(id: 100 + i, name: 'Rezept $i'),
    ]);
    await pumpSearch(tester);
    expect(find.text('30 Rezepte'), findsOneWidget);
    expect(recipes.searches.map((s) => s.page), [1]);

    await tester.scrollUntilVisible(
      find.text('Rezept 30'),
      500,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();

    expect(recipes.searches.map((s) => s.page), [1, 2]);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('offers to retry a page that failed to load', (tester) async {
    recipes = FakeRecipeRepository([
      for (var i = 1; i <= searchPageSize + 5; i++)
        Recipe(id: 100 + i, name: 'Rezept $i'),
    ]);
    await pumpSearch(tester);
    recipes.failure = const OfflineFailure();

    final retry = find.text('Nochmal versuchen');
    await tester.scrollUntilVisible(
      retry,
      500,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Weitere Rezepte konnten nicht geladen werden.'),
      findsOneWidget,
    );

    recipes.failure = null;
    await tester.tap(retry);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Rezept 30'),
      500,
      scrollable: find.byType(Scrollable).last,
    );
    expect(recipes.searches.map((s) => s.page), [1, 2, 2]);
  });

  testWidgets('says so when there are no recipes at all', (tester) async {
    recipes = FakeRecipeRepository(const []);
    await pumpSearch(tester);

    expect(
      find.text('Auf deinem Tandoor-Server gibt es noch keine Rezepte.'),
      findsOneWidget,
    );
  });

  testWidgets('a failed search explains itself and can be retried', (
    tester,
  ) async {
    recipes.failure = const OfflineFailure();
    await pumpSearch(tester);

    expect(
      find.text(
        'Der Server ist gerade nicht erreichbar. Prüf deine Verbindung.',
      ),
      findsOneWidget,
    );

    recipes.failure = null;
    await tester.tap(find.text('Nochmal versuchen'));
    await tester.pumpAndSettle();
    expect(find.text('2 Rezepte'), findsOneWidget);
  });

  testWidgets('a result opens its recipe', (tester) async {
    await pumpSearch(tester, location: '/search?q=Ofen');

    await tester.tap(find.text('Ofenkarotten mit Feta'));
    await tester.pumpAndSettle();

    expect(find.text('recipe /recipe/7'), findsOneWidget);
  });

  group('saved searches', () {
    const quick = SavedFilter(
      id: 1,
      name: 'Schnell & vegetarisch',
      query: RecipeQuery(keywordIds: {1}),
    );
    const rare = SavedFilter(id: 2, name: 'Selten gekocht');
    const shared = SavedFilter(
      id: 3,
      name: 'Bens Kuchen',
      query: RecipeQuery(text: 'Kuchen'),
      own: false,
    );

    setUp(() {
      savedFilters = FakeSavedFilterRepository([quick, rare, shared]);
    });

    Finder chip(String label) => find.bySemanticsLabel(label);

    Future<void> tapChip(WidgetTester tester, String label) async {
      final finder = find.text(label).last;
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Finder inDialog(Finder finder) =>
        find.descendant(of: find.byType(AlertDialog), matching: finder);

    testWidgets('applies one as chips and clears it again', (tester) async {
      final router = await pumpSearch(tester, location: '/search?q=Feta');
      expect(chip('Schnell & vegetarisch'), findsOneWidget);

      await tapChip(tester, 'Schnell & vegetarisch');
      // Replaces the search, text included.
      expect(location(router), '/search?keyword=1');
      expect(find.text('Vegetarisch'), findsWidgets);
      expect(
        tester.getSemantics(chip('Schnell & vegetarisch')),
        isSemantics(isSelected: true),
      );

      await tapChip(tester, 'Schnell & vegetarisch');
      expect(location(router), '/search');
    });

    testWidgets('applies one the chips can\'t show as one chip', (
      tester,
    ) async {
      recipes.savedFilters = {
        2: {ofenkarotten.id},
      };
      final router = await pumpSearch(tester);

      await tapChip(tester, 'Selten gekocht');

      expect(location(router), '/search?saved=2');
      expect(find.text('Gespeichert: Selten gekocht'), findsOneWidget);
      expect(recipes.searches.last.query.savedFilter, 2);
      expect(find.text(ofenkarotten.name), findsOneWidget);
      expect(find.text(longNames.name), findsNothing);
      // It can't be saved inside another saved search.
      expect(find.byTooltip('Suche speichern'), findsNothing);

      await tapTooltip(tester, 'Gespeichert: Selten gekocht entfernen');
      await tester.pumpAndSettle();
      expect(location(router), '/search');
    });

    testWidgets('saves the current search under a name', (tester) async {
      await pumpSearch(tester, location: '/search?q=Feta&keyword=2');

      await tapTooltip(tester, 'Suche speichern');
      await tester.pumpAndSettle();
      // An empty name isn't saved.
      await tester.tap(inDialog(find.text('Speichern')));
      await tester.pumpAndSettle();
      expect(find.text('Gib einen Namen ein.'), findsOneWidget);

      await tester.enterText(
        inDialog(find.byType(TextField)),
        ' Feta im Ofen ',
      );
      await tester.tap(inDialog(find.text('Speichern')));
      await tester.pumpAndSettle();

      expect(
        savedFilters.created.single,
        const RecipeQuery(text: 'Feta', keywordIds: {2}),
      );
      expect(find.text('„Feta im Ofen“ gespeichert'), findsOneWidget);
      // The new one is listed, and is the search shown.
      expect(
        tester.getSemantics(chip('Feta im Ofen')),
        isSemantics(isSelected: true),
      );
    });

    testWidgets('turning one off keeps what was added to it', (tester) async {
      final router = await pumpSearch(
        tester,
        location: '/search?q=Reis&keyword=2&saved=2',
      );

      await tapChip(tester, 'Selten gekocht');

      expect(location(router), '/search?q=Reis&keyword=2');
    });

    testWidgets('offers no saving of a search saved already', (tester) async {
      await pumpSearch(tester, location: '/search?keyword=1');

      expect(
        tester.getSemantics(chip('Schnell & vegetarisch')),
        isSemantics(isSelected: true),
      );
      expect(find.byTooltip('Suche speichern'), findsNothing);
    });

    testWidgets('saves text typed moments ago', (tester) async {
      await pumpSearch(tester, location: '/search?keyword=2');

      await tester.enterText(searchField(), 'Feta');
      // Before the search follows the typing.
      await tapTooltip(tester, 'Suche speichern');
      await tester.pumpAndSettle();
      await tester.enterText(inDialog(find.byType(TextField)), 'Feta');
      await tester.tap(inDialog(find.text('Speichern')));
      await tester.pumpAndSettle();

      expect(
        savedFilters.created.single,
        const RecipeQuery(text: 'Feta', keywordIds: {2}),
      );
    });

    testWidgets('one that finds everything is never shown as applied', (
      tester,
    ) async {
      savedFilters = FakeSavedFilterRepository(const [
        SavedFilter(id: 5, name: 'Alles', query: RecipeQuery()),
      ]);
      await pumpSearch(tester);

      expect(
        tester.getSemantics(chip('Alles')),
        isSemantics(isSelected: false),
      );
    });

    testWidgets('offers no saving without a search', (tester) async {
      savedFilters = FakeSavedFilterRepository();
      await pumpSearch(tester);

      expect(find.byTooltip('Suche speichern'), findsNothing);
      expect(find.text('Verwalten'), findsNothing);
    });

    testWidgets('refuses a name that is taken', (tester) async {
      await pumpSearch(tester, location: '/search?q=Feta');

      await tapTooltip(tester, 'Suche speichern');
      await tester.pumpAndSettle();
      await tester.enterText(
        inDialog(find.byType(TextField)),
        'Selten gekocht',
      );
      await tester.tap(inDialog(find.text('Speichern')));
      await tester.pumpAndSettle();

      expect(
        find.text('Eine gespeicherte Suche mit diesem Namen gibt es schon.'),
        findsOneWidget,
      );
      expect(savedFilters.created, isEmpty);
    });

    testWidgets('explains a name Tandoor refused', (tester) async {
      await pumpSearch(tester, location: '/search?q=Feta');
      // A saved search the user can't see has the name.
      savedFilters.failure = const ServerFailure(statusCode: 500);

      await tapTooltip(tester, 'Suche speichern');
      await tester.pumpAndSettle();
      await tester.enterText(inDialog(find.byType(TextField)), 'Geheim');
      await tester.tap(inDialog(find.text('Speichern')));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('gibt es den Namen vielleicht schon'),
        findsOneWidget,
      );
    });

    testWidgets('says why saving failed', (tester) async {
      await pumpSearch(tester, location: '/search?q=Feta');
      savedFilters.failure = const ServerFailure(statusCode: 502);

      await tapTooltip(tester, 'Suche speichern');
      await tester.pumpAndSettle();
      await tester.enterText(inDialog(find.byType(TextField)), 'Feta');
      await tester.tap(inDialog(find.text('Speichern')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Das hat nicht geklappt.'), findsOneWidget);
    });

    group('a new one from "Verwalten"', () {
      Finder field(int index) => find
          .descendant(
            of: find.byType(SavedFilterForm),
            matching: find.byType(TextField),
          )
          .at(index);

      Future<void> open(WidgetTester tester) async {
        await tapChip(tester, 'Verwalten');
        await tester.tap(find.text('Neue Suche'));
        await tester.pumpAndSettle();
      }

      Future<void> save(WidgetTester tester) async {
        final button = find.widgetWithText(PillButton, 'Suche speichern');
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();
      }

      testWidgets('starts with the search and shows its chip', (tester) async {
        await pumpSearch(tester, location: '/search?q=Feta&keyword=2');
        await open(tester);

        expect(tester.widget<TextField>(field(1)).controller!.text, 'Feta');
        expect(find.text('1 Rezept ansehen'), findsOneWidget);
        await tester.enterText(field(0), 'Feta im Ofen');
        await save(tester);

        expect(
          savedFilters.created.single,
          const RecipeQuery(text: 'Feta', keywordIds: {2}),
        );
        expect(find.byType(BottomSheet), findsNothing);
        expect(find.text('„Feta im Ofen“ gespeichert'), findsOneWidget);
        expect(
          tester.getSemantics(chip('Feta im Ofen')),
          isSemantics(isSelected: true),
        );
      });

      testWidgets('leaves out what Tandoor can\'t store and says so', (
        tester,
      ) async {
        await pumpSearch(
          tester,
          location: '/search?quick=1&diet=vegan&keyword=2',
        );
        await open(tester);

        expect(find.textContaining('Ein Teil deiner Suche fehlt'), findsOne);
        await tester.enterText(field(0), 'Rest');
        await save(tester);
        expect(savedFilters.created.single, const RecipeQuery(keywordIds: {2}));
      });

      testWidgets('needs a new name and a criterion', (tester) async {
        await pumpSearch(tester);
        await open(tester);

        await save(tester);
        expect(find.text('Gib einen Namen ein.'), findsOneWidget);
        expect(find.textContaining('wähle einen Filter'), findsOneWidget);

        await tester.enterText(field(0), 'Selten gekocht');
        await tester.enterText(field(1), 'Feta');
        await tester.pumpAndSettle();
        expect(find.textContaining('wähle einen Filter'), findsNothing);
        await save(tester);
        expect(find.textContaining('mit diesem Namen'), findsOneWidget);
        expect(savedFilters.created, isEmpty);
      });

      testWidgets('shows the recipes, and saves their order', (tester) async {
        await pumpSearch(tester, location: '/search?q=Feta');
        await open(tester);
        await tester.tap(find.textContaining('ansehen'));
        await tester.pumpAndSettle();
        expect(find.text('Gefundene Rezepte'), findsOneWidget);
        expect(find.byType(RecipeCard), findsWidgets);
        await tester.tap(find.textContaining('Sortiert:'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Name (A–Z)'));
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        await tester.enterText(field(0), 'Feta');
        await save(tester);
        expect(
          savedFilters.created.single,
          const RecipeQuery(text: 'Feta', sort: RecipeSort.name),
        );
      });

      testWidgets('back returns to the sheet', (tester) async {
        await pumpSearch(tester);
        await open(tester);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.text('Gespeicherte Suchen'), findsOneWidget);
        expect(savedFilters.created, isEmpty);
      });

      testWidgets('keeps the input when saving fails', (tester) async {
        await pumpSearch(tester, location: '/search?q=Feta');
        await open(tester);
        await tester.enterText(field(0), 'Feta');
        savedFilters.failure = const ServerFailure(statusCode: 500);
        await save(tester);

        expect(find.textContaining('versuch einen anderen'), findsOneWidget);
        expect(tester.widget<TextField>(field(0)).controller!.text, 'Feta');
      });

      for (final (name, theme) in [
        ('light', lightTheme),
        ('dark', darkTheme),
      ]) {
        testWidgets(
          'golden $name',
          tags: goldenTags,
          skip: goldenSkip != null,
          (tester) async {
            await pumpSearch(
              tester,
              location: '/search?q=Feta&keyword=2&quick=1',
              theme: theme,
            );
            await open(tester);
            await expectLater(
              find.byType(SavedFilterForm),
              matchesGoldenFile('../goldens/search_saved_new_$name.png'),
            );
          },
        );
      }
    });

    testWidgets('renames and deletes own ones, not shared ones', (
      tester,
    ) async {
      await pumpSearch(tester);
      await tapChip(tester, 'Verwalten');

      expect(find.text('Mit dir geteilt'), findsOneWidget);
      expect(find.byTooltip('Bens Kuchen umbenennen'), findsNothing);
      expect(find.byTooltip('Bens Kuchen löschen'), findsNothing);

      await tester.tap(find.byTooltip('Selten gekocht umbenennen'));
      await tester.pumpAndSettle();
      await tester.enterText(inDialog(find.byType(TextField)), 'Kaum gekocht');
      await tester.tap(inDialog(find.text('Speichern')));
      await tester.pumpAndSettle();
      expect(savedFilters.list.map((f) => f.name), contains('Kaum gekocht'));
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Kaum gekocht'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Schnell & vegetarisch löschen'));
      await tester.pumpAndSettle();
      expect(find.text('„Schnell & vegetarisch“ löschen?'), findsOneWidget);
      await tester.tap(inDialog(find.text('Abbrechen')));
      await tester.pumpAndSettle();
      expect(savedFilters.list, hasLength(3));

      await tester.tap(find.byTooltip('Schnell & vegetarisch löschen'));
      await tester.pumpAndSettle();
      await tester.tap(inDialog(find.text('Löschen')));
      await tester.pumpAndSettle();
      expect(savedFilters.list.map((f) => f.id), isNot(contains(1)));
      expect(find.text('Schnell & vegetarisch'), findsNothing);
    });

    testWidgets('offline, applies stored ones but changes nothing', (
      tester,
    ) async {
      recipes.fromCache = true;
      final router = await pumpSearch(
        tester,
        location: '/search?q=Feta',
        connectivity: FakeConnectivityService(isOnline: false),
      );

      final save = find.byWidgetPredicate(
        (w) => w is AddFilterChip && w.label == 'Suche speichern',
      );
      expect(tester.widget<AddFilterChip>(save).onPressed, isNull);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);

      await tapChip(tester, 'Verwalten');
      final rename = tester.widget<IconButton>(
        find.ancestor(
          of: find.byIcon(Icons.edit_outlined).first,
          matching: find.byType(IconButton),
        ),
      );
      expect(rename.onPressed, isNull);
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await tester.pumpAndSettle();

      await tapChip(tester, 'Selten gekocht');
      expect(location(router), '/search?saved=2');
      expect(
        find.text(
          'Offline lässt sich diese gespeicherte Suche nicht anwenden.',
        ),
        findsOneWidget,
      );
    });
  });

  group('goldens', skip: goldenSkip, () {
    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets('food picker in $name', tags: goldenTags, (tester) async {
        await pumpSearch(tester, location: '/search?food=1', theme: theme);
        await tapTooltip(tester, 'Zutat hinzufügen');
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../goldens/search_food_picker_$name.png'),
        );
      });

      testWidgets('match reasons in $name', tags: goldenTags, (tester) async {
        const karotte = Food(id: 1, name: 'Karotte', pluralName: 'Karotten');
        Recipe withCarrots(int id, String name) => Recipe(
          id: id,
          name: name,
          workingTime: const Duration(minutes: 45),
          steps: const [
            RecipeStep(id: 1, ingredients: [Ingredient(id: 1, food: karotte)]),
          ],
        );
        recipes = FakeRecipeRepository([
          ofenkarotten,
          withCarrots(30, 'Linsen-Bolognese'),
          withCarrots(31, 'Gemüsepfanne mit Reis'),
          const Recipe(
            id: 32,
            name: 'Apfel-Möhren-Rohkost',
            keywords: [Keyword(id: 5, name: 'Karottenzeit')],
          ),
        ]);
        await pumpSearch(
          tester,
          location: '/search?q=Karotte',
          theme: theme,
          keywordRepository: FakeKeywordRepository(const [
            Keyword(id: 5, name: 'Karottenzeit'),
          ]),
        );

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../goldens/search_reasons_$name.png'),
        );
      });

      testWidgets(
        'cookable, book and creator filters in $name',
        tags: goldenTags,
        (tester) async {
          books = FakeBookRepository(const [
            RecipeBook(
              id: 4,
              name: 'Unsere Lieblingsrezepte',
              owner: UserRef(id: 2, name: 'Anna'),
              own: true,
            ),
            RecipeBook(
              id: 7,
              name: 'Backen',
              owner: UserRef(id: 2, name: 'Anna'),
              own: true,
            ),
            RecipeBook(
              id: 8,
              name: 'Schnelle Feierabendküche',
              owner: UserRef(id: 2, name: 'Anna'),
              own: true,
            ),
          ]);
          recipes.bookEntries = {4: recipes.recipes.keys.toSet()};
          await pumpSearch(
            tester,
            location: '/search?missing=1&book=4&created_by=2',
            theme: theme,
          );
          await tapTooltip(tester, 'Nach Kochbuch filtern');
          await tester.pumpAndSettle();
          // Back to the start of the chip row, where the set filters are.
          tester
              .state<ScrollableState>(
                find
                    .ancestor(
                      of: find.text('Erstellt von Anna'),
                      matching: find.byType(Scrollable),
                    )
                    .first,
              )
              .position
              .jumpTo(0);
          await tester.pumpAndSettle();

          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('../goldens/search_space_filters_$name.png'),
          );
        },
      );

      testWidgets('saved searches in $name', tags: goldenTags, (tester) async {
        savedFilters = FakeSavedFilterRepository(const [
          SavedFilter(
            id: 1,
            name: 'Schnell & vegetarisch',
            query: RecipeQuery(keywordIds: {1}),
          ),
          SavedFilter(id: 2, name: 'Selten gekocht'),
          SavedFilter(
            id: 3,
            name: 'Bens Kuchen',
            query: RecipeQuery(text: 'Kuchen'),
            own: false,
          ),
        ]);
        recipes.savedFilters = {2: recipes.recipes.keys.toSet()};
        await pumpSearch(tester, location: '/search?saved=2', theme: theme);

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../goldens/search_saved_$name.png'),
        );

        await tester.ensureVisible(find.text('Verwalten'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Verwalten'));
        await tester.pumpAndSettle();
        expect(find.text('Gespeicherte Suchen'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../goldens/search_saved_manage_$name.png'),
        );
      });

      testWidgets('sort sheet in $name', tags: goldenTags, (tester) async {
        await pumpSearch(
          tester,
          location: '/search?q=Feta&sort=last_cooked',
          theme: theme,
        );
        await tester.tap(find.text('Sortiert: zuletzt gekocht'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../goldens/search_sort_$name.png'),
        );
      });
    }
  });
}
