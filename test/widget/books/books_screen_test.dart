import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/app/router.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/design/components/buttons.dart';
import 'package:yumdoor/design/design.dart';
import 'package:yumdoor/domain/models/recipe_book.dart';
import 'package:yumdoor/domain/models/saved_filter.dart';
import 'package:yumdoor/domain/models/user_ref.dart';
import 'package:yumdoor/domain/repositories/book_repository.dart';
import 'package:yumdoor/features/books/book_card.dart';
import 'package:yumdoor/features/books/books_screen.dart';
import 'package:yumdoor/features/shell/app_shell.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/fake_book_user_repositories.dart';
import '../../fakes/fake_connectivity_service.dart';
import '../fonts.dart';
import '../golden.dart';
import '../harness.dart';

const _anna = UserRef(id: 1, name: 'Anna');
const _lena = UserRef(id: 2, name: 'Lena');

List<RecipeBook> _books() => const [
  RecipeBook(id: 1, name: 'Schnell unter der Woche', owner: _anna, own: true),
  RecipeBook(id: 2, name: 'Herbstküche', owner: _anna, own: true),
  RecipeBook(
    id: 3,
    name: 'Lenas Lieblinge',
    owner: _lena,
    own: false,
    sharedWith: [_anna],
  ),
  RecipeBook(
    id: 4,
    name: 'Neu und ungekocht',
    owner: _anna,
    own: true,
    savedSearch: SavedFilter(id: 9, name: 'Neu'),
  ),
];

void main() {
  setUpAll(loadBundledFonts);

  Future<GoRouter> pumpBooks(
    WidgetTester tester,
    FakeBookRepository books, {
    ThemeData? theme,
    Size size = phoneSize,
    String location = '/books',
    FakeConnectivityService? connectivity,
  }) => pumpRoutes(
    tester,
    location: location,
    theme: theme,
    size: size,
    overrides: [
      ...appOverrides(books: books, connectivity: connectivity),
      clockProvider.overrideWithValue(() => DateTime(2026, 11, 18, 12)),
    ],
    routes: [tabsRoute()],
  );

  Finder labelled(String label) => find.byWidgetPredicate(
    (widget) => widget is Semantics && widget.properties.label == label,
  );

  FakeBookRepository repository() => FakeBookRepository(_books())
    ..entries.addAll({
      1: {1, 2, 3, 4, 5, 6, 7},
      2: {1},
      3: {1, 2},
    })
    ..savedSearchCounts[4] = 5;

  testWidgets('shows own and shared books with their counts', (tester) async {
    await pumpBooks(tester, repository());

    expect(find.text('Kochbücher'), findsOneWidget);
    expect(find.text('4 Bücher · 1 mit dir geteilt'), findsOneWidget);
    expect(find.text('Schnell unter der Woche'), findsOneWidget);
    expect(find.text('Lenas Lieblinge'), findsOneWidget);
    expect(find.text('7 Rezepte • von dir'), findsOneWidget);
    expect(find.text('1 Rezept • von dir'), findsOneWidget);
    expect(find.text('2 Rezepte • geteilt von Lena'), findsOneWidget);
    // A dynamic book counts its entries and what its saved search finds.
    expect(find.text('5 Rezepte • von dir'), findsOneWidget);
    expect(labelled('Dynamisches Buch'), findsOneWidget);
  });

  testWidgets('leaves the shared count out if nothing is shared', (
    tester,
  ) async {
    await pumpBooks(tester, FakeBookRepository([_books().first]));

    expect(find.text('1 Buch'), findsOneWidget);
  });

  testWidgets('a failing count leaves its tile without a number', (
    tester,
  ) async {
    await pumpBooks(tester, _CountFailingRepository(_books()));

    expect(find.text('Herbstküche'), findsOneWidget);
    expect(find.textContaining('Rezept'), findsNothing);
    expect(find.text('von dir'), findsWidgets);
  });

  testWidgets('explains an empty list', (tester) async {
    await pumpBooks(tester, FakeBookRepository());

    expect(find.text('Noch keine Kochbücher'), findsOneWidget);
    expect(
      find.textContaining('legst du dein erstes Kochbuch an'),
      findsOneWidget,
    );
  });

  testWidgets('shows the error and retries', (tester) async {
    final books = repository()..failure = const ServerFailure();
    await pumpBooks(tester, books);

    expect(find.text('Nochmal versuchen'), findsOneWidget);
    expect(find.text('Herbstküche'), findsNothing);

    books.failure = null;
    await tester.tap(find.text('Nochmal versuchen'));
    await tester.pumpAndSettle();

    expect(find.text('Herbstküche'), findsOneWidget);
  });

  testWidgets('explains that the server is unreachable offline', (
    tester,
  ) async {
    await pumpBooks(tester, repository()..failure = const OfflineFailure());

    expect(find.textContaining('nicht erreichbar'), findsOneWidget);
    expect(find.text('Nochmal versuchen'), findsOneWidget);
  });

  testWidgets('is the fifth tab', (tester) async {
    final router = await pumpBooks(tester, repository(), location: '/');

    await tester.tap(find.text('Bücher'));
    await tester.pumpAndSettle();

    expect(router.state.uri.toString(), '/books');
    expect(find.byType(BooksScreen), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      4,
    );
  });

  testWidgets('cards next to each other are equally tall and cut nothing off '
      'but the name', (tester) async {
    final books = FakeBookRepository([
      _books().first,
      const RecipeBook(
        id: 1,
        name: 'Donaudampfschifffahrtsgesellschaftskochbuch für Gäste',
        owner: UserRef(id: 2, name: 'Maximiliane Musterfrau-Schmidt'),
        own: false,
      ),
    ]);
    await pumpBooks(tester, books, size: const Size(320, 640));

    expect(tester.takeException(), isNull);
    final cards = find.byType(BookCard);
    expect(cards, findsNWidgets(2));
    expect(tester.getSize(cards.at(0)), tester.getSize(cards.at(1)));
    final details = tester.renderObject<RenderParagraph>(
      find.text('0 Rezepte • geteilt von Maximiliane Musterfrau-Schmidt'),
    );
    expect(details.didExceedMaxLines, isFalse);
  });

  testWidgets('nothing moves when the number of recipes arrives', (
    tester,
  ) async {
    final gate = Completer<void>();
    final books = repository()..countGate = gate.future;
    await pumpBooks(tester, books);
    final before = tester.getRect(find.byType(BookCard).last);
    expect(labelled('10 Rezepte • von dir'), findsNothing);

    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('7 Rezepte • von dir'), findsOneWidget);
    expect(tester.getRect(find.byType(BookCard).last), before);
  });

  group('offline', () {
    final cachedAt = DateTime(2026, 11, 17, 19, 30);

    PillButton newBook(WidgetTester tester) => tester.widget<PillButton>(
      find.widgetWithText(PillButton, 'Neues Buch'),
    );

    testWidgets('shows the books as last loaded and says when', (tester) async {
      await pumpBooks(
        tester,
        repository()..cachedAt = cachedAt,
        connectivity: FakeConnectivityService(isOnline: false),
      );

      expect(find.text('Offline · Stand vom 17. Nov., 19:30'), findsOneWidget);
      expect(find.text('Schnell unter der Woche'), findsOneWidget);
      expect(find.text('7 Rezepte • von dir'), findsOneWidget);
      expect(newBook(tester).onPressed, isNull);
    });

    testWidgets('loads the books from the server once back online', (
      tester,
    ) async {
      final books = repository()..cachedAt = cachedAt;
      final connectivity = FakeConnectivityService(isOnline: false);
      await pumpBooks(tester, books, connectivity: connectivity);

      books
        ..cachedAt = null
        ..list.add(
          const RecipeBook(id: 5, name: 'Grillen', owner: _anna, own: true),
        );
      connectivity.isOnline = true;
      await tester.pumpAndSettle();

      expect(find.textContaining('Offline · Stand vom'), findsNothing);
      expect(find.text('Grillen'), findsOneWidget);
      expect(newBook(tester).onPressed, isNotNull);
    });

    testWidgets('books from the cache after a timeout are read-only', (
      tester,
    ) async {
      // The request timed out: the app doesn't count as offline.
      final books = repository()..cachedAt = cachedAt;
      await pumpBooks(tester, books);

      expect(find.text('Offline · Stand vom 17. Nov., 19:30'), findsOneWidget);
      expect(newBook(tester).onPressed, isNull);

      books.cachedAt = null;
      await tester.pump(const Duration(seconds: 15));
      await tester.pumpAndSettle();
      expect(find.textContaining('Offline · Stand vom'), findsNothing);
    });
  });

  group('goldens', skip: goldenSkip, () {
    testWidgets('books offline in light', tags: goldenTags, (tester) async {
      await pumpBooks(
        tester,
        repository()..cachedAt = DateTime(2026, 11, 17, 19, 30),
        connectivity: FakeConnectivityService(isOnline: false),
      );

      await expectLater(
        find.byType(AppShell),
        matchesGoldenFile('../goldens/books_offline_light.png'),
      );
    });

    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets('books in $name', tags: goldenTags, (tester) async {
        await pumpBooks(tester, repository(), theme: theme);

        await expectLater(
          find.byType(AppShell),
          matchesGoldenFile('../goldens/books_$name.png'),
        );
      });
    }
  });
}

/// Counts fail, the list doesn't.
class _CountFailingRepository extends FakeBookRepository {
  _CountFailingRepository(super.list);

  @override
  Future<BookRecipeCount> recipeCount(RecipeBook book) async =>
      throw const ServerFailure();
}
