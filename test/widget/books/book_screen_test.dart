import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/app/router.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/design/components/buttons.dart';
import 'package:yumdoor/domain/models/recipe.dart';
import 'package:yumdoor/domain/models/recipe_book.dart';
import 'package:yumdoor/domain/models/recipe_summary.dart';
import 'package:yumdoor/domain/models/saved_filter.dart';
import 'package:yumdoor/domain/models/user_ref.dart';
import 'package:yumdoor/features/books/book_screen.dart';
import 'package:yumdoor/features/books/books_screen.dart';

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
    expect(
      find.textContaining('30 Minuten', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('von dir · geteilt mit Lena'), findsOneWidget);
    expect(find.text('3 Rezepte'), findsOneWidget);
    expect(find.textContaining('Dynamisch'), findsNothing);
    final order = [
      for (final name in ['Zucchinipfanne', 'Linsensuppe', 'Brokkoli-Nudeln'])
        tester.getTopLeft(find.text(name)).dy,
    ];
    expect(order, [...order]..sort());
  });

  testWidgets('names who shared a book', (tester) async {
    await pumpBook(tester, 3);

    expect(find.text('geteilt von Lena'), findsOneWidget);
  });

  testWidgets('a dynamic book adds what its saved search finds', (
    tester,
  ) async {
    addEntries(4, {7: 'Zucchinipfanne', 2: 'Apfelkuchen'});
    books.found[4] = [_summary(2, 'Apfelkuchen'), _summary(3, 'Bohneneintopf')];
    books.savedSearchCounts[4] = 1;

    await pumpBook(tester, 4);

    expect(find.text('Dynamisch: Neue Rezepte'), findsOneWidget);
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
