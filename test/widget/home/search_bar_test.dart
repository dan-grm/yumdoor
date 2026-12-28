import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/app/router.dart';
import 'package:yumdoor/design/components/search_field.dart';
import 'package:yumdoor/domain/models/recipe.dart';
import 'package:yumdoor/features/home/home_screen.dart';
import 'package:yumdoor/features/search/search_handoff.dart';
import 'package:yumdoor/features/search/search_screen.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/fake_recipe_repository.dart';
import '../fonts.dart';
import '../harness.dart';

void main() {
  setUpAll(loadBundledFonts);

  Future<GoRouter> pumpHome(WidgetTester tester, {Size size = phoneSize}) =>
      pumpRoutes(
        tester,
        location: '/',
        size: size,
        overrides: [
          ...appOverrides(
            tokenStore: loggedInTokenStore(),
            recipes: FakeRecipeRepository([
              const Recipe(id: 1, name: 'Linseneintopf'),
            ]),
          ),
          clockProvider.overrideWithValue(() => DateTime(2026, 11, 18, 12)),
        ],
        routes: [tabsRoute()],
      );

  final bar = find.byType(SearchBarButton);
  final field = find.descendant(
    of: find.byType(SearchScreen),
    matching: find.byType(SearchField),
  );

  /// Until the tab has changed; the bar has not moved yet.
  Future<void> untilOpen(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 10 && finder.evaluate().isEmpty; i++) {
      await tester.pump();
    }
    expect(finder, findsOneWidget);
  }

  testWidgets('has the size of a touch target and an accessible name', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpHome(tester);

    expect(find.text('Rezepte suchen'), findsOneWidget);
    expect(tester.getSize(bar).height, greaterThanOrEqualTo(44));
    expect(
      tester.getSemantics(bar),
      isSemantics(
        label: 'Rezepte durchsuchen',
        isButton: true,
        isFocusable: true,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('moves to the search field, which gets the keyboard', (
    tester,
  ) async {
    final router = await pumpHome(tester);
    final from = tester.getTopLeft(bar);

    await tester.tap(bar);
    await untilOpen(tester, field);
    // In the tap, not only once the bar has arrived.
    expect(tester.testTextInput.isVisible, isTrue);
    expect(tester.getTopLeft(field), from);

    await tester.pump(searchFlightDuration ~/ 2);
    final halfway = tester.getTopLeft(field);
    await tester.pumpAndSettle();
    final to = tester.getTopLeft(field);
    expect(halfway.dy, inExclusiveRange(to.dy, from.dy));

    expect(router.state.uri.toString(), '/search');
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.enterText(field, 'Linsen');
    await tester.pumpAndSettle();
    expect(find.text('Linseneintopf'), findsOneWidget);
  });

  testWidgets('moves back when going back', (tester) async {
    await pumpHome(tester);
    final home = tester.getTopLeft(bar);
    await tester.tap(bar);
    await tester.pumpAndSettle();
    final search = tester.getTopLeft(field);

    await tester.binding.handlePopRoute();
    await untilOpen(tester, bar);
    expect(tester.getTopLeft(bar), search);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(bar), home);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('continues the search the user left', (tester) async {
    final router = await pumpHome(tester);
    router.go('/search?q=Linsen&keywords=3');
    await tester.pumpAndSettle();
    final left = router.state.uri.toString();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/');

    await tester.tap(bar);
    await tester.pumpAndSettle();
    expect(router.state.uri.toString(), left);
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('moves back with the history of the browser, too', (
    tester,
  ) async {
    final router = await pumpHome(tester);
    await tester.tap(bar);
    await tester.pumpAndSettle();
    final search = tester.getTopLeft(field);

    router.go('/');
    await untilOpen(tester, bar);
    expect(tester.getTopLeft(bar), search);
    await tester.pumpAndSettle();
  });

  testWidgets('does not move with reduced motion', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpHome(tester);

    await tester.tap(bar);
    await untilOpen(tester, field);
    final first = tester.getTopLeft(field);
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(field), first);
  });

  testWidgets('the tab opens the search without moving or a keyboard', (
    tester,
  ) async {
    await pumpHome(tester);

    await tester.tap(find.text('Suchen'));
    await untilOpen(tester, field);
    final first = tester.getTopLeft(field);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(field), first);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('works on wide layouts, where the widths differ', (tester) async {
    await pumpHome(tester, size: tabletSize);
    final from = tester.getRect(bar);

    await tester.tap(bar);
    await untilOpen(tester, field);
    expect(tester.getRect(field).left, moreOrLessEquals(from.left));
    expect(tester.getRect(field).width, moreOrLessEquals(from.width));
    await tester.pumpAndSettle();
    expect(tester.getRect(field).width, isNot(from.width));
  });

  testWidgets('the hidden search loads nothing', (tester) async {
    final recipes = FakeRecipeRepository([
      const Recipe(id: 1, name: 'Linseneintopf'),
    ]);
    await pumpRoutes(
      tester,
      location: '/plan',
      overrides: [
        ...appOverrides(recipes: recipes),
        clockProvider.overrideWithValue(() => DateTime(2026, 11, 18, 12)),
      ],
      routes: [tabsRoute()],
    );
    expect(recipes.searches, isEmpty);
  });
}
