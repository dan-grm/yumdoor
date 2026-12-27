import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:yumdoor/app/router.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/design/components/buttons.dart';
import 'package:yumdoor/design/design.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/models/shopping.dart';
import 'package:yumdoor/features/shopping/staples_screen.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/fake_connectivity_service.dart';
import '../../fakes/fake_food_keyword_repositories.dart';
import '../../fakes/fake_shopping_repository.dart';
import '../../fixtures/shopping.dart';
import '../fonts.dart';
import '../golden.dart';
import '../harness.dart';

void main() {
  setUpAll(loadBundledFonts);

  const dry = SupermarketCategory(id: 5, name: 'Trockenwaren');
  late FakeFoodRepository foods;
  late FakeShoppingRepository shopping;

  setUp(() {
    shopping = FakeShoppingRepository(entries: mockupShoppingList());
    foods = FakeFoodRepository(const [
      Food(id: 1, name: 'Karotte', pluralName: 'Karotten', onHand: true),
      Food(id: 50, name: 'Salz', onHand: true),
      Food(id: 51, name: 'Mehl', category: dry, onHand: true),
      Food(id: 52, name: 'Couscous', category: dry, onHand: true),
      Food(id: 53, name: 'Mehlbutter'),
      Food(id: 54, name: 'Maismehl'),
    ]);
  });

  Future<void> pump(
    WidgetTester tester, {
    ThemeData? theme,
    FakeConnectivityService? connectivity,
  }) => pumpRoutes(
    tester,
    location: staplesPath,
    theme: theme,
    size: phoneSize,
    overrides: appOverrides(
      tokenStore: loggedInTokenStore(),
      shopping: shopping,
      foods: foods,
      connectivity: connectivity,
    ),
    routes: [
      tabsRoute(),
      GoRoute(
        path: staplesPath,
        builder: (context, state) => const StaplesScreen(),
      ),
    ],
  );

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pumpAndSettle();
  }

  Food food(int id) => foods.foods.singleWhere((food) => food.id == id);

  testWidgets('groups by category, alphabetically, without the others', (
    tester,
  ) async {
    await pump(tester);

    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('TROCKENWAREN'), lessThan(top('Couscous')));
    expect(top('Couscous'), lessThan(top('Mehl')));
    expect(top('Mehl'), lessThan(top('SONSTIGES')));
    expect(top('Karotte'), lessThan(top('Salz')));
    expect(find.text('Mehlbutter'), findsNothing);
    for (final button in tester.widgetList(find.byType(IconButton))) {
      expect(
        tester.getSize(find.byWidget(button)).shortestSide,
        greaterThanOrEqualTo(44),
      );
    }
  });

  testWidgets('loads every page', (tester) async {
    foods.foods.addAll([
      for (var i = 0; i < 250; i++) Food(id: 1000 + i, name: 'Zutat $i'),
      const Food(id: 2000, name: 'Zimt', onHand: true),
    ]);
    await pump(tester);

    expect(find.text('Zimt'), findsOneWidget);
  });

  testWidgets('the (i) explains it', (tester) async {
    await pump(tester);
    const info =
        'Diese Dinge habt ihr normalerweise zuhause. Bei Rezepten '
        'werden sie nicht automatisch eingekauft.';
    expect(find.text(info), findsNothing);

    await tap(tester, find.byTooltip('Erklärung'));
    expect(find.text(info), findsOneWidget);
  });

  testWidgets('the search offers foods to add', (tester) async {
    await pump(tester);
    await search(tester, 'mehl');

    expect(find.text('Mehl'), findsOneWidget);
    expect(find.text('Salz'), findsNothing);
    // Mehl exists, so it isn't created again.
    expect(find.textContaining('neu anlegen'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Mehlbutter')).dy,
      lessThan(tester.getTopLeft(find.text('Maismehl')).dy),
    );

    await tap(tester, find.text('Mehlbutter'));

    expect(food(53).onHand, isTrue);
    expect(find.text('Zu „Normalerweise zuhause“ hinzugefügt'), findsOneWidget);
    // The search is over and shows it among the others.
    expect(find.text('Mehlbutter'), findsOneWidget);
    expect(find.text('Salz'), findsOneWidget);
  });

  testWidgets('a food Tandoor does not have is created', (tester) async {
    await pump(tester);
    await search(tester, 'Zimt');
    await tap(tester, find.text('„Zimt“ neu anlegen'));

    expect(foods.created, ['Zimt']);
    expect(foods.foods.last.onHand, isTrue);
    expect(find.text('Zimt'), findsOneWidget);
  });

  testWidgets('✕ removes the tag only, with undo', (tester) async {
    await pump(tester);
    await tap(
      tester,
      find.byTooltip('Karotte aus „Normalerweise zuhause“ entfernen'),
    );

    expect(food(1).onHand, isFalse);
    expect(find.text('Karotte'), findsNothing);
    expect(shopping.deletedIds, isEmpty);
    expect(shopping.checkCalls, isEmpty);

    await tap(tester, find.text('Rückgängig'));
    expect(food(1).onHand, isTrue);
    expect(find.text('Karotte'), findsOneWidget);
  });

  testWidgets('undo works after leaving the page', (tester) async {
    await pump(tester);
    await tap(
      tester,
      find.byTooltip('Karotte aus „Normalerweise zuhause“ entfernen'),
    );
    await tap(tester, find.byTooltip('Zurück'));
    expect(find.byType(StaplesScreen), findsNothing);
    await tap(tester, find.text('Rückgängig'));

    expect(food(1).onHand, isTrue);
    expect(find.textContaining('nicht geändert'), findsNothing);
  });

  testWidgets('a failed change says why and is taken back', (tester) async {
    await pump(tester);
    foods.failure = const ServerFailure();
    await tap(
      tester,
      find.byTooltip('Salz aus „Normalerweise zuhause“ entfernen'),
    );

    expect(find.textContaining('„Salz“ nicht geändert.'), findsOneWidget);
    expect(find.text('Salz'), findsOneWidget);
  });

  testWidgets('the cart puts a food on the list once and keeps the tag', (
    tester,
  ) async {
    await pump(tester);
    final cart = find.byTooltip('Mehl auf die Einkaufsliste setzen');
    final gate = Completer<void>();
    shopping.addGate = gate.future;
    await tester.tap(cart);
    await tester.pump();
    await tester.tap(cart);
    gate.complete();
    await tester.pumpAndSettle();

    expect(shopping.addedItems.single.foodId, 51);
    expect(shopping.addedItems.single.amount, 0);
    expect(food(51).onHand, isTrue);
    expect(find.text('Mehl auf die Liste gesetzt'), findsOneWidget);

    await tap(tester, find.byTooltip('Mehl steht schon auf der Einkaufsliste'));
    expect(shopping.addedItems, hasLength(1));
    expect(find.text('Mehl steht schon auf der Einkaufsliste'), findsOneWidget);
  });

  testWidgets('what someone else added meanwhile is not added again', (
    tester,
  ) async {
    await pump(tester);
    shopping.entries.add(
      shopping.entries.first.copyWith(
        id: 900,
        checked: false,
        completedAt: null,
        food: const ShoppingFood(id: 50, name: 'Salz'),
      ),
    );
    await tap(tester, find.byTooltip('Salz auf die Einkaufsliste setzen'));

    expect(shopping.addedItems, isEmpty);
    expect(find.text('Salz steht schon auf der Einkaufsliste'), findsOneWidget);
  });

  testWidgets('without any, the basics can be chosen, none is preselected', (
    tester,
  ) async {
    foods.foods
      ..clear()
      ..add(const Food(id: 50, name: 'Salz'));
    await pump(tester);

    expect(find.textContaining('Hier steht noch nichts.'), findsOneWidget);
    expect(
      tester
          .widget<PillButton>(find.widgetWithText(PillButton, 'Hinzufügen'))
          .onPressed,
      isNull,
    );
    await tap(tester, find.text('Salz'));
    await tap(tester, find.text('Zucker'));
    await tap(tester, find.text('2 Lebensmittel hinzufügen'));

    expect(
      [for (final food in foods.foods) (food.name, food.onHand)],
      [('Salz', true), ('Zucker', true)],
    );
    expect(find.textContaining('Hier steht noch nichts.'), findsNothing);
    expect(find.text('Pfeffer'), findsNothing);
  });

  testWidgets('the list opens it with 🏠', (tester) async {
    await pumpRoutes(
      tester,
      location: '/shopping',
      size: phoneSize,
      overrides: appOverrides(
        tokenStore: loggedInTokenStore(),
        shopping: shopping,
        foods: foods,
      ),
      routes: [
        tabsRoute(),
        GoRoute(
          path: staplesPath,
          builder: (context, state) => const StaplesScreen(),
        ),
      ],
    );
    expect(find.byTooltip('Mehrere auswählen'), findsNothing);
    await tap(tester, find.byTooltip('Normalerweise zuhause'));
    expect(find.byType(StaplesScreen), findsOneWidget);

    await tap(tester, find.byTooltip('Zurück'));
    expect(find.byType(StaplesScreen), findsNothing);
  });

  testWidgets('fits at 320 px with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(tester);
    tester.view.physicalSize = const Size(320, 640);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  group('goldens', skip: goldenSkip, () {
    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets('in $name', tags: goldenTags, (tester) async {
        await pump(tester, theme: theme);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../goldens/staples_$name.png'),
        );
      });
    }
  });
}
