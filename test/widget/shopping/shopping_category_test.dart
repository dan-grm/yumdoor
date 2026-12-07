import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/app/router.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/design/design.dart';
import 'package:yumdoor/domain/models/shopping.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/fake_book_user_repositories.dart';
import '../../fakes/fake_connectivity_service.dart';
import '../../fakes/fake_shopping_repository.dart';
import '../../fixtures/shopping.dart';
import '../fonts.dart';
import '../golden.dart';
import '../harness.dart';

void main() {
  setUpAll(loadBundledFonts);

  late FakeShoppingRepository repository;

  setUp(() {
    repository = FakeShoppingRepository(entries: mockupShoppingList())
      ..categoryList.addAll(const [produce, chilled, pantry]);
  });

  Future<void> pumpList(
    WidgetTester tester, {
    ThemeData? theme,
    FakeConnectivityService? connectivity,
    Size size = const Size(390, 1400),
  }) => pumpRoutes(
    tester,
    location: '/shopping',
    theme: theme,
    size: size,
    overrides: [
      ...appOverrides(
        shopping: repository,
        connectivity: connectivity,
        tokenStore: loggedInTokenStore(),
        users: FakeUserRepository(const [anna, lena], anna.id),
      ),
      clockProvider.overrideWithValue(() => DateTime(2026, 11, 18, 12)),
    ],
    routes: [tabsRoute()],
  );

  Future<void> openPicker(WidgetTester tester, String name) async {
    await tester.tap(find.byTooltip('Mehr zu $name'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kategorie ändern'));
    await tester.pumpAndSettle();
  }

  /// The choices of the open picker, top to bottom.
  List<String> choices(WidgetTester tester) {
    final sheet = find.byType(BottomSheet);
    return [
      for (final element
          in find
              .descendant(of: sheet, matching: find.byType(InkWell))
              .evaluate())
        for (final text
            in find
                .descendant(
                  of: find.byWidget(element.widget),
                  matching: find.byType(Text),
                )
                .evaluate()
                .map((e) => (e.widget as Text).data))
          ?text,
    ];
  }

  /// The section header [name]'s row is under.
  String sectionOf(WidgetTester tester, String name) {
    final y = tester.getTopLeft(find.text(name)).dy;
    String? section;
    var sectionY = double.negativeInfinity;
    for (final header in [
      'OBST UND GEMÜSE',
      'KÜHLREGAL',
      'VORRAT',
      'SONSTIGES',
      'GEWÜRZE & ÖLE',
    ]) {
      final found = find.text(header);
      if (found.evaluate().isEmpty) continue;
      final top = tester.getTopLeft(found).dy;
      if (top < y && top > sectionY) {
        section = header;
        sectionY = top;
      }
    }
    return section!;
  }

  testWidgets('the picker lists the categories, none and a new one', (
    tester,
  ) async {
    await pumpList(tester);
    await openPicker(tester, 'Feta');

    expect(find.text('Kategorie für Feta'), findsOneWidget);
    expect(choices(tester), [
      'Keine Kategorie',
      'Kühlregal',
      'Obst und Gemüse',
      'Vorrat',
      'Neue Kategorie …',
    ]);
    // The current one is marked.
    final current = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text('Kühlregal'),
    );
    expect(
      tester.getCenter(find.byIcon(Icons.check_rounded)).dy,
      moreOrLessEquals(tester.getCenter(current).dy, epsilon: 1),
    );
  });

  testWidgets('choosing a category regroups the list at once', (tester) async {
    await pumpList(tester);
    expect(sectionOf(tester, 'Feta'), 'KÜHLREGAL');
    await openPicker(tester, 'Feta');

    await tester.tap(find.text('Vorrat').last);
    await tester.pumpAndSettle();

    expect(repository.categorySets.single, (foodId: 4, category: pantry));
    expect(sectionOf(tester, 'Feta'), 'VORRAT');
    expect(find.text('Feta steht jetzt unter Vorrat'), findsOneWidget);
  });

  testWidgets('"Keine Kategorie" moves it to "Sonstiges"', (tester) async {
    await pumpList(tester);
    await openPicker(tester, 'Feta');

    await tester.tap(find.text('Keine Kategorie'));
    await tester.pumpAndSettle();

    expect(repository.categorySets.single, (foodId: 4, category: null));
    expect(sectionOf(tester, 'Feta'), 'SONSTIGES');
    expect(find.text('Feta steht jetzt unter Sonstiges'), findsOneWidget);
  });

  testWidgets('the current category changes nothing', (tester) async {
    await pumpList(tester);
    await openPicker(tester, 'Feta');

    await tester.tap(find.text('Kühlregal').last);
    await tester.pumpAndSettle();

    expect(repository.categorySets, isEmpty);
  });

  testWidgets('a new category is created by name and chosen', (tester) async {
    await pumpList(tester);
    await openPicker(tester, 'Feta');

    await tester.tap(find.text('Neue Kategorie …'));
    await tester.pumpAndSettle();
    expect(find.text('Neue Kategorie'), findsOneWidget);
    // A blank name says so.
    await tester.tap(find.text('Anlegen'));
    await tester.pumpAndSettle();
    expect(find.text('Gib einen Namen ein.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, ' Käsetheke ');
    await tester.tap(find.text('Anlegen'));
    await tester.pumpAndSettle();

    final created = repository.categoryList.singleWhere(
      (category) => category.name == 'Käsetheke',
    );
    expect(repository.categorySets.single, (foodId: 4, category: created));
    expect(find.text('KÄSETHEKE'), findsOneWidget);
    expect(find.text('Feta steht jetzt unter Käsetheke'), findsOneWidget);
  });

  testWidgets('works the same for a checked-off row', (tester) async {
    await pumpList(tester);
    await tester.tap(find.text('Erledigt · 3'));
    await tester.pumpAndSettle();
    await openPicker(tester, 'Olivenöl');

    await tester.tap(find.text('Neue Kategorie …'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Gewürze & Öle');
    await tester.tap(find.text('Anlegen'));
    await tester.pumpAndSettle();

    expect(repository.categorySets.single.foodId, 8);
    expect(
      find.text('Olivenöl steht jetzt unter Gewürze & Öle'),
      findsOneWidget,
    );
  });

  testWidgets('offline, the action is disabled and says why', (tester) async {
    repository.cachedAt = DateTime(2026, 11, 17, 19, 30);
    await pumpList(
      tester,
      connectivity: FakeConnectivityService(isOnline: false),
    );

    await tester.tap(find.byTooltip('Mehr zu Feta'));
    await tester.pumpAndSettle();

    expect(find.text('Kategorie ändern'), findsNothing);
    expect(
      find.textContaining('Offline kannst du nichts ändern'),
      findsOneWidget,
    );
    expect(repository.categorySets, isEmpty);
  });

  testWidgets('going offline in the picker changes nothing', (tester) async {
    final connectivity = FakeConnectivityService();
    await pumpList(tester, connectivity: connectivity);
    await openPicker(tester, 'Feta');

    connectivity.isOnline = false;
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vorrat').last);
    await tester.pumpAndSettle();

    expect(repository.categorySets, isEmpty);
    expect(
      find.textContaining('Offline kannst du nichts ändern'),
      findsOneWidget,
    );
    expect(sectionOf(tester, 'Feta'), 'KÜHLREGAL');
  });

  testWidgets('a failure says why and keeps the grouping', (tester) async {
    await pumpList(tester);
    repository.categoryFailure = const ServerFailure(statusCode: 500);
    await openPicker(tester, 'Feta');

    await tester.tap(find.text('Vorrat').last);
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Kategorie von Feta nicht geändert.'),
      findsOneWidget,
    );
    expect(sectionOf(tester, 'Feta'), 'KÜHLREGAL');
  });

  testWidgets('a failed new category says why', (tester) async {
    await pumpList(tester);
    repository.categoryFailure = const ServerFailure(statusCode: 500);
    await openPicker(tester, 'Feta');

    await tester.tap(find.text('Neue Kategorie …'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Käsetheke');
    await tester.tap(find.text('Anlegen'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Kategorie von Feta nicht geändert.'),
      findsOneWidget,
    );
    expect(find.text('KÄSETHEKE'), findsNothing);
  });

  testWidgets('categories that fail to load can be tried again', (
    tester,
  ) async {
    repository.categoriesFailure = const ServerFailure(statusCode: 500);
    await pumpList(tester);
    await openPicker(tester, 'Feta');
    expect(find.text('Keine Kategorie'), findsNothing);

    repository.categoriesFailure = null;
    await tester.tap(find.text('Nochmal versuchen'));
    await tester.pumpAndSettle();

    expect(find.text('Keine Kategorie'), findsOneWidget);
  });

  group('goldens', skip: goldenSkip, () {
    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets('category picker in $name', tags: goldenTags, (tester) async {
        repository.categoryList.addAll(const [
          SupermarketCategory(id: 30, name: 'Brot & Backwaren'),
          SupermarketCategory(id: 31, name: 'Getränke'),
          SupermarketCategory(id: 32, name: 'Tiefkühl'),
        ]);
        await pumpList(tester, theme: theme, size: phoneSize);
        await openPicker(tester, 'Parmesan');

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../goldens/shopping_category_$name.png'),
        );
      });
    }

    testWidgets('new category in light', tags: goldenTags, (tester) async {
      await pumpList(tester, theme: lightTheme, size: phoneSize);
      await openPicker(tester, 'Parmesan');
      await tester.tap(find.text('Neue Kategorie …'));
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../goldens/shopping_category_new_light.png'),
      );
    });
  });
}
