import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/app/router.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/design/design.dart';
import 'package:yumdoor/domain/models/recipe_book.dart';
import 'package:yumdoor/domain/models/recipe_summary.dart';
import 'package:yumdoor/domain/models/saved_filter.dart';
import 'package:yumdoor/domain/models/user_ref.dart';
import 'package:yumdoor/features/common/recipe_image.dart';
import 'package:yumdoor/features/home/home_screen.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/fake_book_user_repositories.dart';
import '../../fakes/fake_connectivity_service.dart';
import '../fonts.dart';
import '../golden.dart';
import '../harness.dart';

RecipeBook _book(int id, String name) => RecipeBook(
  id: id,
  name: name,
  owner: const UserRef(id: 1, name: 'Anna'),
  own: true,
);

void main() {
  setUpAll(loadBundledFonts);

  late FakeBookRepository books;

  setUp(() {
    books = FakeBookRepository([
      _book(1, 'Wochenküche'),
      _book(2, 'Backen'),
      _book(3, 'Für Gäste'),
      _book(4, 'Weihnachten'),
    ]);
    books.entries[1] = {1, 2, 3, 4, 5, 6};
    books.entries[2] = {1};
    for (var id = 1; id <= 6; id++) {
      books.summaries[id] = RecipeSummary(
        id: id,
        name: 'Rezept $id',
        // The second has no picture.
        image: id == 2 ? null : Uri.parse('https://example.test/$id.jpg'),
      );
    }
  });

  Future<GoRouter> pumpHome(
    WidgetTester tester, {
    ThemeData? theme,
    FakeConnectivityService? connectivity,
    double textScale = 1,
  }) {
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    return pumpRoutes(
      tester,
      location: '/',
      theme: theme,
      overrides: [
        ...appOverrides(
          tokenStore: loggedInTokenStore(),
          books: books,
          connectivity: connectivity,
        ),
        clockProvider.overrideWithValue(() => DateTime(2026, 11, 18, 16, 5)),
      ],
      routes: [
        tabsRoute(),
        GoRoute(
          path: '/books/:id',
          builder: (context, state) =>
              Scaffold(body: Text('book ${state.uri}')),
        ),
      ],
    );
  }

  testWidgets('shows up to three books with their number of recipes', (
    tester,
  ) async {
    await pumpHome(tester);

    expect(find.text('Eure Bücher'), findsOneWidget);
    expect(find.text('Wochenküche'), findsOneWidget);
    expect(find.text('6 Rezepte • von dir'), findsOneWidget);
    expect(find.text('1 Rezept • von dir'), findsOneWidget);
    expect(find.text('0 Rezepte • von dir'), findsOneWidget);
    expect(find.text('Weihnachten'), findsNothing);
  });

  testWidgets('shows four pictures, skipping recipes without one', (
    tester,
  ) async {
    await pumpHome(tester);

    final urls = [
      for (final image in tester.widgetList<RecipeImage>(
        find.byType(RecipeImage),
      ))
        image.url?.pathSegments.last,
    ];
    // Four of the first book, one of the second.
    expect(urls, ['1.jpg', '3.jpg', '4.jpg', '5.jpg', '1.jpg']);
  });

  testWidgets('keeps the pictures of added recipes if the search fails', (
    tester,
  ) async {
    books.list[1] = books.list[1].copyWith(
      savedSearch: const SavedFilter(id: 7, name: 'Schnell'),
    );
    books.foundFailure = const OfflineFailure();
    await pumpHome(tester);

    // Four of the first book, one of the second.
    expect(find.byType(RecipeImage), findsNWidgets(5));
  });

  testWidgets('the whole card opens the book, back returns', (tester) async {
    final router = await pumpHome(tester);
    final card = tester.getRect(
      find.ancestor(
        of: find.text('Wochenküche'),
        matching: find.byType(InkWell),
      ),
    );

    await tester.tapAt(card.topLeft + const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(find.text('book /books/1'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('"Alle ansehen" opens the books tab', (tester) async {
    final router = await pumpHome(tester);

    await tester.tap(find.text('Alle ansehen'));
    await tester.pumpAndSettle();
    expect(router.state.uri.toString(), '/books');
  });

  testWidgets('cards scroll to the edge of the screen', (tester) async {
    await pumpHome(tester);

    final row = find
        .ancestor(
          of: find.text('Wochenküche'),
          matching: find.byType(SingleChildScrollView),
        )
        .first;
    expect(tester.getRect(row).left, 0);
    expect(tester.getRect(row).right, phoneSize.width);

    await tester.drag(row, const Offset(-1000, 0));
    await tester.pumpAndSettle();
    final last = tester.getRect(
      find.ancestor(of: find.text('Für Gäste'), matching: find.byType(InkWell)),
    );
    // The page's padding after the last one.
    expect(last.right, phoneSize.width - YumdoorTokens.light.space5);
  });

  testWidgets('without books, offers to create one', (tester) async {
    books.list.clear();
    await pumpHome(tester);

    expect(find.textContaining('Noch keine Kochbücher.'), findsOneWidget);
    await tester.ensureVisible(find.text('Neues Buch'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Neues Buch'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Grillen');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    expect(books.list.single.name, 'Grillen');
    expect(find.text('Grillen'), findsOneWidget);
  });

  testWidgets('a failure shows here and can be retried', (tester) async {
    books.failure = const ServerFailure();
    await pumpHome(tester);

    expect(
      find.textContaining('Bücher konnten nicht geladen werden.'),
      findsOneWidget,
    );
    expect(find.text('Für heute ist nichts geplant.'), findsOneWidget);

    books.failure = null;
    final retry = find.descendant(
      of: find
          .ancestor(
            of: find.textContaining('Bücher konnten nicht'),
            matching: find.byType(Row),
          )
          .first,
      matching: find.byType(TextButton),
    );
    await tester.ensureVisible(retry);
    await tester.pumpAndSettle();
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(find.text('Wochenküche'), findsOneWidget);
  });

  testWidgets('fits with large text', (tester) async {
    await pumpHome(tester, textScale: 2);

    expect(find.text('Wochenküche'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a card is one button for screen readers', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpHome(tester);

    expect(
      find.semantics.byLabel(RegExp(r'^Wochenküche\n6 Rezepte • von dir$')),
      findsOne,
    );
    semantics.dispose();
  });

  group('goldens', skip: goldenSkip, () {
    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets('books in $name', tags: goldenTags, (tester) async {
        await pumpHome(tester, theme: theme);
        await expectLater(
          find.byType(HomeScreen),
          matchesGoldenFile('../goldens/home_books_$name.png'),
        );
      });
    }
  });
}
