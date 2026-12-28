import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/app/router.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/design/components/buttons.dart';
import 'package:yumdoor/design/components/long_press_ink_well.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/models/shopping.dart';
import 'package:yumdoor/domain/models/unit.dart';
import 'package:yumdoor/domain/services/shopping_items.dart';
import 'package:yumdoor/features/editor/editor_field.dart';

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
      note: '',
    ));
    expect(find.text('2 Zitronen auf die Liste gesetzt'), findsOneWidget);
    expect(find.text('Food 20'), findsOneWidget);
    expectReadyForNext(tester);
  });

  testWidgets('a note goes to the entry and shows under the name', (
    tester,
  ) async {
    const line = '4,0 Burger Patties, von Vegetarian Butcher';
    repository.foods[21] = const ShoppingFood(id: 21, name: 'Burger Patties');
    await pumpList(tester);

    await type(tester, line);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(foods.created, ['Burger Patties', 'Einkaufsartikel']);
    expect(units.created, isEmpty);
    expect(repository.addedItems.single.unitId, isNull);
    expect(repository.addedItems.single.foodId, 21);
    expect(repository.addedItems.single.amount, 4.0);
    expect(repository.addedItems.single.note, 'von Vegetarian Butcher');
    expect(find.text('Burger Patties'), findsOneWidget);
    expect(find.text('von Vegetarian Butcher'), findsOneWidget);
    expect(find.text('Burger Patties, von Vegetarian Butcher'), findsNothing);
  });

  testWidgets('an existing food is used, not one with the note in its name', (
    tester,
  ) async {
    // Left from when notes were part of the name.
    foods.foods.addAll(const [
      Food(id: 30, name: 'Gruppe', description: shoppingItemsMarker),
      Food(id: 31, name: 'Karotte, groß', parentId: 30),
    ]);
    repository.entries.clear();
    repository.foods[1] = const ShoppingFood(id: 1, name: 'Karotte');
    await pumpList(tester);

    for (final line in ['2 Karotte, groß', '1 Karotte, klein', 'Karotte']) {
      await type(tester, line);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
    }

    expect(foods.created, isEmpty);
    expect(
      [for (final item in repository.addedItems) (item.foodId, item.note)],
      [(1, 'groß'), (1, 'klein'), (1, '')],
    );
    // Different notes are different rows.
    expect(find.text('Karotte'), findsNWidgets(3));
    expect(find.text('groß'), findsOneWidget);
    expect(find.text('klein'), findsOneWidget);
  });

  testWidgets('picking a suggestion keeps the note typed after it', (
    tester,
  ) async {
    await pumpList(tester);

    await type(tester, '200 g Karott, groß');
    await tester.tap(find.text('Karotte'));
    await tester.pumpAndSettle();

    expect(repository.addedItems.single, (
      foodId: 1,
      amount: 200.0,
      unitId: 5,
      note: 'groß',
    ));
  });

  testWidgets('picking an ingredient with a comma adds no note', (
    tester,
  ) async {
    foods.foods.add(const Food(id: 32, name: 'Kreuzkümmel, gemahlen'));
    await pumpList(tester);

    await type(tester, '200 g Kreuzkümmel, gem');
    await tester.tap(find.text('Kreuzkümmel, gemahlen'));
    await tester.pumpAndSettle();

    expect(repository.addedItems.single, (
      foodId: 32,
      amount: 200.0,
      unitId: 5,
      note: '',
    ));
  });

  testWidgets('a note that is too long is not cut: the line stays', (
    tester,
  ) async {
    await pumpList(tester);
    final line = 'Karotte, ${'x' * 33}';

    await type(tester, line);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(
      find.textContaining('darf höchstens 32 Zeichen haben'),
      findsOneWidget,
    );
    expect(repository.addedItems, isEmpty);
    expect(field(tester).controller.text, line);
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
    expect(find.text('Normalerweise zuhause'), findsOneWidget);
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
      note: '',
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

    expect(repository.addedItems.single, (
      foodId: 1,
      amount: 200.0,
      unitId: 5,
      note: '',
    ));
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

  Finder staplesSwitch() =>
      find.widgetWithText(SwitchListTile, 'Normalerweise zuhause');

  testWidgets('"Normalerweise zuhause" tags the food and leaves the list as '
      'it is, also after a reload', (tester) async {
    await pumpList(tester);

    await openActions(tester, 'Karotten');
    expect(tester.widget<SwitchListTile>(staplesSwitch()).value, isFalse);
    await tester.tap(staplesSwitch());
    await tester.pumpAndSettle();

    expect(foods.foods[0].onHand, isTrue);
    expect(find.text('Zu „Normalerweise zuhause“ hinzugefügt'), findsOneWidget);
    expect(repository.checkCalls, isEmpty);
    expect(repository.deletedIds, isEmpty);
    await tester.fling(find.text('Karotten'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Karotten'), findsOneWidget);
    expect(find.text('Erledigt · 3'), findsOneWidget);

    await openActions(tester, 'Karotten');
    expect(tester.widget<SwitchListTile>(staplesSwitch()).value, isTrue);
    await tester.tap(staplesSwitch());
    await tester.pumpAndSettle();

    expect(foods.foods[0].onHand, isFalse);
    expect(
      find.text('Karotten aus „Normalerweise zuhause“ entfernt'),
      findsOneWidget,
    );
    expect(repository.checkCalls, isEmpty);
  });

  testWidgets('a tag that cannot be saved says why', (tester) async {
    await pumpList(tester);

    await openActions(tester, 'Karotten');
    foods.failure = const ServerFailure();
    await tester.tap(staplesSwitch());
    await tester.pumpAndSettle();

    expect(find.textContaining('„Karotten“ nicht geändert.'), findsOneWidget);
    expect(foods.foods[0].onHand, isFalse);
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

  group('long press', () {
    final sheet = find.text('Artikel bearbeiten');
    Finder sheetField(String label) => find.descendant(
      of: find.byWidgetPredicate((w) => w is EditorField && w.label == label),
      matching: find.byType(TextField),
    );

    testWidgets('on a row edits it and checks nothing off', (tester) async {
      await pumpList(tester);
      await tester.longPress(find.text('Karotten'));
      await tester.pumpAndSettle();

      expect(sheet, findsOneWidget);
      expect(find.widgetWithText(PillButton, 'Speichern'), findsOneWidget);
      expect(repository.checkCalls, isEmpty);
    });

    testWidgets('lights up the row', (tester) async {
      await pumpList(tester);
      final box = find
          .ancestor(
            of: find.text('Feta'),
            matching: find.descendant(
              of: find.byType(LongPressInkWell),
              matching: find.byType(DecoratedBox),
            ),
          )
          .first;
      double alpha() =>
          (tester.widget<DecoratedBox>(box).decoration as BoxDecoration)
              .color!
              .a;
      expect(alpha(), 0);

      final finger = await tester.startGesture(
        tester.getCenter(find.text('Feta')),
      );
      await tester.pump(kLongPressTimeout);
      await tester.pump(const Duration(milliseconds: 1));
      expect(alpha(), greaterThan(0.5));
      await finger.up();
      await tester.pumpAndSettle();
    });

    testWidgets('on a checked row edits it, and it stays checked', (
      tester,
    ) async {
      await pumpList(tester);
      await tester.tap(find.text('Erledigt · 3'));
      await tester.pumpAndSettle();
      final before = repository.entries.singleWhere(
        (e) => e.food.name == 'Milch',
      );
      await tester.longPress(find.text('Milch'));
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);

      await tester.enterText(sheetField('Notiz'), 'frisch');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(PillButton, 'Speichern'));
      await tester.pumpAndSettle();

      final after = repository.entries.singleWhere((e) => e.id == before.id);
      expect(after.note, 'frisch');
      expect(after.checked, isTrue);
      expect(after.completedAt, before.completedAt);
      expect(find.text('Erledigt · 3'), findsOneWidget);
    });

    testWidgets('with a second finger or while scrolling does nothing', (
      tester,
    ) async {
      await pumpList(tester);
      final center = tester.getCenter(find.text('Karotten'));
      final first = await tester.startGesture(center, pointer: 21);
      final second = await tester.startGesture(
        tester.getCenter(find.text('Feta')),
        pointer: 22,
      );
      await tester.pump(kLongPressTimeout * 2);
      await first.up();
      await second.up();
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);

      final finger = await tester.startGesture(center);
      await finger.moveBy(const Offset(0, 40));
      await tester.pump(kLongPressTimeout * 2);
      await finger.up();
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(repository.checkCalls, isEmpty);
    });

    testWidgets('offline says why nothing happens', (tester) async {
      await pumpList(
        tester,
        connectivity: FakeConnectivityService(isOnline: false),
      );
      await tester.longPress(find.text('Feta'));
      await tester.pumpAndSettle();

      expect(sheet, findsNothing);
      expect(
        find.textContaining('Offline kannst du nichts ändern'),
        findsOneWidget,
      );
    });

    TextField input(WidgetTester tester, String label) =>
        tester.widget<TextField>(sheetField(label));

    testWidgets('on a suggestion opens it filled in and adds it only with '
        'the button', (tester) async {
      await pumpList(tester);
      await type(tester, '200 g Zitro');
      await tester.longPress(find.text('Zitrone'));
      await tester.pumpAndSettle();

      expect(sheet, findsOneWidget);
      expect(repository.addedItems, isEmpty);
      expect(input(tester, 'Menge').controller!.text, '200');
      expect(find.text('g'), findsOneWidget);
      expect(find.text('Zitrone'), findsWidgets);

      // Closing adds nothing and keeps what was typed.
      Navigator.of(tester.element(sheet)).pop();
      await tester.pumpAndSettle();
      expect(repository.addedItems, isEmpty);
      expect(field(tester).controller.text, '200 g Zitro');

      await tester.longPress(find.text('Zitrone'));
      await tester.pumpAndSettle();
      await tester.enterText(sheetField('Notiz'), 'bio');
      await tester.pumpAndSettle();
      await tester.tap(addButton.last);
      await tester.pumpAndSettle();

      expect(sheet, findsNothing);
      expect(repository.addedItems.single, (
        foodId: 20,
        amount: 200.0,
        unitId: 5,
        note: 'bio',
      ));
      expect(find.text('Zitrone, bio auf die Liste gesetzt'), findsOneWidget);
      expect(field(tester).controller.text, '');
    });

    testWidgets('carries over a typed note and an unknown word', (
      tester,
    ) async {
      await pumpList(tester);
      await type(tester, '2 dicke Zitro, bio');
      await tester.longPress(find.text('Zitrone'));
      await tester.pumpAndSettle();

      expect(input(tester, 'Menge').controller!.text, '2');
      expect(input(tester, 'Notiz').controller!.text, 'dicke, bio');
    });

    testWidgets('an unchanged suggestion is added as typed; a failure keeps '
        'the sheet open', (tester) async {
      repository.editFailure = const OfflineFailure();
      await pumpList(tester);
      await type(tester, 'Zitro');
      await tester.longPress(find.text('Zitrone'));
      await tester.pumpAndSettle();
      await tester.tap(addButton.last);
      await tester.pumpAndSettle();
      expect(find.textContaining('Nicht hinzugefügt.'), findsOneWidget);

      repository.editFailure = null;
      await tester.tap(addButton.last);
      await tester.pumpAndSettle();
      expect(repository.addedItems.single, (
        foodId: 20,
        amount: 0.0,
        unitId: null,
        note: '',
      ));
    });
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
    expect(find.text('Normalerweise zuhause'), findsNothing);
    expect(find.text('Kein Lebensmittel'), findsNothing);
    expect(
      find.textContaining('Offline kannst du nichts ändern'),
      findsOneWidget,
    );
    expect(foods.created, isEmpty);
    expect(repository.addedItems, isEmpty);
  });
}
