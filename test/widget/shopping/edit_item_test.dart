import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/app/router.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/design/components/buttons.dart';
import 'package:yumdoor/design/design.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/models/shopping.dart';
import 'package:yumdoor/domain/models/unit.dart';
import 'package:yumdoor/domain/services/shopping_items.dart';
import 'package:yumdoor/features/editor/editor_field.dart';
import 'package:yumdoor/features/editor/ingredient_sheets.dart';
import 'package:yumdoor/features/shopping/shopping_providers.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/fake_book_user_repositories.dart';
import '../../fakes/fake_connectivity_service.dart';
import '../../fakes/fake_food_keyword_repositories.dart';
import '../../fakes/fake_shopping_repository.dart';
import '../../fixtures/shopping.dart';
import '../fonts.dart';
import '../golden.dart';
import '../harness.dart';

void main() {
  setUpAll(loadBundledFonts);

  late FakeShoppingRepository repository;
  late FakeFoodRepository foods;

  setUp(() {
    foods = FakeFoodRepository(const [
      Food(id: 1, name: 'Karotte', pluralName: 'Karotten', category: produce),
      Food(id: 30, name: 'Schafskäse', category: chilled),
      Food(id: 31, name: 'Reis', category: pantry),
      Food(id: 32, name: 'Kreuzkümmel, gemahlen', category: pantry),
      Food(id: 33, name: 'Einkaufsartikel', description: shoppingItemsMarker),
      Food(id: 34, name: 'Oropax', parentId: 33),
    ]);
    repository = FakeShoppingRepository(entries: mockupShoppingList())
      ..categoryList.addAll(const [produce, chilled, pantry])
      ..foodById = (id) => foods.foods.where((f) => f.id == id).firstOrNull;
  });

  Future<void> pumpList(
    WidgetTester tester, {
    ThemeData? theme,
    FakeConnectivityService? connectivity,
    Size size = const Size(390, 1200),
  }) => pumpRoutes(
    tester,
    location: '/shopping',
    theme: theme,
    size: size,
    overrides: [
      ...appOverrides(
        shopping: repository,
        foods: foods,
        units: FakeUnitRepository(const [
          Unit(id: 5, name: 'g'),
          Unit(id: 6, name: 'Dose', pluralName: 'Dosen'),
        ]),
        connectivity: connectivity,
        tokenStore: loggedInTokenStore(),
        users: FakeUserRepository(const [anna, lena], anna.id),
      ),
      clockProvider.overrideWithValue(() => DateTime(2026, 11, 18, 12)),
    ],
    routes: [tabsRoute()],
  );

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openSheet(WidgetTester tester, String name) async {
    await tapAndSettle(tester, find.byTooltip('Mehr zu $name').first);
    await tapAndSettle(tester, find.text('Artikel bearbeiten'));
  }

  Finder picker(String label) =>
      find.byWidgetPredicate((w) => w is EditorPickerField && w.label == label);
  String? picked(WidgetTester tester, String label) =>
      tester.widget<EditorPickerField>(picker(label)).value;
  Finder field(String label) => find.descendant(
    of: find.byWidgetPredicate((w) => w is EditorField && w.label == label),
    matching: find.byType(TextField),
  );
  String text(WidgetTester tester, String label) =>
      tester.widget<TextField>(field(label)).controller!.text;

  Future<void> enter(WidgetTester tester, String label, String value) async {
    await tester.enterText(field(label), value);
    await tester.pumpAndSettle();
  }

  /// Picks the option called [option] for [label], after typing [search].
  Future<void> pick(
    WidgetTester tester,
    String label,
    String option, {
    String? search,
  }) async {
    await tapAndSettle(
      tester,
      find.descendant(of: picker(label), matching: find.byType(InkWell)).first,
    );
    if (search != null) {
      await tester.enterText(find.byType(TextField).last, search);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));
    }
    await tapAndSettle(tester, find.text(option).last);
  }

  final saveButton = find.widgetWithText(PillButton, 'Speichern');
  Future<void> save(WidgetTester tester) => tapAndSettle(tester, saveButton);
  bool isOpen() => picker('Artikel').evaluate().isNotEmpty;

  /// The entries as the server has them.
  Iterable<ShoppingEntry> entries(Iterable<int> ids) =>
      repository.entries.where((e) => ids.contains(e.id));

  testWidgets('opens filled in, without the keyboard', (tester) async {
    await pumpList(tester);
    await openSheet(tester, 'Karotten');

    expect(picked(tester, 'Artikel'), 'Karotte');
    expect(text(tester, 'Menge'), '1,1');
    expect(picked(tester, 'Einheit'), 'kg');
    expect(text(tester, 'Notiz'), '');
    expect(picked(tester, 'Kategorie'), 'Obst und Gemüse');
    expect(tester.testTextInput.isVisible, isFalse);
    expect(
      tester.widget<TextField>(field('Menge')).keyboardType,
      const TextInputType.numberWithOptions(decimal: true),
    );
  });

  testWidgets('the menu has no "Umbenennen" and no "Kategorie ändern"', (
    tester,
  ) async {
    await pumpList(tester);
    await tapAndSettle(tester, find.byTooltip('Mehr zu Karotten'));

    expect(find.text('Umbenennen'), findsNothing);
    expect(find.text('Kategorie ändern'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Artikel bearbeiten')).dy,
      lessThan(tester.getTopLeft(find.text('Normalerweise zuhause')).dy),
    );
  });

  testWidgets('checked-off rows can be edited, too', (tester) async {
    await pumpList(tester);
    await tapAndSettle(tester, find.text('Erledigt · 3'));
    await tapAndSettle(tester, find.byTooltip('Mehr zu Olivenöl'));

    expect(find.text('Löschen'), findsOneWidget);
    expect(find.text('Artikel bearbeiten'), findsOneWidget);
  });

  testWidgets('saves every field, still there after a reload', (tester) async {
    await pumpList(tester);
    await openSheet(tester, 'Feta');
    await pick(tester, 'Artikel', 'Schafskäse', search: 'schaf');
    await enter(tester, 'Menge', '2.5');
    await pick(tester, 'Einheit', 'Dose');
    await enter(tester, 'Notiz', ' vom Markt ');
    await pick(tester, 'Kategorie', 'Vorrat');
    await save(tester);

    expect(isOpen(), isFalse);
    expect(find.text('Feta geändert'), findsOneWidget);
    void expectShown() {
      expect(find.text('Schafskäse'), findsOneWidget);
      expect(find.text('vom Markt'), findsOneWidget);
      expect(find.text('2½ Dosen'), findsOneWidget);
      expect(find.text('Feta'), findsNothing);
    }

    expectShown();
    final entry = entries([105]).single;
    expect((entry.food.name, entry.note), ('Schafskäse', 'vom Markt'));
    expect((entry.amount, entry.unit?.id), (2.5, 6));
    // The food exists: the note makes no other one.
    expect(entry.food.id, 30);
    expect(foods.created, isEmpty);

    await ProviderScope.containerOf(tester.element(find.text('Schafskäse')))
        .read(shoppingListProvider.notifier)
        .refresh();
    await tester.pumpAndSettle();
    expectShown();
  });

  testWidgets('an amount alone is shared by the merged entries', (
    tester,
  ) async {
    await pumpList(tester);
    final before = entries([101, 102]).map((e) => e.amount).toList();
    await openSheet(tester, 'Karotten');
    await enter(tester, 'Menge', '2,2');
    await save(tester);

    expect(entries([101, 102]).map((e) => e.amount), [
      for (final amount in before) closeTo(amount * 2, 1e-6),
    ]);
    expect(entries([101, 102]).map((e) => e.food.id).toSet(), {1});
    expect(foods.created, isEmpty);
    expect(find.text('2,2 kg'), findsOneWidget);
  });

  testWidgets('amount and unit can be removed', (tester) async {
    await pumpList(tester);
    await openSheet(tester, 'Feta');
    await enter(tester, 'Menge', '');
    await tapAndSettle(tester, find.byTooltip('Einheit entfernen'));
    await save(tester);

    final entry = entries([105]).single;
    expect((entry.amount, entry.unit), (0, null));
  });

  testWidgets('an amount that is no number says so and saves nothing', (
    tester,
  ) async {
    await pumpList(tester);
    await openSheet(tester, 'Feta');
    await enter(tester, 'Menge', 'viel');
    await save(tester);

    expect(find.text('Eine Zahl wie 1,5 oder ½.'), findsOneWidget);
    expect(repository.edits, isEmpty);
  });

  testWidgets('a name with ", " is split into ingredient and note', (
    tester,
  ) async {
    const patties = 'Burger Patties, von Vegetarian Butcher, 2er';
    repository.entries[4] = repository.entries[4].copyWith(
      food: const ShoppingFood(id: 4, name: patties),
    );
    await pumpList(tester);
    await openSheet(tester, 'Burger Patties');

    expect(picked(tester, 'Artikel'), 'Burger Patties');
    expect(text(tester, 'Notiz'), 'von Vegetarian Butcher, 2er');

    await enter(tester, 'Notiz', '');
    await save(tester);
    expect(entries([105]).single.food.name, 'Burger Patties');
  });

  testWidgets('a picked food brings its note and category', (tester) async {
    await pumpList(tester);
    await openSheet(tester, 'Feta');
    await pick(tester, 'Artikel', 'Kreuzkümmel, gemahlen', search: 'kreuz');

    expect(picked(tester, 'Artikel'), 'Kreuzkümmel');
    expect(text(tester, 'Notiz'), 'gemahlen');
    expect(picked(tester, 'Kategorie'), 'Vorrat');
    await save(tester);

    // The food Tandoor has, nothing new.
    expect(entries([105]).single.food.id, 32);
    expect(foods.created, isEmpty);
    expect(repository.categorySets, isEmpty);
  });

  testWidgets('a chosen category stays when another food is picked', (
    tester,
  ) async {
    await pumpList(tester);
    await openSheet(tester, 'Feta');
    await pick(tester, 'Kategorie', 'Obst und Gemüse');
    await pick(tester, 'Artikel', 'Reis', search: 'reis');
    expect(picked(tester, 'Kategorie'), 'Obst und Gemüse');
    await save(tester);

    expect(repository.categorySets.single, (foodId: 31, category: produce));
    expect(entries([105]).single.food.id, 31);
  });

  testWidgets('shopping items can be picked, their group cannot', (
    tester,
  ) async {
    await pumpList(tester);
    await openSheet(tester, 'Feta');
    await tapAndSettle(
      tester,
      find
          .descendant(of: picker('Artikel'), matching: find.byType(InkWell))
          .first,
    );
    await tester.enterText(find.byType(TextField).last, 'o');
    await tester.pumpAndSettle(const Duration(milliseconds: 500));
    expect(find.text('Oropax'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'einkaufs');
    await tester.pumpAndSettle(const Duration(milliseconds: 500));
    expect(find.text('Einkaufsartikel'), findsNothing);
  });

  testWidgets('a new ingredient is created on saving, not before', (
    tester,
  ) async {
    await pumpList(tester);
    await openSheet(tester, 'Feta');
    await pick(tester, 'Artikel', '„Halloumi“ verwenden', search: 'Halloumi');
    expect(picked(tester, 'Artikel'), 'Halloumi');
    expect(foods.created, isEmpty);
    await save(tester);

    expect(foods.created, ['Halloumi']);
    // In the category shown.
    expect(foods.categories['Halloumi'], 'Kühlregal');
    expect(entries([105]).single.food.name, 'Halloumi');
  });

  testWidgets('the search starts with the name, to correct it', (tester) async {
    await pumpList(tester);
    await openSheet(tester, 'Feta');
    Future<void> openSearch() => tapAndSettle(
      tester,
      find
          .descendant(of: picker('Artikel'), matching: find.byType(InkWell))
          .first,
    );
    TextField search() => tester.widget(find.byType(TextField).last);

    await openSearch();
    expect(find.text('Artikel wählen'), findsOneWidget);
    expect(search().controller!.text, 'Feta');
    expect(
      search().controller!.selection,
      const TextSelection.collapsed(offset: 4),
    );
    // Browsers select all otherwise.
    expect(search().selectAllOnFocus, isFalse);
    expect(tester.testTextInput.isVisible, isTrue);
    expect(foods.queries.last, 'Feta');

    // Clearing takes one tap; closing keeps the name.
    await tapAndSettle(tester, find.byTooltip('Suchtext löschen'));
    expect(search().controller!.text, '');
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(picked(tester, 'Artikel'), 'Feta');

    // Filled in again every time, also with the text typed before.
    await openSearch();
    expect(search().controller!.text, 'Feta');
    await tester.enterText(find.byType(TextField).last, 'Feta light');
    await tester.pumpAndSettle(const Duration(milliseconds: 500));
    // Found by one of the words.
    expect(find.text('Feta'), findsWidgets);
    await tapAndSettle(tester, find.text('„Feta light“ verwenden'));
    expect(picked(tester, 'Artikel'), 'Feta light');
    await openSearch();
    expect(search().controller!.text, 'Feta light');
  });

  testWidgets('units can only be picked, not created', (tester) async {
    await pumpList(tester);
    await openSheet(tester, 'Feta');
    await tapAndSettle(
      tester,
      find
          .descendant(of: picker('Einheit'), matching: find.byType(InkWell))
          .first,
    );
    await tester.enterText(find.byType(TextField).last, 'Eimer');
    await tester.pumpAndSettle(const Duration(milliseconds: 500));
    expect(find.textContaining('anlegen'), findsNothing);
  });

  testWidgets('category alone: none, and a new one', (tester) async {
    await pumpList(tester);
    await openSheet(tester, 'Feta');
    await pick(tester, 'Kategorie', 'Keine Kategorie');
    expect(picked(tester, 'Kategorie'), 'Sonstiges');
    await save(tester);
    expect(repository.categorySets.single, (foodId: 4, category: null));
    expect(find.text('SONSTIGES'), findsOneWidget);
    expect(repository.edits, isEmpty);

    await openSheet(tester, 'Feta');
    await pick(tester, 'Kategorie', 'Neue Kategorie …');
    await tester.enterText(find.byType(TextField).last, 'Käsetheke');
    await tapAndSettle(tester, find.text('Anlegen'));
    expect(picked(tester, 'Kategorie'), 'Käsetheke');
    await save(tester);
    expect(find.text('KÄSETHEKE'), findsOneWidget);
  });

  testWidgets('categories that fail to load can be tried again', (
    tester,
  ) async {
    repository.categoriesFailure = const OfflineFailure();
    await pumpList(tester);
    await openSheet(tester, 'Feta');
    await tapAndSettle(
      tester,
      find
          .descendant(of: picker('Kategorie'), matching: find.byType(InkWell))
          .first,
    );
    expect(find.text('Vorrat'), findsNothing);
    repository.categoriesFailure = null;
    await tapAndSettle(tester, find.text('Nochmal versuchen'));
    expect(find.text('Vorrat'), findsOneWidget);
  });

  testWidgets('only the edited row changes, not the food in another unit', (
    tester,
  ) async {
    repository.entries.add(
      repository.entries[0].copyWith(id: 301, unit: null, amount: 3),
    );
    await pumpList(tester);
    // Without a unit comes first.
    await openSheet(tester, 'Karotten');
    await pick(tester, 'Artikel', 'Reis', search: 'reis');
    await save(tester);

    expect(entries([301]).single.food.id, 31);
    expect(entries([101, 102]).map((e) => e.food.id).toSet(), {1});
  });

  testWidgets('what merged into the row while editing changes, too', (
    tester,
  ) async {
    await pumpList(tester);
    await openSheet(tester, 'Feta');
    // Lena adds more feta meanwhile; the list hears of it.
    repository.entries.add(
      repository.entries[4].copyWith(id: 300, amount: 100),
    );
    await ProviderScope.containerOf(tester.element(picker('Artikel')))
        .read(shoppingListProvider.notifier)
        .refresh();
    await pick(tester, 'Artikel', 'Schafskäse', search: 'schaf');
    await enter(tester, 'Menge', '250');
    await save(tester);

    expect(entries([105, 300]).map((e) => e.food.id), [30, 30]);
    // Hers keeps its amount.
    expect(entries([105, 300]).map((e) => e.amount), [250, 100]);
  });

  testWidgets('a row ticked off while editing is not changed', (tester) async {
    await pumpList(tester);
    await openSheet(tester, 'Feta');
    repository.entries[4] = repository.entries[4].copyWith(
      checked: true,
      completedAt: DateTime.utc(2026, 11, 18, 11),
      updatedAt: DateTime.utc(2026, 11, 18, 11),
    );
    await enter(tester, 'Menge', '1');
    await save(tester);

    expect(
      find.text(
        'Feta wurde inzwischen ab- oder wieder angehakt und nicht geändert.',
      ),
      findsOneWidget,
    );
    expect(entries([105]).single.amount, 200);
  });

  testWidgets('only another case of the name changes nothing', (tester) async {
    repository.entries[4] = repository.entries[4].copyWith(
      food: const ShoppingFood(id: 4, name: 'Feta, bio'),
    );
    foods.foods.add(const Food(id: 4, name: 'Feta, bio'));
    await pumpList(tester);
    await openSheet(tester, 'Feta');
    await enter(tester, 'Notiz', 'Bio');
    await save(tester);

    expect(repository.edits, isEmpty);
    expect(find.textContaining('Feta ist unverändert'), findsOneWidget);
  });

  testWidgets('a failure stays in the sheet with the input', (tester) async {
    repository.editFailure = const OfflineFailure();
    await pumpList(tester);
    await openSheet(tester, 'Feta');
    await enter(tester, 'Menge', '300');
    await save(tester);

    expect(isOpen(), isTrue);
    expect(find.textContaining('Nicht gespeichert.'), findsOneWidget);
    expect(text(tester, 'Menge'), '300');

    repository.editFailure = null;
    await save(tester);
    expect(isOpen(), isFalse);
    expect(entries([105]).single.amount, 300);
  });

  testWidgets('a note is changed and removed on the same food', (tester) async {
    repository.entries[4] = repository.entries[4].copyWith(note: 'mild');
    foods.foods.add(const Food(id: 4, name: 'Feta'));
    await pumpList(tester);
    expect(find.text('mild'), findsOneWidget);
    await openSheet(tester, 'Feta');
    expect(text(tester, 'Notiz'), 'mild');
    await enter(tester, 'Notiz', 'würzig');
    await save(tester);
    expect(entries([105]).single.note, 'würzig');
    expect(find.text('würzig'), findsOneWidget);

    await openSheet(tester, 'Feta');
    await enter(tester, 'Notiz', '');
    await save(tester);
    final entry = entries([105]).single;
    expect((entry.food.id, entry.note), (4, ''));
    expect(find.text('würzig'), findsNothing);
    expect(foods.created, isEmpty);
  });

  testWidgets('another amount keeps a note someone changed meanwhile', (
    tester,
  ) async {
    repository.entries[4] = repository.entries[4].copyWith(note: 'mild');
    await pumpList(tester);
    await openSheet(tester, 'Feta');
    repository.entries[4] = repository.entries[4].copyWith(
      note: 'würzig',
      updatedAt: repository.entries[4].updatedAt.add(const Duration(days: 1)),
    );
    await ProviderScope.containerOf(tester.element(field('Menge')))
        .read(shoppingListProvider.notifier)
        .refresh();
    await tester.pumpAndSettle();
    await enter(tester, 'Menge', '3');
    await save(tester);

    final entry = entries([105]).single;
    expect((entry.note, entry.amount), ('würzig', 3));
  });

  testWidgets('an older item with the note in its name gets the food', (
    tester,
  ) async {
    foods.foods.add(const Food(id: 40, name: 'Karotte, groß', parentId: 33));
    repository.entries[4] = repository.entries[4].copyWith(
      food: const ShoppingFood(id: 40, name: 'Karotte, groß'),
    );
    await pumpList(tester);
    expect(find.text('groß'), findsOneWidget);
    await openSheet(tester, 'Karotte');
    expect(picked(tester, 'Artikel'), 'Karotte');
    expect(text(tester, 'Notiz'), 'groß');
    await enter(tester, 'Menge', '3');
    await save(tester);

    final entry = entries([105]).single;
    expect((entry.food.id, entry.note, entry.amount), (1, 'groß', 3));
    expect(foods.created, isEmpty);
  });

  testWidgets('refuses a note longer than Tandoor stores', (tester) async {
    await pumpList(tester);
    await openSheet(tester, 'Feta');
    await enter(tester, 'Notiz', 'x' * 33);

    expect(find.textContaining('höchstens 32 Zeichen'), findsOneWidget);
    expect(tester.widget<PillButton>(saveButton).onPressed, isNull);
  });

  testWidgets('offline, the menu says why; going offline disables saving', (
    tester,
  ) async {
    final connectivity = FakeConnectivityService();
    await pumpList(tester, connectivity: connectivity);
    await openSheet(tester, 'Feta');
    await enter(tester, 'Menge', '300');
    connectivity.isOnline = false;
    await tester.pumpAndSettle();

    expect(isOpen(), isTrue);
    expect(tester.widget<PillButton>(saveButton).onPressed, isNull);
    expect(repository.edits, isEmpty);
  });

  group('closing', () {
    Future<void> drag(WidgetTester tester, {double by = 500}) async {
      await tester.drag(
        find.text('Artikel bearbeiten').last,
        Offset(0, by),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
    }

    Future<void> tapOutside(WidgetTester tester) async {
      await tester.tapAt(const Offset(195, 20));
      await tester.pumpAndSettle();
    }

    for (final (name, close) in [
      ('dragging it down', drag),
      ('tapping outside', tapOutside),
    ]) {
      testWidgets('$name closes an unchanged sheet', (tester) async {
        await pumpList(tester);
        await openSheet(tester, 'Feta');
        await close(tester);
        expect(isOpen(), isFalse);
      });

      testWidgets('$name asks with unsaved changes', (tester) async {
        await pumpList(tester);
        await openSheet(tester, 'Feta');
        await enter(tester, 'Notiz', 'mild');
        final before = tester.getTopLeft(picker('Artikel'));
        await close(tester);

        expect(find.text('Änderungen verwerfen?'), findsOneWidget);
        await tapAndSettle(tester, find.text('Weiter bearbeiten'));
        expect(tester.getTopLeft(picker('Artikel')), before);
        expect(text(tester, 'Notiz'), 'mild');

        await close(tester);
        await tapAndSettle(tester, find.text('Verwerfen'));
        expect(isOpen(), isFalse);
        expect(repository.edits, isEmpty);
      });
    }

    testWidgets('a short drag springs back', (tester) async {
      await pumpList(tester);
      await openSheet(tester, 'Feta');
      final before = tester.getTopLeft(picker('Artikel'));
      await drag(tester, by: 60);
      expect(tester.getTopLeft(picker('Artikel')), before);
    });
  });

  testWidgets('the info text shows on demand', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpList(tester);
    await openSheet(tester, 'Feta');
    final info = find.textContaining('Änderungen gelten für den ganzen');
    expect(info, findsNothing);

    final button = find.byTooltip('Hinweis');
    expect(tester.getSize(button).shortestSide, greaterThanOrEqualTo(44));
    expect(tester.getSemantics(button).tooltip, 'Hinweis');
    await tapAndSettle(tester, button);
    expect(info, findsOneWidget);
    await tapAndSettle(tester, button);
    expect(info, findsNothing);
    semantics.dispose();
  });

  testWidgets('"Speichern" stays in view above the keyboard', (tester) async {
    await pumpList(tester, size: const Size(320, 568));
    await openSheet(tester, 'Feta');
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();

    expect(tester.getRect(saveButton).bottom, lessThanOrEqualTo(568 - 260));
    await tester.ensureVisible(picker('Kategorie'));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(picker('Kategorie')).bottom,
      lessThanOrEqualTo(tester.getRect(saveButton).top),
    );
  });

  testWidgets('a food whose name is the plural of the old one can be picked', (
    tester,
  ) async {
    foods.foods.add(const Food(id: 40, name: 'Karotten'));
    await pumpList(tester);
    await openSheet(tester, 'Karotten');
    await pick(tester, 'Artikel', 'Karotten', search: 'karotten');
    await save(tester);
    expect(entries([101, 102]).map((e) => e.food.id).toSet(), {40});
  });

  testWidgets('the note of a food picked by mistake goes with it', (
    tester,
  ) async {
    await pumpList(tester);
    await openSheet(tester, 'Feta');
    await pick(tester, 'Artikel', 'Kreuzkümmel, gemahlen', search: 'kreuz');
    await pick(tester, 'Artikel', 'Reis', search: 'reis');
    expect(text(tester, 'Notiz'), '');
    await save(tester);
    expect(entries([105]).single.food.id, 31);
    expect(foods.created, isEmpty);
  });

  testWidgets('a chosen category is sent even if an entry still has it', (
    tester,
  ) async {
    // Lena moved feta to Vorrat; only her entry has been read again.
    repository.entries.add(
      repository.entries[4].copyWith(
        id: 300,
        food: repository.entries[4].food.copyWith(category: pantry),
        updatedAt: DateTime.utc(2026, 11, 18, 11),
      ),
    );
    await pumpList(tester);
    await openSheet(tester, 'Feta');
    expect(picked(tester, 'Kategorie'), 'Vorrat');
    await pick(tester, 'Kategorie', 'Kühlregal');
    await save(tester);
    expect(repository.categorySets.single, (foodId: 4, category: chilled));
  });

  testWidgets('an amount for entries ticked off meanwhile is not lost '
      'silently', (tester) async {
    await pumpList(tester);
    await openSheet(tester, 'Feta');
    repository.entries.add(
      repository.entries[4].copyWith(id: 300, amount: 100),
    );
    repository.entries[4] = repository.entries[4].copyWith(
      checked: true,
      completedAt: DateTime.utc(2026, 11, 18, 11),
      updatedAt: DateTime.utc(2026, 11, 18, 11),
    );
    await ProviderScope.containerOf(tester.element(picker('Artikel')))
        .read(shoppingListProvider.notifier)
        .refresh();
    await enter(tester, 'Menge', '300');
    await save(tester);
    expect(
      find.text(
        'Feta wurde inzwischen ab- oder wieder angehakt und nicht geändert.',
      ),
      findsOneWidget,
    );
    expect(entries([300]).single.amount, 100);
  });

  testWidgets('nothing can be typed while saving', (tester) async {
    final gate = Completer<void>();
    repository.editGate = gate.future;
    await pumpList(tester);
    await openSheet(tester, 'Feta');
    await tester.tap(field('Notiz'));
    await enter(tester, 'Notiz', 'mild');
    await tester.tap(saveButton);
    await tester.pump();
    await tester.pump();
    expect(tester.testTextInput.isVisible, isFalse);
    gate.complete();
    await tester.pumpAndSettle();
    expect(isOpen(), isFalse);
  });

  for (final (size, keyboard, scale) in [
    (const Size(568, 390), 200.0, 1.0),
    (const Size(320, 568), 260.0, 1.5),
  ]) {
    testWidgets('the fields keep room at $size with text at $scale', (
      tester,
    ) async {
      repository.editFailure = const OfflineFailure();
      await pumpList(tester, size: size);
      await openSheet(tester, 'Feta');
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      await tester.pumpAndSettle();
      await tester.ensureVisible(field('Notiz'));
      await enter(tester, 'Notiz', 'mild');
      final note = tester.getRect(field('Notiz'));
      expect(note.bottom, lessThanOrEqualTo(size.height - keyboard));

      await tester.ensureVisible(saveButton);
      await tester.pumpAndSettle();
      await save(tester);
      // Not cut off, which would fail the test, and the input is kept.
      expect(find.textContaining('Nicht gespeichert.'), findsOneWidget);
      expect(text(tester, 'Notiz'), 'mild');
    });
  }

  group('goldens', skip: goldenSkip, () {
    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets('edit sheet in $name', tags: goldenTags, (tester) async {
        await pumpList(tester, theme: theme, size: phoneSize);
        await openSheet(tester, 'Feta');
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../goldens/shopping_edit_$name.png'),
        );
      });
    }

    testWidgets('with info and an error', tags: goldenTags, (tester) async {
      repository.editFailure = const OfflineFailure();
      await pumpList(tester, theme: lightTheme, size: phoneSize);
      await openSheet(tester, 'Feta');
      await tapAndSettle(tester, find.byTooltip('Hinweis'));
      await enter(tester, 'Notiz', 'mild');
      await save(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../goldens/shopping_edit_info_light.png'),
      );
    });

    testWidgets('item search', tags: goldenTags, (tester) async {
      await pumpList(tester);
      await openSheet(tester, 'Karotten');
      await tapAndSettle(
        tester,
        find
            .descendant(of: picker('Artikel'), matching: find.byType(InkWell))
            .first,
      );
      await tester.enterText(find.byType(TextField).last, 'Bund Karotte');
      await tester.pumpAndSettle(const Duration(milliseconds: 500));
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../goldens/shopping_edit_search_light.png'),
      );
    });

    testWidgets('category picker', tags: goldenTags, (tester) async {
      await pumpList(tester, theme: lightTheme, size: phoneSize);
      await openSheet(tester, 'Feta');
      await tapAndSettle(
        tester,
        find
            .descendant(of: picker('Kategorie'), matching: find.byType(InkWell))
            .first,
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../goldens/shopping_edit_category_light.png'),
      );
    });
  });
}
