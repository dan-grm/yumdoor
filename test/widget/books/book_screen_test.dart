import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/app/router.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/design/components/buttons.dart';
import 'package:yumdoor/design/theme.dart';
import 'package:yumdoor/domain/models/recipe.dart';
import 'package:yumdoor/domain/models/recipe_book.dart';
import 'package:yumdoor/domain/models/recipe_summary.dart';
import 'package:yumdoor/domain/models/saved_filter.dart';
import 'package:yumdoor/domain/models/user_ref.dart';
import 'package:yumdoor/features/books/book_screen.dart';
import 'package:yumdoor/features/books/books_screen.dart';
import 'package:yumdoor/features/search/search_providers.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/fake_book_user_repositories.dart';
import '../../fakes/fake_connectivity_service.dart';
import '../../fakes/fake_offline_cache.dart';
import '../../fakes/fake_recipe_repository.dart';
import '../fonts.dart';
import '../golden.dart';
import '../harness.dart';

const _anna = UserRef(id: 1, name: 'Anna');
const _lena = UserRef(id: 2, name: 'Lena');

const _plain = RecipeBook(
  id: 1,
  name: 'Schnell unter der Woche',
  description: 'Alles in **30 Minuten** auf dem Tisch.',
  owner: _anna,
  own: true,
  sharedWith: [_lena],
);
const _dynamic = RecipeBook(
  id: 4,
  name: 'Neu und ungekocht',
  owner: _anna,
  own: true,
  savedSearch: SavedFilter(id: 9, name: 'Neue Rezepte'),
);
const _shared = RecipeBook(
  id: 3,
  name: 'Lenas Lieblinge',
  owner: _lena,
  own: false,
  sharedWith: [_anna],
);

RecipeSummary _summary(int id, String name) =>
    RecipeSummary(id: id, name: name, workingTime: const Duration(minutes: 20));

Recipe _recipe(int id, String name) => Recipe(id: id, name: name, servings: 2);

void main() {
  setUpAll(loadBundledFonts);

  late FakeBookRepository books;
  late FakeRecipeRepository recipes;

  setUp(() {
    books = FakeBookRepository(const [_plain, _dynamic, _shared]);
    recipes = FakeRecipeRepository([
      _recipe(2, 'Apfelkuchen'),
      _recipe(3, 'Bohneneintopf'),
    ]);
  });

  void addEntries(int book, Map<int, String> named) {
    for (final MapEntry(:key, :value) in named.entries) {
      books.summaries[key] = _summary(key, value);
      (books.entries[book] ??= {}).add(key);
    }
  }

  Future<GoRouter> pumpBook(
    WidgetTester tester,
    int id, {
    ThemeData? theme,
    String? location,
    FakeConnectivityService? connectivity,
    FakeOfflineCache? offlineCache,
  }) => pumpRoutes(
    tester,
    location: location ?? bookLocation(id),
    theme: theme,
    overrides: [
      ...appOverrides(
        books: books,
        recipes: recipes,
        connectivity: connectivity,
        offlineCache: offlineCache,
      ),
      clockProvider.overrideWithValue(() => DateTime(2026, 11, 18, 12)),
    ],
    routes: [
      tabsRoute(),
      GoRoute(
        path: '/books/:id',
        builder: (context, state) =>
            BookScreen(bookId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/recipe/:id',
        builder: (context, state) =>
            Scaffold(body: Text('Rezept ${state.pathParameters['id']}')),
      ),
    ],
  );

  testWidgets('shows a plain book with its recipes in the order added', (
    tester,
  ) async {
    addEntries(1, {
      7: 'Zucchinipfanne',
      5: 'Linsensuppe',
      6: 'Brokkoli-Nudeln',
    });

    await pumpBook(tester, 1);

    expect(find.text('Schnell unter der Woche'), findsOneWidget);
    expect(find.text('3 Rezepte'), findsOneWidget);
    // Not who it is from or its description.
    expect(find.textContaining('Lena'), findsNothing);
    expect(find.textContaining('30 Minuten', findRichText: true), findsNothing);
    final order = [
      for (final name in ['Zucchinipfanne', 'Linsensuppe', 'Brokkoli-Nudeln'])
        tester.getTopLeft(find.text(name)).dy,
    ];
    expect(order, [...order]..sort());
  });

  testWidgets('a book of someone else can only be read', (tester) async {
    await pumpBook(tester, 3);

    expect(find.text('Lenas Lieblinge'), findsOneWidget);
    expect(find.byTooltip('Rezept hinzufügen'), findsNothing);
    expect(find.text('Rezept hinzufügen'), findsNothing);
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
  });

  group('search in the book', () {
    Recipe rated(int id, String name, double rating) =>
        _recipe(id, name).copyWith(rating: rating);

    setUp(() {
      addEntries(1, {7: 'Linsensuppe', 8: 'Kürbissuppe', 9: 'Brot'});
      recipes = FakeRecipeRepository([
        rated(7, 'Linsensuppe', 5),
        rated(8, 'Kürbissuppe', 2),
        rated(9, 'Brot', 5),
        rated(10, 'Nudelsuppe', 5),
      ])..bookEntries[1] = {7, 8, 9};
    });

    Future<void> search(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump(searchDebounce);
      await tester.pumpAndSettle();
    }

    testWidgets('finds only recipes of the book', (tester) async {
      await pumpBook(tester, 1);
      await search(tester, 'suppe');

      expect(find.text('2 Treffer'), findsOneWidget);
      expect(find.text('3 Rezepte'), findsOneWidget);
      expect(find.text('Linsensuppe'), findsOneWidget);
      expect(find.text('Kürbissuppe'), findsOneWidget);
      expect(find.text('Brot'), findsNothing);
      expect(find.text('Nudelsuppe'), findsNothing);

      await tester.tap(find.text('Zurücksetzen'));
      await tester.pumpAndSettle();

      expect(find.text('Brot'), findsOneWidget);
      expect(find.textContaining('Treffer'), findsNothing);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
    });

    testWidgets('filters by rating, with the text', (tester) async {
      await pumpBook(tester, 1);
      await search(tester, 'suppe');
      await tester.ensureVisible(find.text('Bewertung'));
      await tester.tap(find.text('Bewertung'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('4').last);
      await tester.pumpAndSettle();

      expect(find.text('1 Treffer'), findsOneWidget);
      expect(find.text('Linsensuppe'), findsOneWidget);
      expect(find.text('Kürbissuppe'), findsNothing);
    });

    testWidgets('offers to reset or add when nothing matches', (tester) async {
      await pumpBook(tester, 1);
      await search(tester, 'pizza');

      expect(find.text('Nichts Passendes in diesem Buch'), findsOneWidget);
      expect(find.text('Rezept hinzufügen'), findsOneWidget);

      await tester.tap(find.text('Zurücksetzen'));
      await tester.pumpAndSettle();
      expect(find.text('Brot'), findsOneWidget);
    });

    testWidgets('shows the quick recipes of the book', (tester) async {
      Recipe taking(int id, String name, int minutes) =>
          _recipe(id, name).copyWith(workingTime: Duration(minutes: minutes));
      books.found[4] = [_summary(7, 'Linsensuppe'), _summary(8, 'Kürbissuppe')];
      recipes = FakeRecipeRepository([
        taking(7, 'Linsensuppe', 30),
        taking(8, 'Kürbissuppe', 31),
        taking(10, 'Nudelsuppe', 10),
      ])..savedSearches[4] = {7, 8};
      await pumpBook(tester, 4);
      final chip = find.byTooltip('Schnelle Rezepte, höchstens 30 Minuten');
      await tester.tap(chip);
      await tester.pumpAndSettle();

      expect(find.text('1 Treffer'), findsOneWidget);
      expect(find.text('Linsensuppe'), findsOneWidget);
      expect(find.text('Kürbissuppe'), findsNothing);
      expect(find.text('Nudelsuppe'), findsNothing);

      await search(tester, 'kürbis');
      expect(find.text('Keine schnellen Rezepte gefunden'), findsOneWidget);
      await tester.tap(find.text('Filter „Schnell“ entfernen'));
      await tester.pumpAndSettle();
      expect(find.text('Kürbissuppe'), findsOneWidget);
    });

    testWidgets('removing a recipe updates what is found', (tester) async {
      await pumpBook(tester, 1);
      await search(tester, 'suppe');
      await tester.tap(find.byTooltip('Menü für Linsensuppe'));
      await tester.pumpAndSettle();
      recipes.bookEntries[1] = {8, 9};
      await tester.tap(find.text('Aus Buch entfernen'));
      await tester.pumpAndSettle();

      expect(books.entries[1], {8, 9});
      expect(find.text('1 Treffer'), findsOneWidget);
      expect(find.text('Linsensuppe'), findsNothing);
    });

    testWidgets('what only the saved search finds cannot be removed', (
      tester,
    ) async {
      books.found[4] = [_summary(7, 'Linsensuppe')];
      recipes.savedSearches[4] = {7};
      await pumpBook(tester, 4);
      await search(tester, 'suppe');

      expect(find.text('1 Treffer'), findsOneWidget);
      await tester.tap(find.byTooltip('Menü für Linsensuppe'));
      await tester.pumpAndSettle();
      expect(find.text('Aus Buch entfernen'), findsNothing);
      expect(
        find.textContaining('Nur über die gespeicherte Suche'),
        findsOneWidget,
      );
    });

    testWidgets('keeps the focus when the count arrives', (tester) async {
      final count = Completer<void>();
      books.countGate = count.future;
      await pumpBook(tester, 1);
      expect(find.text('3 Rezepte'), findsNothing);
      await tester.showKeyboard(find.byType(TextField));
      final focus = FocusManager.instance.primaryFocus;

      count.complete();
      await tester.pumpAndSettle();

      expect(find.text('3 Rezepte'), findsOneWidget);
      expect(FocusManager.instance.primaryFocus, same(focus));
    });

    testWidgets('says why it finds nothing offline', (tester) async {
      recipes.fromCache = true;
      recipes.bookEntries.clear();
      await pumpBook(tester, 1);
      await search(tester, 'suppe');

      expect(find.textContaining('Offline ist nicht bekannt'), findsOneWidget);
    });
  });

  group('add recipes', () {
    Future<void> open(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Rezept hinzufügen'));
      await tester.pumpAndSettle();
    }

    testWidgets('adds several from the sheet', (tester) async {
      addEntries(1, {2: 'Apfelkuchen'});
      recipes.bookEntries[1] = {2};
      books.summaries[3] = _summary(3, 'Bohneneintopf');
      await pumpBook(tester, 1);
      await open(tester);

      // The one in the book has a check mark.
      expect(
        tester.getSemantics(find.text('Apfelkuchen').last),
        isSemantics(isToggled: true),
      );
      expect(
        tester.getSemantics(find.text('Bohneneintopf').last),
        isSemantics(isToggled: false),
      );
      await tester.tap(find.text('Bohneneintopf').last);
      await tester.pumpAndSettle();

      expect(books.entries[1], {2, 3});
      expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(2));

      Navigator.of(tester.element(find.text('Bohneneintopf').last)).pop();
      await tester.pumpAndSettle();
      expect(find.text('Bohneneintopf'), findsOneWidget);
      expect(find.text('2 Rezepte'), findsOneWidget);
    });

    testWidgets('a tap on the check mark removes, with undo', (tester) async {
      addEntries(1, {2: 'Apfelkuchen'});
      recipes.bookEntries[1] = {2};
      await pumpBook(tester, 1);
      await open(tester);
      final name = books.list.firstWhere((b) => b.id == 1).name;
      final row = find.text('Apfelkuchen').last;

      for (var i = 0; i < 2; i++) {
        await tester.tap(row);
        await tester.pumpAndSettle();
        expect(books.entries[1], isEmpty);
        expect(find.text('Aus $name entfernt'), findsOneWidget);
        expect(tester.getSemantics(row), isSemantics(isToggled: false));
        // The recipe itself stays.
        expect(recipes.recipes, contains(2));

        if (i == 0) {
          await tester.tap(find.text('Rückgängig'));
        } else {
          await tester.tap(row);
        }
        await tester.pumpAndSettle();
        expect(books.entries[1], {2});
        expect(find.text('Aus $name entfernt'), findsNothing);
        expect(tester.getSemantics(row), isSemantics(isToggled: true));
      }
    });

    testWidgets('a failed removal keeps the check mark and says why', (
      tester,
    ) async {
      addEntries(1, {2: 'Apfelkuchen'});
      recipes.bookEntries[1] = {2};
      await pumpBook(tester, 1);
      await open(tester);
      books.failure = const ServerFailure();
      await tester.tap(find.text('Apfelkuchen').last);
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Das Buch konnte nicht geändert werden'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    });

    testWidgets('what the saved search finds is explained, not removed', (
      tester,
    ) async {
      books.found[4] = [_summary(2, 'Apfelkuchen')];
      recipes.savedSearches[4] = {2};
      await pumpBook(tester, 4);
      await open(tester);

      expect(
        find.bySemanticsLabel(RegExp('Über die gespeicherte Suche im Buch')),
        findsOneWidget,
      );
      await tester.tap(find.text('Apfelkuchen').last);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Nur über die gespeicherte Suche'),
        findsOneWidget,
      );
      expect(find.text('Rückgängig'), findsNothing);
    });

    testWidgets('adds to and removes from an open book of someone else', (
      tester,
    ) async {
      books.list[2] = _shared.copyWith(
        savedSearch: openSearch(3, _shared.name),
      );
      addEntries(3, {3: 'Bohneneintopf'});
      recipes.bookEntries[3] = {3};
      books.summaries[2] = _summary(2, 'Apfelkuchen');
      await pumpBook(tester, 3);
      await open(tester);

      // Lena added this one before.
      await tester.tap(find.text('Bohneneintopf').last);
      await tester.pumpAndSettle();
      expect(
        find.text('Nur Lena kann dieses Rezept entfernen'),
        findsOneWidget,
      );

      await tester.tap(find.text('Apfelkuchen').last);
      await tester.pumpAndSettle();
      expect(books.found[3]!.single.id, 2);

      await tester.tap(find.text('Apfelkuchen').last);
      await tester.pumpAndSettle();
      expect(books.found[3], isEmpty);
      expect(find.text('Aus Lenas Lieblinge entfernt'), findsOneWidget);
    });

    testWidgets('says when adding failed', (tester) async {
      await pumpBook(tester, 1);
      await open(tester);
      books.failure = const ServerFailure();
      await tester.tap(find.text('Bohneneintopf'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Das Buch konnte nicht geändert werden'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
    });

    testWidgets('sheet in light', tags: goldenTags, skip: goldenSkip != null, (
      tester,
    ) async {
      addEntries(1, {2: 'Apfelkuchen'});
      recipes.bookEntries[1] = {2};
      await pumpBook(tester, 1);
      await open(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../goldens/book_add_light.png'),
      );
    });
  });

  testWidgets('a dynamic book adds what its saved search finds', (
    tester,
  ) async {
    addEntries(4, {7: 'Zucchinipfanne', 2: 'Apfelkuchen'});
    books.found[4] = [_summary(2, 'Apfelkuchen'), _summary(3, 'Bohneneintopf')];
    books.savedSearchCounts[4] = 1;

    await pumpBook(tester, 4);

    expect(find.text('3 Rezepte'), findsOneWidget);
    // Added recipes first, then the others; the one found twice shows once.
    expect(find.text('Apfelkuchen'), findsOneWidget);
    final order = [
      for (final name in ['Zucchinipfanne', 'Apfelkuchen', 'Bohneneintopf'])
        tester.getTopLeft(find.text(name)).dy,
    ];
    expect(order, [...order]..sort());
  });

  testWidgets('loads more recipes while scrolling', (tester) async {
    addEntries(1, {for (var i = 1; i <= 60; i++) i: 'Rezept Nr. $i'});

    await pumpBook(tester, 1);

    expect(find.text('Rezept Nr. 60'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Rezept Nr. 60'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Rezept Nr. 60'), findsOneWidget);
  });

  testWidgets('pull to refresh loads the book again', (tester) async {
    addEntries(1, {7: 'Zucchinipfanne'});
    await pumpBook(tester, 1);
    expect(find.text('Linsensuppe'), findsNothing);

    addEntries(1, {5: 'Linsensuppe'});
    await tester.fling(
      find.byType(Scrollable).first,
      const Offset(0, 400),
      800,
    );
    await tester.pumpAndSettle();

    expect(find.text('Zucchinipfanne'), findsOneWidget);
    expect(find.text('Linsensuppe'), findsOneWidget);
  });

  testWidgets('explains an empty book', (tester) async {
    await pumpBook(tester, 1);

    expect(find.text('Noch keine Rezepte in diesem Buch'), findsOneWidget);
    expect(find.text('Rezept hinzufügen'), findsOneWidget);
  });

  testWidgets('shows the error and retries', (tester) async {
    addEntries(1, {7: 'Zucchinipfanne'});
    books.failure = const ServerFailure();

    await pumpBook(tester, 1);

    expect(find.text('Nochmal versuchen'), findsOneWidget);

    books.failure = null;
    await tester.tap(find.text('Nochmal versuchen'));
    await tester.pumpAndSettle();

    expect(find.text('Zucchinipfanne'), findsOneWidget);
  });

  testWidgets('explains that the server is unreachable offline', (
    tester,
  ) async {
    books.failure = const OfflineFailure();

    await pumpBook(tester, 1);

    expect(find.textContaining('nicht erreichbar'), findsOneWidget);
  });

  testWidgets('says so when the book does not exist', (tester) async {
    await pumpBook(tester, 99);

    expect(find.text('Dieses Buch gibt es nicht.'), findsOneWidget);
  });

  testWidgets('opens a recipe and comes back to the book', (tester) async {
    addEntries(1, {7: 'Zucchinipfanne'});
    final router = await pumpBook(tester, 1);

    await tester.tap(find.text('Zucchinipfanne'));
    await tester.pumpAndSettle();

    expect(router.state.uri.toString(), '/recipe/7');
    expect(find.text('Rezept 7'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();

    expect(router.state.uri.toString(), '/books/1');
    expect(find.text('Zucchinipfanne'), findsOneWidget);
  });

  testWidgets('a tile on the books tab opens its book', (tester) async {
    addEntries(1, {7: 'Zucchinipfanne'});
    final router = await pumpBook(tester, 1, location: '/books');
    expect(find.byType(BooksScreen), findsOneWidget);

    await tester.tap(find.text('Schnell unter der Woche'));
    await tester.pumpAndSettle();

    expect(router.state.uri.toString(), '/books/1');
    expect(find.text('Zucchinipfanne'), findsOneWidget);

    await tester.tap(find.byTooltip('Zurück'));
    await tester.pumpAndSettle();

    expect(find.byType(BooksScreen), findsOneWidget);
  });

  testWidgets('does not overflow with long German texts at 390 px', (
    tester,
  ) async {
    books = FakeBookRepository(const [
      RecipeBook(
        id: 1,
        name: 'Donaudampfschifffahrtsgesellschaftskochbuch für Gäste',
        description: 'Donaudampfschifffahrtsgesellschaftskapitänsmütze',
        owner: UserRef(id: 2, name: 'Maximiliane Musterfrau-Schmidt'),
        own: false,
        savedSearch: SavedFilter(
          id: 9,
          name: 'Donaudampfschifffahrtsgesellschaftssuche',
        ),
      ),
    ]);
    addEntries(1, {
      7: 'Rote-Bete-Carpaccio mit Meerrettich-Schmand und Walnusskrokant',
    });

    await pumpBook(tester, 1);

    expect(tester.takeException(), isNull);
  });

  group('offline', () {
    final cachedAt = DateTime(2026, 11, 17, 19, 30);

    Future<GoRouter> pumpOffline(
      WidgetTester tester,
      int id, {
      ThemeData? theme,
    }) {
      books.cachedAt = cachedAt;
      return pumpBook(
        tester,
        id,
        theme: theme,
        connectivity: FakeConnectivityService(isOnline: false),
        offlineCache: FakeOfflineCache(recipes: {7}),
      );
    }

    testWidgets('shows the book as last loaded, read-only', (tester) async {
      addEntries(1, {7: 'Zucchinipfanne', 5: 'Linsensuppe'});

      await pumpOffline(tester, 1);

      expect(find.text('Offline · Stand vom 17. Nov., 19:30'), findsOneWidget);
      expect(find.text('2 Rezepte'), findsOneWidget);
      expect(find.text('Zucchinipfanne'), findsOneWidget);
      final edit = tester.widget<RoundIconButton>(
        find.widgetWithIcon(RoundIconButton, Icons.edit_outlined),
      );
      expect(edit.onPressed, isNull);
      final menus = tester.widgetList<PopupMenuButton<Object?>>(
        find.byWidgetPredicate((widget) => widget is PopupMenuButton),
      );
      expect(menus, hasLength(2));
      expect(menus.every((menu) => !menu.enabled), isTrue);
    });

    testWidgets('opens the recipes stored for offline use', (tester) async {
      addEntries(1, {7: 'Zucchinipfanne'});
      final router = await pumpOffline(tester, 1);

      await tester.tap(find.text('Zucchinipfanne'));
      await tester.pumpAndSettle();

      expect(router.state.uri.toString(), '/recipe/7');
    });

    testWidgets('says which recipes are not stored', (tester) async {
      addEntries(1, {7: 'Zucchinipfanne', 5: 'Linsensuppe'});
      final router = await pumpOffline(tester, 1);

      expect(find.text('Nicht offline gespeichert'), findsOneWidget);
      await tester.tap(find.text('Linsensuppe'));
      await tester.pumpAndSettle();

      expect(router.state.uri.toString(), '/books/1');
      expect(
        find.text(
          'Dieses Rezept ist nicht offline gespeichert. Sobald du wieder '
          'verbunden bist, kannst du es öffnen.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a dynamic book shows what its saved search found', (
      tester,
    ) async {
      addEntries(4, {7: 'Zucchinipfanne'});
      books.found[4] = [_summary(2, 'Apfelkuchen')];

      await pumpOffline(tester, 4);

      expect(find.text('Zucchinipfanne'), findsOneWidget);
      expect(find.text('Apfelkuchen'), findsOneWidget);
    });

    testWidgets('a book not stored says the server is unreachable', (
      tester,
    ) async {
      await pumpOffline(tester, 99);

      expect(find.textContaining('nicht erreichbar'), findsOneWidget);
      expect(find.text('Dieses Buch gibt es nicht.'), findsNothing);
    });

    testWidgets('shows the stored part of a dynamic book', (tester) async {
      // What its saved search finds was never stored.
      addEntries(4, {7: 'Zucchinipfanne'});
      books.foundFailure = const OfflineFailure();

      await pumpOffline(tester, 4);

      expect(find.text('Zucchinipfanne'), findsOneWidget);
      expect(find.text('Nochmal versuchen'), findsOneWidget);
    });

    testWidgets('loads the book from the server once back online', (
      tester,
    ) async {
      addEntries(1, {7: 'Zucchinipfanne'});
      final connectivity = FakeConnectivityService(isOnline: false);
      books.cachedAt = cachedAt;
      await pumpBook(tester, 1, connectivity: connectivity);

      books.cachedAt = null;
      addEntries(1, {5: 'Linsensuppe'});
      connectivity.isOnline = true;
      await tester.pumpAndSettle();

      expect(find.textContaining('Offline · Stand vom'), findsNothing);
      expect(find.text('Linsensuppe'), findsOneWidget);
      expect(find.text('Nicht offline gespeichert'), findsNothing);
    });

    testWidgets('a book never opened says the server is unreachable', (
      tester,
    ) async {
      books.failure = const OfflineFailure();

      await pumpBook(
        tester,
        1,
        connectivity: FakeConnectivityService(isOnline: false),
      );

      expect(find.textContaining('nicht erreichbar'), findsOneWidget);
    });
  });

  group('goldens', skip: goldenSkip, () {
    testWidgets('book offline in light', tags: goldenTags, (tester) async {
      addEntries(1, {7: 'Zucchinipfanne', 5: 'Linsensuppe'});
      books.cachedAt = DateTime(2026, 11, 17, 19, 30);

      await pumpBook(
        tester,
        1,
        connectivity: FakeConnectivityService(isOnline: false),
        offlineCache: FakeOfflineCache(recipes: {7}),
      );

      await expectLater(
        find.byType(BookScreen),
        matchesGoldenFile('../goldens/book_offline_light.png'),
      );
    });

    testWidgets('dynamic book in light', tags: goldenTags, (tester) async {
      addEntries(4, {7: 'Zucchinipfanne', 2: 'Apfelkuchen'});
      books.found[4] = [
        _summary(2, 'Apfelkuchen'),
        const RecipeSummary(id: 3, name: 'Bohneneintopf'),
      ];
      books.savedSearchCounts[4] = 1;

      await pumpBook(tester, 4);

      await expectLater(
        find.byType(BookScreen),
        matchesGoldenFile('../goldens/book_dynamic_light.png'),
      );
    });

    testWidgets('search in a book in dark', tags: goldenTags, (tester) async {
      addEntries(1, {2: 'Apfelkuchen', 3: 'Bohneneintopf'});
      recipes.bookEntries[1] = {2, 3};
      await pumpBook(tester, 1, theme: darkTheme);
      await tester.enterText(find.byType(TextField), 'eintopf');
      await tester.pump(searchDebounce);
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(BookScreen),
        matchesGoldenFile('../goldens/book_search_dark.png'),
      );
    });

    testWidgets('plain book in light', tags: goldenTags, (tester) async {
      addEntries(1, {7: 'Zucchinipfanne', 5: 'Linsensuppe'});

      await pumpBook(tester, 1);

      await expectLater(
        find.byType(BookScreen),
        matchesGoldenFile('../goldens/book_plain_light.png'),
      );
    });
  });
}
