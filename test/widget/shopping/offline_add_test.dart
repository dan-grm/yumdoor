import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/app/router.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/design/design.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/models/shopping.dart';
import 'package:yumdoor/features/shopping/shopping_screen.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/fake_book_user_repositories.dart';
import '../../fakes/fake_connectivity_service.dart';
import '../../fakes/fake_food_keyword_repositories.dart';
import '../../fakes/fake_pending_shopping_items.dart';
import '../../fakes/fake_shopping_repository.dart';
import '../../fakes/in_memory_local_store.dart';
import '../../fixtures/shopping.dart';
import '../fonts.dart';
import '../golden.dart';
import '../harness.dart';

void main() {
  setUpAll(loadBundledFonts);

  late FakeShoppingRepository repository;
  late FakePendingShoppingItems items;
  late FakeConnectivityService connectivity;

  setUp(() {
    repository = FakeShoppingRepository(entries: mockupShoppingList())
      ..cachedAt = DateTime(2026, 11, 17, 19, 30)
      ..foods[90] = const ShoppingFood(id: 90, name: 'Hafermilch');
    items = FakePendingShoppingItems();
    connectivity = FakeConnectivityService(isOnline: false);
  });

  Future<void> pumpList(
    WidgetTester tester, {
    ThemeData? theme,
    Size size = const Size(390, 1500),
  }) => pumpRoutes(
    tester,
    location: '/shopping',
    theme: theme,
    size: size,
    overrides: [
      ...appOverrides(
        shopping: repository,
        pendingItems: items,
        connectivity: connectivity,
        localStore: InMemoryLocalStore()..write('settings.language', 'de'),
        foods: FakeFoodRepository(const [Food(id: 90, name: 'Hafermilch')]),
        tokenStore: loggedInTokenStore(),
        users: FakeUserRepository(const [anna, lena], anna.id),
      ),
      clockProvider.overrideWithValue(() => DateTime(2026, 11, 18, 12)),
    ],
    routes: [tabsRoute()],
  );

  Future<void> add(WidgetTester tester, String line) async {
    await tester.enterText(find.byType(TextField), line);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
  }

  Future<void> goOnline(WidgetTester tester) async {
    repository.cachedAt = null;
    connectivity.isOnline = true;
    await tester.pumpAndSettle();
  }

  testWidgets('an item added offline shows at once and is sent once online', (
    tester,
  ) async {
    await pumpList(tester);
    await add(tester, '2 Hafermilch');

    expect(
      find.text(
        '2 Hafermilch ist notiert und wird gesendet, sobald du wieder '
        'verbunden bist.',
      ),
      findsOneWidget,
    );
    expect(find.text('NOCH NICHT GESENDET'), findsOneWidget);
    expect(find.text('2 Hafermilch'), findsOneWidget);
    expect(find.text('wird synchronisiert'), findsOneWidget);
    expect(find.text('1 Änderung noch nicht gesendet'), findsOneWidget);
    expect(find.text('Geteilt mit deinem Haushalt · 8 offen'), findsOneWidget);
    expect(repository.addedItems, isEmpty);

    await goOnline(tester);
    expect(repository.addedItems.single.foodId, 90);
    expect(find.text('NOCH NICHT GESENDET'), findsNothing);
    expect(find.text('Hafermilch'), findsOneWidget);
    expect(find.text('Geteilt mit deinem Haushalt · 8 offen'), findsOneWidget);
  });

  testWidgets('it can be checked off, changed and deleted before that', (
    tester,
  ) async {
    await pumpList(tester);
    await add(tester, 'Hafermilch');
    await add(tester, 'Brod');
    await add(tester, 'Eis');

    await tester.tap(find.text('Hafermilch'));
    await tester.pumpAndSettle();
    expect(find.text('Geteilt mit deinem Haushalt · 9 offen'), findsOneWidget);

    await tester.longPress(find.text('Brod'));
    await tester.pumpAndSettle();
    expect(find.textContaining('noch nicht in Tandoor'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Brot');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    expect(find.text('Brot'), findsOneWidget);

    await tester.tap(find.byTooltip('Mehr zu Eis'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Löschen'));
    await tester.pumpAndSettle();
    expect(find.text('Eis'), findsNothing);
    await tester.tap(find.text('Rückgängig'));
    await tester.pumpAndSettle();
    expect(find.text('Eis'), findsOneWidget);
    await tester.tap(find.byTooltip('Mehr zu Eis'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Löschen'));
    await tester.pumpAndSettle();

    await goOnline(tester);
    expect(repository.addedItems, hasLength(2));
    expect(repository.checkCalls.single.checked, isTrue);
    expect(find.text('NOCH NICHT GESENDET'), findsNothing);
  });

  testWidgets('one the server refuses says why and can be tried again', (
    tester,
  ) async {
    await pumpList(tester);
    await add(tester, 'Hafermilch');
    repository.editFailure = const ServerFailure(statusCode: 500);
    await goOnline(tester);

    expect(find.textContaining('Nicht gesendet.'), findsOneWidget);
    repository.editFailure = null;
    await tester.tap(find.byTooltip('Mehr zu Hafermilch'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nochmal versuchen'));
    await tester.pumpAndSettle();
    expect(repository.addedItems, hasLength(1));
    expect(find.textContaining('Nicht gesendet.'), findsNothing);
  });

  testWidgets('works without a list stored on the device', (tester) async {
    repository.fetchFailure = const OfflineFailure();
    await pumpList(tester, size: phoneSize);
    await add(tester, 'Hafermilch');

    expect(find.text('Hafermilch'), findsOneWidget);
    expect(find.text('Nochmal versuchen'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the first item on an empty list', (tester) async {
    repository.entries.clear();
    await pumpList(tester);
    await add(tester, 'Hafermilch');

    expect(find.text('Hafermilch'), findsOneWidget);
    expect(find.text('Die Einkaufsliste ist leer.'), findsNothing);
    expect(find.text('Alles erledigt.'), findsNothing);
  });

  for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
    testWidgets('looks right in $name', tags: goldenTags, (tester) async {
      await pumpList(tester, theme: theme, size: const Size(390, 1000));
      await add(tester, '2 Hafermilch');
      await add(tester, 'Brot, geschnitten');
      await tester.tap(find.text('2 Hafermilch'));
      await tester.pump(shoppingFailureSnackBarDuration);
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(ShoppingScreen),
        matchesGoldenFile('../goldens/shopping_list_unsent_$name.png'),
      );
      if (theme != lightTheme) return;
      await tester.tap(find.byTooltip('Mehr zu Brot, geschnitten'));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../goldens/shopping_unsent_sheet_light.png'),
      );
    });
  }
}
