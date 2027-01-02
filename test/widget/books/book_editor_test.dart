import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:yumdoor/app/router.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/design/components/buttons.dart';
import 'package:yumdoor/design/design.dart';
import 'package:yumdoor/domain/models/recipe_book.dart';
import 'package:yumdoor/domain/models/recipe_query.dart';
import 'package:yumdoor/domain/models/saved_filter.dart';
import 'package:yumdoor/domain/models/user_ref.dart';
import 'package:yumdoor/features/books/book_editor_pages.dart';
import 'package:yumdoor/features/books/book_editor_screen.dart';
import 'package:yumdoor/features/books/book_screen.dart';
import 'package:yumdoor/features/search/saved_filter_form.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/fake_book_user_repositories.dart';
import '../../fakes/fake_connectivity_service.dart';
import '../../fakes/fake_saved_filter_repository.dart';
import '../fonts.dart';
import '../golden.dart';
import '../harness.dart';

const _anna = UserRef(id: 1, name: 'Anna');
const _lena = UserRef(id: 2, name: 'Lena');
const _ben = UserRef(id: 3, name: 'Ben');

const _mine = RecipeBook(
  id: 1,
  name: 'Schnell unter der Woche',
  description: 'Alles in **30 Minuten**.',
  owner: _anna,
  own: true,
  sharedWith: [_lena],
);
const _theirs = RecipeBook(
  id: 3,
  name: 'Lenas Lieblinge',
  owner: _lena,
  own: false,
  sharedWith: [_anna],
);
const _fresh = SavedFilter(id: 9, name: 'Neue Rezepte');
const _quick = SavedFilter(id: 10, name: 'Unter 20 Minuten');

const _narrow = Size(320, 568);

void main() {
  setUpAll(loadBundledFonts);

  late FakeBookRepository books;
  late FakeConnectivityService connectivity;

  setUp(() {
    books = FakeBookRepository(const [_mine, _theirs]);
    connectivity = FakeConnectivityService();
  });

  Future<GoRouter> pumpAt(
    WidgetTester tester,
    String location, {
    ThemeData? theme,
    Size size = phoneSize,
  }) => pumpRoutes(
    tester,
    size: size,
    location: location,
    theme: theme,
    overrides: appOverrides(
      books: books,
      connectivity: connectivity,
      users: FakeUserRepository(const [_anna, _lena, _ben]),
      savedFilters: FakeSavedFilterRepository(const [_fresh, _quick]),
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

  Finder button(String label) => find.widgetWithText(PillButton, label);

  Future<void> tapButton(WidgetTester tester, String label) async {
    await tester.ensureVisible(button(label));
    await tester.tap(button(label));
    await tester.pumpAndSettle();
  }

  Future<void> openNew(WidgetTester tester, {ThemeData? theme}) async {
    await pumpAt(tester, '/books', theme: theme);
    await tester.tap(find.text('Neues Buch'));
    await tester.pumpAndSettle();
  }

  Future<void> openEdit(
    WidgetTester tester, {
    ThemeData? theme,
    Size size = phoneSize,
  }) async {
    await pumpAt(tester, bookLocation(1), theme: theme, size: size);
    await tester.tap(find.byTooltip('Bearbeiten'));
    await tester.pumpAndSettle();
  }

  Finder fields() => find.descendant(
    of: find.byType(BookEditorScreen),
    matching: find.byType(TextField),
  );
  Finder nameField() => fields().first;
  Finder descriptionField() => fields().last;

  Finder userBox(String name) => find.widgetWithText(CheckboxListTile, name);

  Future<void> tick(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Opens "Teilen mit" or "Dynamisch".
  Future<void> openPage(WidgetTester tester, String label) =>
      tick(tester, find.text(label));

  Future<void> goBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  /// Ticks people on the page "Teilen mit" and returns.
  Future<void> share(WidgetTester tester, List<String> names) async {
    await openPage(tester, 'Teilen mit');
    for (final name in names) {
      await tick(tester, userBox(name));
    }
    await goBack(tester);
  }

  group('new book', () {
    testWidgets('asks for the name first, the rest is below', (tester) async {
      await openNew(tester);

      expect(find.text('Neues Buch'), findsOneWidget);
      final name = tester.getTopLeft(find.text('Name des Buchs')).dy;
      expect(
        tester.getTopLeft(find.text('Beschreibung (optional)')).dy,
        greaterThan(name),
      );
      expect(
        tester.getTopLeft(find.text('Teilen mit')).dy,
        greaterThan(tester.getTopLeft(find.text('Beschreibung (optional)')).dy),
      );
      expect(
        tester.getTopLeft(find.text('Dynamisch')).dy,
        greaterThan(tester.getTopLeft(find.text('Teilen mit')).dy),
      );
      expect(find.text('Niemand'), findsOneWidget);
      expect(find.text('Keine Suche'), findsOneWidget);

      await openPage(tester, 'Teilen mit');
      expect(
        find.text(
          'Ausgewählte Personen können das Buch ansehen. Rezepte hinzufügen '
          'können sie nur, wenn du das im Buch erlaubst.',
        ),
        findsOneWidget,
      );
      // The user themself is not offered.
      expect(userBox('Anna'), findsNothing);
      expect(userBox('Lena'), findsOneWidget);
    });

    testWidgets('creates a plain book from the name alone', (tester) async {
      await openNew(tester);

      await tester.enterText(nameField(), '  Wochenende ');
      await tapButton(tester, 'Speichern');

      final created = books.list.last;
      expect(created.name, 'Wochenende');
      expect(created.description, '');
      expect(created.sharedWith, isEmpty);
      expect(created.isDynamic, isFalse);
      expect(find.text('Buch "Wochenende" angelegt'), findsOneWidget);
      expect(find.text('Name des Buchs'), findsNothing);
      // The list shows it.
      expect(find.text('Wochenende'), findsOneWidget);
    });

    testWidgets('needs a name', (tester) async {
      await openNew(tester);

      await tapButton(tester, 'Speichern');
      expect(find.text('Gib dem Buch einen Namen.'), findsOneWidget);
      expect(books.list, hasLength(2));

      await tester.enterText(nameField(), '   ');
      await tapButton(tester, 'Speichern');
      expect(find.text('Gib dem Buch einen Namen.'), findsOneWidget);
      expect(books.list, hasLength(2));

      await tester.enterText(nameField(), 'Brote');
      await tester.pump();
      expect(find.text('Gib dem Buch einen Namen.'), findsNothing);
    });

    testWidgets('takes a description, users and a saved search', (
      tester,
    ) async {
      await openNew(tester);

      await tester.enterText(nameField(), 'Gäste');
      await tester.enterText(descriptionField(), 'Für **Besuch**');
      await share(tester, ['Ben']);
      expect(find.text('1 Person'), findsOneWidget);
      await openPage(tester, 'Dynamisch');
      await tick(tester, find.text('Unter 20 Minuten'));
      expect(find.text('Unter 20 Minuten'), findsOneWidget);
      // Nothing typed is lost on the way.
      expect(find.text('Gäste'), findsOneWidget);
      await tapButton(tester, 'Speichern');

      final created = books.list.last;
      expect(created.description, 'Für **Besuch**');
      expect(created.sharedWith, [_ben]);
      expect(created.savedSearch, _quick);
      expect(created.isDynamic, isTrue);
    });

    testWidgets('makes a new saved search and keeps the rest', (tester) async {
      await openNew(tester);
      await tester.enterText(nameField(), 'Gäste');
      await share(tester, ['Ben']);
      await openPage(tester, 'Dynamisch');
      await tick(tester, find.text('Neue Suche'));

      // Leaving it returns to the choice.
      await goBack(tester);
      expect(find.text('Keine gespeicherte Suche'), findsOneWidget);
      await tick(tester, find.text('Neue Suche'));

      final form = find.descendant(
        of: find.byType(SavedFilterForm),
        matching: find.byType(TextField),
      );
      await tester.enterText(form.first, 'Mit Feta');
      await tester.enterText(form.last, 'Feta');
      await tester.pumpAndSettle();
      await tapButton(tester, 'Suche speichern');

      // Back in the book, with the search chosen.
      expect(find.text('Mit Feta'), findsOneWidget);
      expect(find.text('Gäste'), findsOneWidget);
      await tapButton(tester, 'Speichern');
      final created = books.list.last;
      expect(created.name, 'Gäste');
      expect(created.sharedWith, [_ben]);
      expect(created.savedSearch?.name, 'Mit Feta');
      expect(created.savedSearch?.query, const RecipeQuery(text: 'Feta'));
    });

    testWidgets('shows a failure and keeps what was typed', (tester) async {
      await openNew(tester);
      books.failure = const ServerFailure();

      await tester.enterText(nameField(), 'Gäste');
      await tapButton(tester, 'Speichern');

      expect(
        find.textContaining('Das Buch konnte nicht gespeichert werden'),
        findsOneWidget,
      );
      expect(find.text('Gäste'), findsOneWidget);

      books.failure = null;
      await tapButton(tester, 'Speichern');
      expect(books.list.last.name, 'Gäste');
    });

    testWidgets('is disabled offline', (tester) async {
      connectivity.isOnline = false;
      await pumpAt(tester, '/books');

      final add = find.widgetWithText(PillButton, 'Neues Buch');
      expect(tester.widget<PillButton>(add).onPressed, isNull);
      await tester.tap(add, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('Name des Buchs'), findsNothing);
    });

    testWidgets('goes offline while open: nothing can be saved', (
      tester,
    ) async {
      await openNew(tester);
      connectivity.isOnline = false;
      await tester.pumpAndSettle();

      await tester.enterText(nameField(), 'Gäste');
      expect(tester.widget<PillButton>(button('Speichern')).onPressed, isNull);
      await tester.tap(button('Speichern'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.textContaining('Offline kannst du nichts'), findsOneWidget);
    });
  });

  group('edit', () {
    testWidgets('shows the book as it is', (tester) async {
      await openEdit(tester);

      expect(find.text('Buch bearbeiten'), findsOneWidget);
      expect(find.text('Schnell unter der Woche'), findsWidgets);
      expect(
        tester.widget<TextField>(nameField()).controller!.text,
        isNotEmpty,
      );
      await openPage(tester, 'Teilen mit');
      expect(tester.widget<CheckboxListTile>(userBox('Lena')).value, isTrue);
      expect(tester.widget<CheckboxListTile>(userBox('Ben')).value, isFalse);
    });

    testWidgets('changes name and description', (tester) async {
      await openEdit(tester);

      await tester.enterText(nameField(), 'Flott');
      await tester.enterText(descriptionField(), 'Neu');
      await tapButton(tester, 'Speichern');

      expect(books.list.first.name, 'Flott');
      expect(books.list.first.description, 'Neu');
      expect(books.list.first.sharedWith, [_lena]);
      expect(find.text('Buch "Flott" gespeichert'), findsOneWidget);
      // The book screen shows the new name.
      expect(find.text('Flott'), findsOneWidget);
    });

    testWidgets('makes the book dynamic and plain again', (tester) async {
      await openEdit(tester);

      await openPage(tester, 'Dynamisch');
      await tick(tester, find.text('Neue Rezepte'));
      await tapButton(tester, 'Speichern');
      expect(books.list.first.savedSearch, _fresh);

      await tester.tap(find.byTooltip('Bearbeiten'));
      await tester.pumpAndSettle();
      await openPage(tester, 'Dynamisch');
      await tick(tester, find.text('Keine gespeicherte Suche'));
      await tapButton(tester, 'Speichern');
      expect(books.list.first.savedSearch, isNull);
    });

    testWidgets('changes who it is shared with', (tester) async {
      await openEdit(tester);

      await share(tester, ['Lena', 'Ben']);
      await tapButton(tester, 'Speichern');

      expect(books.list.first.sharedWith, [_ben]);
    });

    testWidgets('keeps a saved search that is not in the list any more', (
      tester,
    ) async {
      books = FakeBookRepository(const [
        RecipeBook(
          id: 1,
          name: 'Alt',
          owner: _anna,
          own: true,
          savedSearch: SavedFilter(id: 77, name: 'Nicht mehr geteilt'),
        ),
      ]);
      await openEdit(tester);
      expect(find.text('Nicht mehr geteilt'), findsWidgets);

      await tester.enterText(nameField(), 'Neu');
      await tapButton(tester, 'Speichern');

      expect(books.list.first.savedSearch?.id, 77);
    });

    testWidgets('a book shared with the user has no edit action', (
      tester,
    ) async {
      await pumpAt(tester, bookLocation(3));

      expect(find.text('Lenas Lieblinge'), findsOneWidget);
      expect(find.byTooltip('Bearbeiten'), findsNothing);
    });

    testWidgets('is disabled offline', (tester) async {
      connectivity.isOnline = false;
      await pumpAt(tester, bookLocation(1));

      final edit = find.byTooltip('Bearbeiten');
      expect(edit, findsOneWidget);
      await tester.tap(edit, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('Buch bearbeiten'), findsNothing);
    });
  });

  group('leaving', () {
    Finder dialog() => find.text('Änderungen verwerfen?');

    testWidgets('without changes doesn\'t ask', (tester) async {
      await openEdit(tester);
      await tick(tester, find.text('Abbrechen'));

      expect(dialog(), findsNothing);
      expect(find.byType(BookEditorScreen), findsNothing);
    });

    testWidgets('asks before changes are lost, also on back', (tester) async {
      await openEdit(tester);
      await tester.enterText(nameField(), 'Flott');
      await tester.pumpAndSettle();

      await goBack(tester);
      expect(dialog(), findsOneWidget);
      await tick(tester, find.text('Weiter bearbeiten'));
      expect(find.text('Flott'), findsOneWidget);

      await tick(tester, find.text('Abbrechen'));
      await tick(tester, find.text('Verwerfen'));
      expect(find.byType(BookEditorScreen), findsNothing);
      expect(books.list.first.name, 'Schnell unter der Woche');
    });

    testWidgets('asks after changing only who it is shared with', (
      tester,
    ) async {
      await openEdit(tester);
      await share(tester, ['Ben']);
      expect(find.text('2 Personen'), findsOneWidget);
      await goBack(tester);
      expect(dialog(), findsOneWidget);
      await tick(tester, find.text('Weiter bearbeiten'));

      // Changed back: nothing to lose.
      await share(tester, ['Ben']);
      await goBack(tester);
      expect(dialog(), findsNothing);
      expect(find.byType(BookEditorScreen), findsNothing);
    });
  });

  group('others can add recipes', () {
    const title = 'Andere dürfen Rezepte hinzufügen';

    testWidgets('opens a book and closes it again', (tester) async {
      await openEdit(tester);
      await tick(tester, find.text(title));
      // An open book has no saved search to choose.
      expect(find.text('Dynamisch'), findsNothing);
      await tapButton(tester, 'Speichern');
      expect(books.list.first.isOpen, isTrue);

      await tester.tap(find.byTooltip('Bearbeiten'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isTrue,
      );
      await tick(tester, find.text(title));
      expect(find.text('Keine Suche'), findsOneWidget);
      await tapButton(tester, 'Speichern');
      expect(books.list.first.isDynamic, isFalse);
    });

    testWidgets('a book opened on another device stays open', (tester) async {
      await openEdit(tester);
      final elsewhere = _mine.copyWith(savedSearch: openSearch(1, _mine.name));
      books.list[0] = elsewhere;
      await tester.enterText(nameField(), 'Schnell');
      await tapButton(tester, 'Speichern');

      expect(books.list.first, elsewhere.copyWith(name: 'Schnell'));
    });

    testWidgets('does not go with a saved search', (tester) async {
      await openNew(tester);
      await openPage(tester, 'Dynamisch');
      await tick(tester, find.text('Unter 20 Minuten'));

      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
        isNull,
      );
      expect(
        find.text('Geht nicht zusammen mit einer gespeicherten Suche.'),
        findsOneWidget,
      );
    });

    testWidgets('trying again does not create the book twice', (tester) async {
      await openNew(tester);
      await tester.enterText(nameField(), 'Gäste');
      await tick(tester, find.text(title));
      books.openFailure = const ServerFailure();
      await tapButton(tester, 'Speichern');
      expect(
        find.textContaining('Das Buch konnte nicht gespeichert werden'),
        findsOneWidget,
      );

      books.openFailure = null;
      await tapButton(tester, 'Speichern');

      expect(books.list, hasLength(3));
      expect(books.list.last.isOpen, isTrue);
      expect(find.text('Buch "Gäste" angelegt'), findsOneWidget);
    });
  });

  testWidgets('fits a narrow phone with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openEdit(tester, size: _narrow);
    expect(tester.takeException(), isNull);
    // Stays in view while the form scrolls.
    await tester.drag(find.byType(ListView).last, const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(button('Speichern').hitTestable(), findsOneWidget);
    await openPage(tester, 'Teilen mit');
    expect(tester.takeException(), isNull);
  });

  group('delete', () {
    testWidgets('asks first, says what goes and returns to the list', (
      tester,
    ) async {
      books.entries[1] = {5};
      final router = await pumpAt(tester, bookLocation(1));
      await tester.tap(find.byTooltip('Bearbeiten'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Buch löschen'));
      await tester.tap(find.text('Buch löschen'));
      await tester.pumpAndSettle();
      expect(find.text('Buch löschen?'), findsOneWidget);
      expect(find.textContaining('gespeicherte Suche bleiben'), findsOneWidget);
      expect(books.list, hasLength(2));

      await tester.tap(find.text('Behalten'));
      await tester.pumpAndSettle();
      expect(books.list, hasLength(2));

      await tester.tap(find.text('Buch löschen'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Buch löschen'),
        ),
      );
      await tester.pumpAndSettle();

      expect(books.list.map((b) => b.id), [3]);
      expect(books.entries.containsKey(1), isFalse);
      expect(router.state.uri.toString(), '/books');
      expect(
        find.text('Buch "Schnell unter der Woche" gelöscht'),
        findsOneWidget,
      );
      expect(find.text('Lenas Lieblinge'), findsOneWidget);
    });

    testWidgets('shows a failure and keeps the book', (tester) async {
      await openEdit(tester);
      books.failure = const ServerFailure();

      await tester.ensureVisible(find.text('Buch löschen'));
      await tester.tap(find.text('Buch löschen'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Buch löschen'),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Das Buch konnte nicht gelöscht werden'),
        findsOneWidget,
      );
      expect(books.list, hasLength(2));
      expect(find.byType(BookEditorScreen), findsOneWidget);
    });

    testWidgets('a new book has no delete action', (tester) async {
      await openNew(tester);

      expect(find.text('Buch löschen'), findsNothing);
    });
  });

  group('goldens', skip: goldenSkip, () {
    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets('editor in $name', tags: goldenTags, (tester) async {
        await openEdit(tester, theme: theme);
        await expectLater(
          find.byType(BookEditorScreen),
          matchesGoldenFile('../goldens/book_editor_$name.png'),
        );
      });
    }

    testWidgets('editor on a narrow phone', tags: goldenTags, (tester) async {
      await openEdit(tester, theme: lightTheme, size: _narrow);
      await expectLater(
        find.byType(BookEditorScreen),
        matchesGoldenFile('../goldens/book_editor_narrow.png'),
      );
    });

    testWidgets('sharing page', tags: goldenTags, (tester) async {
      await openEdit(tester, theme: lightTheme);
      await openPage(tester, 'Teilen mit');
      await expectLater(
        find.byType(BookSharingPage),
        matchesGoldenFile('../goldens/book_sharing_light.png'),
      );
    });

    testWidgets('saved search page', tags: goldenTags, (tester) async {
      await openEdit(tester, theme: darkTheme);
      await openPage(tester, 'Dynamisch');
      await expectLater(
        find.byType(BookSearchPage),
        matchesGoldenFile('../goldens/book_dynamic_dark.png'),
      );
    });
  });
}
