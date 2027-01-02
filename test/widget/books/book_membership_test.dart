import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:yumdoor/app/router.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/design/components/buttons.dart';
import 'package:yumdoor/domain/models/recipe.dart';
import 'package:yumdoor/domain/models/recipe_book.dart';
import 'package:yumdoor/domain/models/recipe_summary.dart';
import 'package:yumdoor/domain/models/saved_filter.dart';
import 'package:yumdoor/domain/models/user_ref.dart';
import 'package:yumdoor/design/design.dart';
import 'package:yumdoor/features/books/book_screen.dart';
import 'package:yumdoor/features/books/book_sheet.dart';
import 'package:yumdoor/features/recipe/recipe_books_section.dart';
import 'package:yumdoor/features/recipe/recipe_screen.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/fake_book_user_repositories.dart';
import '../../fakes/fake_connectivity_service.dart';
import '../../fakes/fake_recipe_repository.dart';
import '../../fixtures/recipes.dart';
import '../fonts.dart';
import '../golden.dart';
import '../harness.dart';

const _anna = UserRef(id: 1, name: 'Anna');
const _lena = UserRef(id: 2, name: 'Lena');

const _mine = RecipeBook(id: 1, name: 'Schnell', owner: _anna, own: true);
const _other = RecipeBook(id: 2, name: 'Sonntag', owner: _anna, own: true);
const _shared = RecipeBook(
  id: 3,
  name: 'Lenas Lieblinge',
  owner: _lena,
  own: false,
  sharedWith: [_anna],
);
const _dynamic = RecipeBook(
  id: 4,
  name: 'Neu und ungekocht',
  owner: _anna,
  own: true,
  savedSearch: SavedFilter(id: 9, name: 'Neue Rezepte'),
);

RecipeSummary _summary(int id, String name) =>
    RecipeSummary(id: id, name: name, workingTime: const Duration(minutes: 20));

void main() {
  setUpAll(loadBundledFonts);

  late FakeBookRepository books;
  late FakeRecipeRepository recipes;
  late FakeConnectivityService connectivity;
  final carrots = ofenkarotten.id;

  setUp(() {
    books = FakeBookRepository(const [_mine, _other, _shared, _dynamic]);
    recipes = FakeRecipeRepository([
      ofenkarotten,
      const Recipe(id: 2, name: 'Apfelkuchen', servings: 2),
    ]);
    connectivity = FakeConnectivityService();
  });

  void addEntry(int book, int id, String name) {
    books.summaries[id] = _summary(id, name);
    (books.entries[book] ??= {}).add(id);
  }

  Future<void> pumpRecipe(WidgetTester tester, {ThemeData? theme}) =>
      pumpRoutes(
        tester,
        theme: theme,
        location: recipeLocation(carrots),
        overrides: appOverrides(
          books: books,
          recipes: recipes,
          connectivity: connectivity,
        ),
        routes: [
          GoRoute(
            path: '/recipe/:id',
            builder: (context, state) =>
                RecipeScreen(recipeId: int.parse(state.pathParameters['id']!)),
          ),
          GoRoute(
            path: '/books/:id',
            builder: (context, state) => Scaffold(
              body: TextButton(
                onPressed: () => context.pop(),
                child: Text('book ${state.pathParameters['id']}'),
              ),
            ),
          ),
        ],
      );

  final bookButton = find.byWidgetPredicate(
    (widget) =>
        widget is PillButton &&
        (widget.label == 'Zu Buch hinzufügen' ||
            widget.label.startsWith('In ')),
  );

  Future<void> openSheet(WidgetTester tester, {ThemeData? theme}) async {
    await pumpRecipe(tester, theme: theme);
    final button = bookButton;
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  Finder box(String book) => find.widgetWithText(CheckboxListTile, book);

  bool checked(WidgetTester tester, String book) =>
      tester.widget<CheckboxListTile>(box(book)).value!;

  group('the books on the recipe screen', () {
    Finder row(String name) => find.descendant(
      of: find.byType(RecipeBooksSection),
      matching: find.text(name),
    );

    testWidgets('in no book, there is only the button', (tester) async {
      await pumpRecipe(tester);

      expect(find.text('Zu Buch hinzufügen'), findsOneWidget);
      expect(find.text('In Büchern'), findsNothing);
    });

    testWidgets('the button counts them and the section opens them', (
      tester,
    ) async {
      addEntry(2, carrots, 'Ofenkarotten mit Feta');
      addEntry(3, carrots, 'Ofenkarotten mit Feta');
      await pumpRecipe(tester);

      expect(find.text('In 2 Büchern'), findsOneWidget);
      expect(find.text('Zu Buch hinzufügen'), findsNothing);
      expect(row('Sonntag'), findsOneWidget);
      expect(row('Lenas Lieblinge'), findsOneWidget);
      // Only the shared one says whose it is.
      expect(find.text('von Lena'), findsOneWidget);
      expect(find.textContaining('von Anna'), findsNothing);

      await tester.ensureVisible(row('Lenas Lieblinge'));
      await tester.pumpAndSettle();
      final before = tester.getTopLeft(row('Lenas Lieblinge'));
      await tester.tap(row('Lenas Lieblinge'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('book 3'));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(row('Lenas Lieblinge')), before);
    });

    testWidgets('both follow what the sheet changes', (tester) async {
      await openSheet(tester);
      await tester.tap(box('Schnell'));
      await tester.pumpAndSettle();
      expect(find.text('In 1 Buch'), findsOneWidget);
      expect(row('Schnell'), findsOneWidget);

      await tester.tap(box('Schnell'));
      await tester.pumpAndSettle();
      expect(find.text('In 1 Buch'), findsNothing);
      expect(row('Schnell'), findsNothing);
    });

    testWidgets('if they can\'t be loaded, the recipe shows without them', (
      tester,
    ) async {
      addEntry(2, carrots, 'Ofenkarotten mit Feta');
      books.failure = const ServerFailure();
      await pumpRecipe(tester);

      expect(find.text('Zu Buch hinzufügen'), findsOneWidget);
      expect(find.text('In Büchern'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('offline they show as last read', (tester) async {
      addEntry(2, carrots, 'Ofenkarotten mit Feta');
      books.cachedAt = DateTime(2026, 11, 17, 9, 30);
      connectivity.isOnline = false;
      await pumpRecipe(tester);

      expect(find.text('In 1 Buch'), findsOneWidget);
      expect(row('Sonntag'), findsOneWidget);
    });
  });

  group('sheet on the recipe screen', () {
    testWidgets('adds the recipe to a book right away', (tester) async {
      await openSheet(tester);
      expect(checked(tester, 'Schnell'), isFalse);

      await tester.tap(box('Schnell'));
      await tester.pumpAndSettle();

      expect(checked(tester, 'Schnell'), isTrue);
      expect(books.entries[1], {carrots});
    });

    testWidgets('shows where the recipe is and removes it', (tester) async {
      addEntry(2, carrots, 'Ofenkarotten mit Feta');
      await openSheet(tester);
      expect(checked(tester, 'Sonntag'), isTrue);
      expect(checked(tester, 'Schnell'), isFalse);

      await tester.tap(box('Sonntag'));
      await tester.pumpAndSettle();

      expect(checked(tester, 'Sonntag'), isFalse);
      expect(books.entries[2], isEmpty);
    });

    testWidgets("a book of someone else can't be changed", (tester) async {
      await openSheet(tester);
      expect(
        tester.widget<CheckboxListTile>(box('Lenas Lieblinge')).onChanged,
        isNull,
      );
      expect(
        find.text('Nur Lena kann die Rezepte in diesem Buch ändern.'),
        findsOneWidget,
      );
      await tester.tap(box('Lenas Lieblinge'));
      await tester.pumpAndSettle();

      expect(books.entries[3] ?? const <int>{}, isEmpty);
    });

    testWidgets('an open book of someone else can be changed', (tester) async {
      books.list[2] = _shared.copyWith(
        savedSearch: openSearch(3, _shared.name),
      );
      books.summaries[carrots] = _summary(carrots, 'Ofenkarotten');
      await openSheet(tester);
      expect(
        find.descendant(
          of: box('Lenas Lieblinge'),
          matching: find.text('von Lena'),
        ),
        findsOneWidget,
      );

      await tester.tap(box('Lenas Lieblinge'));
      await tester.pumpAndSettle();
      expect(books.found[3]!.single.id, carrots);
      expect(checked(tester, 'Lenas Lieblinge'), isTrue);

      await tester.tap(box('Lenas Lieblinge'));
      await tester.pumpAndSettle();
      expect(books.found[3], isEmpty);
      expect(checked(tester, 'Lenas Lieblinge'), isFalse);
    });

    testWidgets('what the owner added to an open book stays', (tester) async {
      books.list[2] = _shared.copyWith(
        savedSearch: openSearch(3, _shared.name),
      );
      addEntry(3, carrots, 'Ofenkarotten');
      await openSheet(tester);

      await tester.tap(box('Lenas Lieblinge'));
      await tester.pumpAndSettle();

      expect(checked(tester, 'Lenas Lieblinge'), isTrue);
      expect(
        find.text('Nur Lena kann dieses Rezept entfernen'),
        findsOneWidget,
      );
    });

    testWidgets('"Neues Buch" creates the book and adds the recipe', (
      tester,
    ) async {
      await openSheet(tester);

      await tester.tap(find.text('Neues Buch'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '  Wochenende ');
      await tester.pump();
      await tester.tap(find.text('Anlegen und hinzufügen'));
      await tester.pumpAndSettle();

      final created = books.list.last;
      expect(created.name, 'Wochenende');
      expect(created.isDynamic, isFalse);
      expect(books.entries[created.id], {carrots});
      expect(
        find.text('Buch "Wochenende" angelegt, Rezept hinzugefügt'),
        findsOneWidget,
      );
      expect(find.byType(CheckboxListTile), findsNothing);
    });

    testWidgets('shows a failure and keeps the check', (tester) async {
      await openSheet(tester);
      books.failure = const ServerFailure();

      await tester.tap(box('Schnell'));
      await tester.pumpAndSettle();

      expect(checked(tester, 'Schnell'), isFalse);
      expect(
        find.textContaining('konnte nicht geändert werden'),
        findsOneWidget,
      );
    });

    testWidgets('is disabled offline', (tester) async {
      connectivity.isOnline = false;
      await pumpRecipe(tester);

      final button = find.widgetWithText(PillButton, 'Zu Buch hinzufügen');
      await tester.ensureVisible(button);
      expect(tester.widget<PillButton>(button).onPressed, isNull);
      expect(find.byType(CheckboxListTile), findsNothing);
    });

    testWidgets('goes offline while open: nothing can be changed', (
      tester,
    ) async {
      await openSheet(tester);
      connectivity.isOnline = false;
      await tester.pumpAndSettle();

      expect(tester.widget<CheckboxListTile>(box('Schnell')).onChanged, isNull);
      await tester.tap(find.text('Neues Buch'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('Anlegen und hinzufügen'), findsNothing);
    });
  });

  group('goldens', skip: goldenSkip, () {
    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets('books on the recipe screen in $name', tags: goldenTags, (
        tester,
      ) async {
        addEntry(2, carrots, 'Ofenkarotten mit Feta');
        addEntry(3, carrots, 'Ofenkarotten mit Feta');
        await pumpRecipe(tester, theme: theme);
        await tester.ensureVisible(find.text('Als gekocht markieren'));
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(RecipeScreen),
          matchesGoldenFile('../goldens/recipe_books_$name.png'),
        );
      });
    }

    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets('book sheet in $name', tags: goldenTags, (tester) async {
        addEntry(2, carrots, 'Ofenkarotten mit Feta');
        addEntry(3, 7, 'Zucchinipfanne');
        await openSheet(tester, theme: theme);

        await expectLater(
          find.byType(BookSheet),
          matchesGoldenFile('../goldens/book_sheet_$name.png'),
        );
      });
    }
  });

  group('book screen', () {
    Future<void> pumpBook(WidgetTester tester, int id) => pumpRoutes(
      tester,
      location: bookLocation(id),
      overrides: appOverrides(
        books: books,
        recipes: recipes,
        connectivity: connectivity,
      ),
      routes: [
        tabsRoute(),
        GoRoute(
          path: '/books/:id',
          builder: (context, state) =>
              BookScreen(bookId: int.parse(state.pathParameters['id']!)),
        ),
      ],
    );

    Future<void> openMenu(WidgetTester tester, String recipe) async {
      await tester.tap(find.byTooltip('Menü für $recipe'));
      await tester.pumpAndSettle();
    }

    testWidgets('removes a recipe and undoes it', (tester) async {
      addEntry(1, 7, 'Zucchinipfanne');
      addEntry(1, 5, 'Linsensuppe');
      await pumpBook(tester, 1);

      await openMenu(tester, 'Zucchinipfanne');
      await tester.tap(find.text('Aus Buch entfernen'));
      await tester.pumpAndSettle();

      expect(books.entries[1], {5});
      expect(find.text('Zucchinipfanne'), findsNothing);
      expect(find.text('1 Rezept'), findsOneWidget);
      expect(
        find.text('"Zucchinipfanne" aus dem Buch entfernt'),
        findsOneWidget,
      );

      await tester.tap(find.text('Rückgängig'));
      await tester.pumpAndSettle();

      expect(books.entries[1], {5, 7});
      expect(find.text('Zucchinipfanne'), findsOneWidget);
      expect(find.text('2 Rezepte'), findsOneWidget);
    });

    testWidgets('a recipe only found by the saved search can not be removed', (
      tester,
    ) async {
      addEntry(4, 7, 'Zucchinipfanne');
      books.found[4] = [_summary(2, 'Apfelkuchen')];
      await pumpBook(tester, 4);
      expect(find.text('Apfelkuchen'), findsOneWidget);

      await openMenu(tester, 'Apfelkuchen');

      expect(
        find.text(
          'Nur über die gespeicherte Suche im Buch, kann nicht entfernt werden',
        ),
        findsOneWidget,
      );
      expect(find.text('Aus Buch entfernen'), findsNothing);
    });

    testWidgets('in an open book everyone removes what was added since', (
      tester,
    ) async {
      books.list[2] = _shared.copyWith(
        savedSearch: openSearch(3, _shared.name),
      );
      addEntry(3, 7, 'Zucchinipfanne');
      books.summaries[2] = _summary(2, 'Apfelkuchen');
      books.found[3] = [books.summaries[2]!];
      await pumpBook(tester, 3);
      expect(find.byTooltip('Rezept hinzufügen'), findsOneWidget);
      expect(find.byTooltip('Bearbeiten'), findsNothing);

      await openMenu(tester, 'Zucchinipfanne');
      expect(
        find.text('Nur Lena kann dieses Rezept entfernen'),
        findsOneWidget,
      );
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();

      await openMenu(tester, 'Apfelkuchen');
      await tester.tap(find.text('Aus Buch entfernen'));
      await tester.pumpAndSettle();
      expect(find.text('Apfelkuchen'), findsNothing);

      await tester.tap(find.text('Rückgängig'));
      await tester.pumpAndSettle();
      expect(find.text('Apfelkuchen'), findsOneWidget);
    });

    testWidgets('in a shared book only the owner removes', (tester) async {
      addEntry(3, 7, 'Zucchinipfanne');
      await pumpBook(tester, 3);

      await openMenu(tester, 'Zucchinipfanne');

      expect(
        find.text('Nur Lena kann Rezepte aus diesem Buch entfernen'),
        findsOneWidget,
      );
      expect(find.text('Aus Buch entfernen'), findsNothing);
    });

    testWidgets('is disabled offline', (tester) async {
      addEntry(1, 7, 'Zucchinipfanne');
      connectivity.isOnline = false;
      await pumpBook(tester, 1);

      final menu = find.byWidgetPredicate(
        (widget) => widget is PopupMenuButton,
      );
      expect(tester.widget<PopupMenuButton<Object?>>(menu).enabled, isFalse);
    });
  });
}
