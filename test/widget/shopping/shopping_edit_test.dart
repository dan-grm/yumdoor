import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/app/router.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/design/components/buttons.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/models/shopping.dart';
import 'package:yumdoor/domain/models/unit.dart';
import 'package:yumdoor/domain/services/shopping_items.dart';
import 'package:yumdoor/features/shopping/shopping_providers.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/fake_book_user_repositories.dart';
import '../../fakes/fake_connectivity_service.dart';
import '../../fakes/fake_food_keyword_repositories.dart';
import '../../fakes/fake_shopping_repository.dart';
import '../../fixtures/shopping.dart';
import '../fonts.dart';
import '../harness.dart';

void main() {
  setUpAll(loadBundledFonts);

  late FakeShoppingRepository repository;
  late FakeFoodRepository foods;
  late FakeUnitRepository units;

  setUp(() {
    repository = FakeShoppingRepository(entries: mockupShoppingList());
    foods = FakeFoodRepository(const [
      Food(id: 1, name: 'Karotte'),
      Food(id: 20, name: 'Zitrone', pluralName: 'Zitronen'),
    ]);
    units = FakeUnitRepository(const [Unit(id: 5, name: 'g')]);
  });

  Future<void> pumpList(
    WidgetTester tester, {
    FakeConnectivityService? connectivity,
    double width = 390,
  }) => pumpRoutes(
    tester,
    location: '/shopping',
    size: Size(width, 1400),
    overrides: [
      ...appOverrides(
        shopping: repository,
        foods: foods,
        units: units,
        connectivity: connectivity,
        tokenStore: loggedInTokenStore(),
        users: FakeUserRepository(const [anna, lena], anna.id),
      ),
      clockProvider.overrideWithValue(() => DateTime(2026, 11, 18, 12)),
    ],
    routes: [tabsRoute()],
  );

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pumpAndSettle();
  }

  Future<void> openActions(WidgetTester tester, String name) async {
    await tester.tap(find.byTooltip('Mehr zu $name'));
    await tester.pumpAndSettle();
  }

  EditableText field(WidgetTester tester) =>
      tester.widget<EditableText>(find.byType(EditableText));

  /// The field is empty and focused, with the keyboard open.
  void expectReadyForNext(WidgetTester tester) {
    expect(field(tester).controller.text, '');
    expect(field(tester).focusNode.hasFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
  }

  final addButton = find.widgetWithText(PillButton, 'Hinzufügen');
  PillButtonKind buttonKind(WidgetTester tester) =>
      tester.widget<PillButton>(addButton).kind;

  testWidgets('the button adds the line and is ready for the next', (
    tester,
  ) async {
    await pumpList(tester);
    expect(buttonKind(tester), PillButtonKind.subdued);
    final before = tester.getRect(addButton);

    await tester.tap(find.byType(TextField));
    await type(tester, '2 Zitronen');
    expect(buttonKind(tester), PillButtonKind.accent);
    expect(tester.getRect(addButton), before);
    await tester.tap(addButton);
    await tester.pumpAndSettle();

    expect(repository.addedItems.single.foodId, 20);
    expectReadyForNext(tester);
    expect(buttonKind(tester), PillButtonKind.subdued);

    await type(tester, '200 g Karotte');
    await tester.tap(addButton);
    await tester.pumpAndSettle();
    expect(repository.addedItems, hasLength(2));
    expectReadyForNext(tester);
  });

  testWidgets('the next item can be typed and added while one is added', (
    tester,
  ) async {
    final gate = Completer<void>();
    repository.addGate = gate.future;
    await pumpList(tester);

    await type(tester, '2 Zitronen');
    await tester.tap(addButton);
    await tester.pump();
    expectReadyForNext(tester);
    await type(tester, '3 Karotte');
    await tester.tap(addButton);
    await tester.pump();
    await type(tester, 'Mil');
    expect(repository.addedItems, isEmpty);

    gate.complete();
    await tester.pumpAndSettle();
    expect(repository.addedItems.map((item) => item.foodId), [20, 1]);
    expect(field(tester).controller.text, 'Mil');
  });

  testWidgets('a failed line does not replace what is typed meanwhile', (
    tester,
  ) async {
    final gate = Completer<void>();
    repository
      ..addGate = gate.future
      ..editFailure = const OfflineFailure();
    await pumpList(tester);

    await type(tester, '2 Zitronen');
    await tester.tap(addButton);
    await tester.pump();
    await type(tester, 'Mil');
    gate.complete();
    await tester.pumpAndSettle();

    expect(field(tester).controller.text, 'Mil');
    expect(
      find.textContaining('„2 Zitronen“ nicht hinzugefügt.'),
      findsOneWidget,
    );
  });

  testWidgets('the button of an empty field focuses it and adds nothing', (
    tester,
  ) async {
    await pumpList(tester);

    await tester.tap(addButton);
    await tester.pumpAndSettle();
    expectReadyForNext(tester);

    await type(tester, '   ');
    expect(buttonKind(tester), PillButtonKind.subdued);
    await tester.tap(addButton);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(repository.addedItems, isEmpty);
    expect(field(tester).focusNode.hasFocus, isTrue);
  });

  testWidgets('the button is reachable and usable with the keyboard', (
    tester,
  ) async {
    await pumpList(tester);
    await tester.tap(find.byType(TextField));
    await type(tester, '2 Zitronen');

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(
      Focus.of(tester.element(find.text('Hinzufügen'))).hasPrimaryFocus,
      isTrue,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(repository.addedItems.single.foodId, 20);
    expectReadyForNext(tester);
  });

  for (final (width, scale) in [(320.0, 1.0), (320.0, 2.0), (390.0, 1.5)]) {
    testWidgets('the add button fits at $width px with text at $scale', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final semantics = tester.ensureSemantics();
      await pumpList(tester, width: width);

      final button = tester.getRect(addButton);
      final input = tester.getRect(find.byType(TextField));
      expect(input.height, greaterThanOrEqualTo(56));
      expect(button.height, greaterThanOrEqualTo(44));
      expect(button.width, greaterThanOrEqualTo(44));
      expect(input.contains(button.topLeft), isTrue);
      expect(input.contains(button.bottomRight), isTrue);
      expect(button.width, lessThanOrEqualTo(input.width / 2));
      expect(find.bySemanticsLabel('Artikel hinzufügen'), findsOneWidget);
      expect(
        tester.getSemantics(addButton),
        isSemantics(isButton: true, label: 'Hinzufügen'),
      );
      semantics.dispose();
    });
  }

  testWidgets('adds a typed line, split in the app', (tester) async {
    await pumpList(tester);

    await type(tester, '2 Zitronen');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(foods.created, ['Zitronen']);
    expect(repository.addedItems.single, (
      foodId: 20,
      amount: 2.0,
      unitId: null,
    ));
    expect(find.text('2 Zitronen auf die Liste gesetzt'), findsOneWidget);
    expect(find.text('Food 20'), findsOneWidget);
    expectReadyForNext(tester);
  });

  testWidgets('a note goes into the food name and shows under the name', (
    tester,
  ) async {
    const line = '4,0 Burger Patties, von Vegetarian Butcher';
    repository.foods[21] = const ShoppingFood(
      id: 21,
      name: 'Burger Patties, von Vegetarian Butcher',
    );
    await pumpList(tester);

    await type(tester, line);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(foods.created, [
      'Burger Patties, von Vegetarian Butcher',
      'Einkaufsartikel',
    ]);
    expect(units.created, isEmpty);
    expect(repository.addedItems.single.unitId, isNull);
    expect(repository.addedItems.single.foodId, 21);
    expect(repository.addedItems.single.amount, 4.0);
    expect(find.text('Burger Patties'), findsOneWidget);
    expect(find.text('von Vegetarian Butcher'), findsOneWidget);
    expect(find.text('Burger Patties, von Vegetarian Butcher'), findsNothing);
  });

  testWidgets('an existing unit is used, none is ever created', (tester) async {
    await pumpList(tester);

    await type(tester, '200 g Mehl');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(foods.created, ['Mehl', 'Einkaufsartikel']);
    expect(units.created, isEmpty);
    expect(repository.addedItems.single.amount, 200.0);
    expect(repository.addedItems.single.unitId, 5);
  });

  Food shoppingGroup() => foods.foods.singleWhere(ShoppingItems.isGroup);

  testWidgets('adding "Oropax" creates it in the shopping items group', (
    tester,
  ) async {
    await pumpList(tester);

    await type(tester, 'Oropax');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    final group = shoppingGroup();
    expect(group.name, 'Einkaufsartikel');
    expect(group.parentId, isNull);
    final oropax = foods.foods.singleWhere((f) => f.name == 'Oropax');
    expect(oropax.parentId, group.id);
    expect(repository.addedItems.single.foodId, oropax.id);
    expect(find.text('Oropax auf die Liste gesetzt'), findsOneWidget);

    // Next time the same food, which the list still suggests.
    await type(tester, 'Oro');
    expect(find.text('Oropax'), findsOneWidget);
    await type(tester, 'oropax');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(repository.addedItems.last.foodId, oropax.id);
    expect(foods.foods.where((f) => f.name == 'Oropax'), hasLength(1));
    expect(foods.foods.where(ShoppingItems.isGroup), hasLength(1));
  });

  testWidgets('"Kein Lebensmittel" moves the food into the group', (
    tester,
  ) async {
    foods.foods.add(const Food(id: 5, name: 'Parmesan'));
    await pumpList(tester);

    await openActions(tester, 'Parmesan');
    await tester.tap(find.text('Kein Lebensmittel'));
    await tester.pumpAndSettle();

    final group = shoppingGroup();
    expect(foods.moves.single, (foodId: 5, parentId: group.id));
    expect(
      find.text(
        'Parmesan ist jetzt ein Einkaufsartikel und erscheint nicht mehr bei den '
        'Zutaten',
      ),
      findsOneWidget,
    );
    // The row stays as it is.
    expect(find.text('Parmesan'), findsOneWidget);

    // Not offered again.
    await openActions(tester, 'Parmesan');
    expect(find.text('Kein Lebensmittel'), findsNothing);
  });

  testWidgets('"Kein Lebensmittel" is not offered for a food in a recipe', (
    tester,
  ) async {
    foods.foods.add(const Food(id: 4, name: 'Feta'));
    foods.inRecipes.add(4);
    await pumpList(tester);

    await openActions(tester, 'Feta');

    expect(find.text('Kein Lebensmittel'), findsNothing);
    expect(
      find.text(
        '„Feta“ steht in Rezepten und bleibt deshalb ein Lebensmittel.',
      ),
      findsOneWidget,
    );
    expect(find.text('Habe ich da'), findsOneWidget);
  });

  testWidgets('a failed "Kein Lebensmittel" says why', (tester) async {
    foods.foods.add(const Food(id: 5, name: 'Parmesan'));
    await pumpList(tester);

    await openActions(tester, 'Parmesan');
    foods.failure = const ServerFailure();
    await tester.tap(find.text('Kein Lebensmittel'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Parmesan bleibt ein Lebensmittel.'),
      findsOneWidget,
    );
    expect(foods.moves, isEmpty);
  });

  testWidgets('picking a suggestion adds it, keeping amount and focus', (
    tester,
  ) async {
    await pumpList(tester);

    await tester.tap(find.byType(TextField));
    await type(tester, '2 Zitr');
    expect(find.text('Zitrone'), findsOneWidget);
    await tester.tap(find.text('Zitrone'));
    await tester.pumpAndSettle();

    expect(repository.addedItems.single, (
      foodId: 20,
      amount: 2.0,
      unitId: null,
    ));
    // Nothing is created: the food exists.
    expect(foods.created, isEmpty);
    // The field is empty and still focused, so the keyboard stays open.
    expectReadyForNext(tester);
    expect(find.text('Zitrone'), findsNothing);
  });

  testWidgets('picking a suggestion keeps the unit typed before it', (
    tester,
  ) async {
    await pumpList(tester);

    await type(tester, '200 g Kar');
    await tester.tap(find.text('Karotte'));
    await tester.pumpAndSettle();

    expect(repository.addedItems.single, (foodId: 1, amount: 200.0, unitId: 5));
  });

  testWidgets('a line without a food says so and keeps the text', (
    tester,
  ) async {
    await pumpList(tester);

    await type(tester, '2');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.textContaining('habe ich nicht verstanden'), findsOneWidget);
    expect(repository.addedItems, isEmpty);
    expect(find.widgetWithText(TextField, '2'), findsOneWidget);
  });

  testWidgets('a failed add says why', (tester) async {
    repository.editFailure = const OfflineFailure();
    await pumpList(tester);

    await type(tester, '2 Zitronen');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(
      find.textContaining('„2 Zitronen“ nicht hinzugefügt.'),
      findsOneWidget,
    );
    expect(field(tester).controller.text, '2 Zitronen');
  });

  testWidgets('"Habe ich da" marks the food on hand and checks the row off', (
    tester,
  ) async {
    await pumpList(tester);

    await openActions(tester, 'Karotten');
    await tester.tap(find.text('Habe ich da'));
    await tester.pumpAndSettle();

    expect(foods.foods[0].onHand, isTrue);
    expect(repository.checkCalls.single.ids, {101, 102});
    expect(repository.checkCalls.single.checked, isTrue);
    expect(find.text('Karotten ist als vorrätig markiert'), findsOneWidget);
    expect(find.text('Erledigt · 4'), findsOneWidget);
  });

  testWidgets('deleting a row removes its entries, undo brings them back', (
    tester,
  ) async {
    repository.foods[1] = const ShoppingFood(
      id: 1,
      name: 'Karotte',
      pluralName: 'Karotten',
      category: produce,
    );
    await pumpList(tester);

    await openActions(tester, 'Karotten');
    await tester.tap(find.text('Löschen'));
    await tester.pumpAndSettle();

    expect(repository.deletedIds, unorderedEquals([101, 102]));
    expect(find.text('Karotten'), findsNothing);
    expect(find.text('Karotten gelöscht'), findsOneWidget);

    await tester.tap(find.text('Rückgängig'));
    await tester.pumpAndSettle();

    expect(repository.addedItems.map((i) => i.foodId), [1, 1]);
    expect(find.text('Karotten'), findsOneWidget);
  });

  testWidgets('renames a row for the household', (tester) async {
    await pumpList(tester);

    await openActions(tester, 'Karotten');
    await tester.tap(find.text('Umbenennen'));
    await tester.pumpAndSettle();
    // Starts with the food's name.
    expect(find.widgetWithText(TextField, 'Karotte'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Karotte'),
      ' Bio-Karotten ',
    );
    await tester.tap(find.widgetWithText(TextButton, 'Umbenennen'));
    await tester.pumpAndSettle();

    expect(repository.renamed.single.ids, [101, 102]);
    expect(repository.renamed.single.name, 'Bio-Karotten');
    // A name the space doesn't have becomes a shopping item.
    expect(
      foods.foods.singleWhere((f) => f.name == 'Bio-Karotten').parentId,
      shoppingGroup().id,
    );
    expect(find.text('Karotten heißt jetzt Bio-Karotten'), findsOneWidget);
    expect(find.text('Bio-Karotten'), findsOneWidget);
    expect(find.text('1,1 kg'), findsOneWidget);
    // In the same category, at its place by name.
    expect(
      tester.getTopLeft(find.text('Bio-Karotten')).dy,
      lessThan(tester.getTopLeft(find.text('Hokkaido-Kürbis')).dy),
    );
  });

  testWidgets('renaming to a food Tandoor has names it as Tandoor writes it', (
    tester,
  ) async {
    repository.foods[30] = const ShoppingFood(id: 30, name: 'Schafskäse');
    await pumpList(tester);

    await openActions(tester, 'Feta');
    await tester.tap(find.text('Umbenennen'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'schafskäse');
    await tester.tap(find.widgetWithText(TextButton, 'Umbenennen'));
    await tester.pumpAndSettle();

    expect(find.text('Feta heißt jetzt Schafskäse'), findsOneWidget);
    expect(find.text('Schafskäse'), findsOneWidget);
  });

  testWidgets('the same name in another case or the plural changes nothing', (
    tester,
  ) async {
    await pumpList(tester);

    for (final same in ['karotte', 'KAROTTEN']) {
      await openActions(tester, 'Karotten');
      await tester.tap(find.text('Umbenennen'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, same);
      await tester.tap(find.widgetWithText(TextButton, 'Umbenennen'));
      await tester.pumpAndSettle();
    }

    expect(repository.renamed, isEmpty);
    expect(find.textContaining('heißt jetzt'), findsNothing);
    expect(find.textContaining('Karotten ist unverändert'), findsOneWidget);
  });

  testWidgets('a row ticked off while renaming is not renamed', (tester) async {
    await pumpList(tester);
    await openActions(tester, 'Feta');
    await tester.tap(find.text('Umbenennen'));
    await tester.pumpAndSettle();

    // Lena buys it meanwhile; the list hears of it.
    repository.entries[4] = repository.entries[4].copyWith(
      checked: true,
      completedAt: DateTime.utc(2026, 11, 18, 11),
      updatedAt: DateTime.utc(2026, 11, 18, 11),
    );
    await ProviderScope.containerOf(tester.element(find.byType(TextField).last))
        .read(shoppingListProvider.notifier)
        .refresh();
    await tester.enterText(find.byType(TextField).last, 'Schafskäse');
    await tester.tap(find.widgetWithText(TextButton, 'Umbenennen'));
    await tester.pumpAndSettle();

    expect(repository.renamed, isEmpty);
    expect(
      find.text('Feta ist inzwischen abgehakt und wurde nicht umbenannt.'),
      findsOneWidget,
    );
  });

  testWidgets('renames the item in every unit', (tester) async {
    repository.entries.add(
      repository.entries[0].copyWith(id: 301, unit: null, amount: 3),
    );
    await pumpList(tester);
    // Two rows: in kg, and without a unit.
    expect(find.text('Karotten'), findsNWidgets(2));

    await tester.tap(find.byTooltip('Mehr zu Karotten').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Umbenennen'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Bio-Karotten');
    await tester.tap(find.widgetWithText(TextButton, 'Umbenennen'));
    await tester.pumpAndSettle();

    expect(repository.renamed.single.ids, unorderedEquals([101, 102, 301]));
    expect(find.text('Bio-Karotten'), findsNWidgets(2));
  });

  testWidgets('renames what merged into the row while the dialog was open', (
    tester,
  ) async {
    await pumpList(tester);
    await openActions(tester, 'Feta');
    await tester.tap(find.text('Umbenennen'));
    await tester.pumpAndSettle();

    // Lena adds more feta meanwhile; the list hears of it.
    repository.entries.add(
      repository.entries[4].copyWith(id: 300, amount: 100),
    );
    await ProviderScope.containerOf(tester.element(find.byType(TextField).last))
        .read(shoppingListProvider.notifier)
        .refresh();
    await tester.enterText(find.byType(TextField).last, 'Schafskäse');
    await tester.tap(find.widgetWithText(TextButton, 'Umbenennen'));
    await tester.pumpAndSettle();

    expect(repository.renamed.single.ids, unorderedEquals([105, 300]));
    expect(find.text('300 g'), findsOneWidget);
  });

  testWidgets('renaming refuses a name longer than Tandoor stores', (
    tester,
  ) async {
    await pumpList(tester);
    await openActions(tester, 'Feta');
    await tester.tap(find.text('Umbenennen'));
    await tester.pumpAndSettle();

    // 100 characters as shown, 200 code points.
    await tester.enterText(find.byType(TextField).last, 'é' * 100);
    await tester.tap(find.widgetWithText(TextButton, 'Umbenennen'));
    await tester.pumpAndSettle();

    expect(find.text('Höchstens 128 Zeichen.'), findsOneWidget);
    expect(repository.renamed, isEmpty);
  });

  testWidgets('renaming needs a name; cancelling changes nothing', (
    tester,
  ) async {
    await pumpList(tester);

    await openActions(tester, 'Feta');
    await tester.tap(find.text('Umbenennen'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '   ');
    await tester.tap(find.widgetWithText(TextButton, 'Umbenennen'));
    await tester.pumpAndSettle();
    expect(find.text('Gib einen Namen ein.'), findsOneWidget);

    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle();
    expect(repository.renamed, isEmpty);
    expect(find.text('Feta'), findsOneWidget);
  });

  testWidgets('a failed rename keeps the name and says why', (tester) async {
    repository.editFailure = const OfflineFailure();
    await pumpList(tester);

    await openActions(tester, 'Feta');
    await tester.tap(find.text('Umbenennen'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Schafskäse');
    await tester.tap(find.widgetWithText(TextButton, 'Umbenennen'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Feta nicht umbenannt.'), findsOneWidget);
    expect(find.text('Feta'), findsOneWidget);
  });

  testWidgets('checked-off rows cannot be renamed', (tester) async {
    await pumpList(tester);
    await tester.tap(find.text('Erledigt · 3'));
    await tester.pumpAndSettle();

    await openActions(tester, 'Milch');
    expect(find.text('Umbenennen'), findsNothing);
    expect(find.text('Löschen'), findsOneWidget);
  });

  testWidgets('a long press selects rows, which are deleted together', (
    tester,
  ) async {
    await pumpList(tester);

    await tester.longPress(find.text('Karotten'));
    await tester.pumpAndSettle();
    expect(find.text('1 ausgewählt'), findsOneWidget);
    expect(find.text('Einkaufsliste'), findsNothing);
    // The rows' own actions are away while selecting.
    expect(find.byTooltip('Mehr zu Feta'), findsNothing);

    // A tap selects instead of checking off.
    await tester.tap(find.text('Feta'));
    await tester.pumpAndSettle();
    expect(find.text('2 ausgewählt'), findsOneWidget);
    expect(repository.checkCalls, isEmpty);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Feta auswählen')),
      isSemantics(isChecked: true),
    );

    await tester.tap(find.byTooltip('Ausgewählte löschen'));
    await tester.pumpAndSettle();

    expect(repository.deletedIds, unorderedEquals([101, 102, 105]));
    expect(find.text('Karotten'), findsNothing);
    expect(find.text('Feta'), findsNothing);
    expect(find.text('2 Artikel gelöscht'), findsOneWidget);
    // The selection is over.
    expect(find.text('Einkaufsliste'), findsOneWidget);

    await tester.tap(find.text('Rückgängig'));
    await tester.pumpAndSettle();
    expect(
      repository.addedItems.map((i) => i.foodId),
      unorderedEquals([1, 1, 4]),
    );
  });

  testWidgets('selecting from the heading; a second tap unselects, '
      'closing keeps everything', (tester) async {
    await pumpList(tester);

    await tester.tap(find.byTooltip('Mehrere auswählen'));
    await tester.pumpAndSettle();
    expect(find.text('0 ausgewählt'), findsOneWidget);
    // Nothing to delete yet.
    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, Icons.delete_outline_rounded),
          )
          .onPressed,
      isNull,
    );

    await tester.tap(find.text('Feta'));
    await tester.pumpAndSettle();
    expect(find.text('1 ausgewählt'), findsOneWidget);
    await tester.tap(find.text('Feta'));
    await tester.pumpAndSettle();
    expect(find.text('0 ausgewählt'), findsOneWidget);

    await tester.tap(find.byTooltip('Auswahl beenden'));
    await tester.pumpAndSettle();
    expect(find.text('Einkaufsliste'), findsOneWidget);
    expect(repository.deletedIds, isEmpty);
    expect(repository.checkCalls, isEmpty);
    // Tapping checks off again.
    await tester.tap(find.text('Feta'));
    await tester.pump();
    expect(repository.checkCalls.single.ids, {105});
  });

  testWidgets('a failed delete of the selection keeps it and says why', (
    tester,
  ) async {
    repository.editFailure = const OfflineFailure();
    await pumpList(tester);

    await tester.longPress(find.text('Feta'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ausgewählte löschen'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Nicht alles gelöscht.'), findsOneWidget);
    expect(find.text('1 ausgewählt'), findsOneWidget);
    expect(find.text('Feta'), findsOneWidget);
  });

  testWidgets('a selected row that someone else partly ticks off stays one '
      'selected row', (tester) async {
    await pumpList(tester);
    await tester.longPress(find.text('Karotten'));
    await tester.pumpAndSettle();

    // Lena buys the carrots for one of the two recipes.
    repository.entries[0] = repository.entries[0].copyWith(
      checked: true,
      completedAt: DateTime.utc(2026, 11, 18, 11),
      updatedAt: DateTime.utc(2026, 11, 18, 11),
    );
    await tester.fling(find.text('Feta'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Erledigt · 4'));
    await tester.pumpAndSettle();

    expect(find.text('1 ausgewählt'), findsOneWidget);
    await tester.tap(find.byTooltip('Ausgewählte löschen'));
    await tester.pumpAndSettle();
    // Only what is still to buy.
    expect(repository.deletedIds, [102]);
  });

  testWidgets('closing "Erledigt" takes its rows out of the selection', (
    tester,
  ) async {
    await pumpList(tester);
    await tester.tap(find.text('Erledigt · 3'));
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Milch'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Feta'));
    await tester.pumpAndSettle();
    expect(find.text('2 ausgewählt'), findsOneWidget);

    await tester.tap(find.text('Erledigt · 3'));
    await tester.pumpAndSettle();
    expect(find.text('1 ausgewählt'), findsOneWidget);
    await tester.tap(find.text('Erledigt · 3'));
    await tester.pumpAndSettle();
    expect(find.text('1 ausgewählt'), findsOneWidget);

    await tester.tap(find.byTooltip('Ausgewählte löschen'));
    await tester.pumpAndSettle();
    expect(repository.deletedIds, [105]);
  });

  testWidgets('offline, deleting the selection is disabled and says why', (
    tester,
  ) async {
    await pumpList(
      tester,
      connectivity: FakeConnectivityService(isOnline: false),
    );

    await tester.longPress(find.text('Feta'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ausgewählte löschen'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Offline kannst du nichts ändern'),
      findsOneWidget,
    );
    expect(repository.deletedIds, isEmpty);
    expect(find.text('Feta'), findsOneWidget);
  });

  testWidgets('a failed delete keeps the row and says why', (tester) async {
    repository.editFailure = const OfflineFailure();
    await pumpList(tester);

    await openActions(tester, 'Feta');
    await tester.tap(find.text('Löschen'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Feta nicht gelöscht.'), findsOneWidget);
    expect(find.text('Feta'), findsOneWidget);
  });

  testWidgets('offline, adding and row actions are disabled and say why', (
    tester,
  ) async {
    await pumpList(
      tester,
      connectivity: FakeConnectivityService(isOnline: false),
    );

    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Offline kannst du nichts ändern'),
      findsOneWidget,
    );

    await openActions(tester, 'Feta');
    expect(find.text('Habe ich da'), findsNothing);
    expect(find.text('Kein Lebensmittel'), findsNothing);
    expect(
      find.textContaining('Offline kannst du nichts ändern'),
      findsOneWidget,
    );
    expect(foods.created, isEmpty);
    expect(repository.addedItems, isEmpty);
  });
}
