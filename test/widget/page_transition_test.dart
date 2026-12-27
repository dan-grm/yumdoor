import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:yumdoor/app/app.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/app/router.dart';
import 'package:yumdoor/design/page_transition.dart';
import 'package:yumdoor/domain/models/calendar_day.dart';
import 'package:yumdoor/domain/models/meal_plan.dart';
import 'package:yumdoor/domain/models/meal_type.dart';
import 'package:yumdoor/domain/models/recipe_book.dart';
import 'package:yumdoor/domain/models/user_ref.dart';
import 'package:yumdoor/features/books/book_screen.dart';
import 'package:yumdoor/features/editor/editor_screen.dart';
import 'package:yumdoor/features/home/home_screen.dart';
import 'package:yumdoor/features/recipe/recipe_screen.dart';
import 'package:yumdoor/features/settings/profile_screen.dart';
import 'package:yumdoor/features/settings/settings_screen.dart';
import 'package:yumdoor/platform/browser_history/single_entry_history.dart';

import '../fakes/app_overrides.dart';
import '../fakes/fake_book_user_repositories.dart';
import '../fakes/fake_meal_plan_repository.dart';
import '../fakes/fake_recipe_repository.dart';
import '../fixtures/recipes.dart';

/// The whole app with its real router: a test with routes of its own can't
/// tell whether the app's pages move (#238).
///
/// Needs no files, so it also runs in a browser:
/// `flutter test --platform chrome test/widget/page_transition_test.dart`.
void main() {
  const width = 390.0;
  const anna = UserRef(id: 1, name: 'Anna');

  Future<GoRouter> pumpApp(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(width, 844);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.localesTestValue = const [Locale('de')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...appOverrides(
            tokenStore: loggedInTokenStore(),
            recipes: FakeRecipeRepository([ofenkarotten]),
            mealPlans: FakeMealPlanRepository([
              MealPlan(
                id: 1,
                servings: 2,
                fromDay: CalendarDay(2026, 11, 18),
                toDay: CalendarDay(2026, 11, 18),
                mealType: const MealType(id: 1, name: 'Abendessen'),
                recipe: ofenkarotten.summary,
                createdBy: 1,
              ),
            ]),
            books:
                FakeBookRepository([
                    const RecipeBook(
                      id: 1,
                      name: 'Backen',
                      owner: anna,
                      own: true,
                    ),
                  ])
                  ..entries[1] = {ofenkarotten.id}
                  ..summaries[ofenkarotten.id] = ofenkarotten.summary,
          ),
          clockProvider.overrideWithValue(() => DateTime(2026, 11, 18, 12)),
        ],
        child: const YumdoorApp(),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(YumdoorApp)))
        .read(routerProvider);
  }

  double left(WidgetTester tester, Finder page) => tester.getTopLeft(page).dx;

  /// Expects [page] to come in from the right edge and to end at the left.
  Future<void> expectSlidesIn(WidgetTester tester, Type page) async {
    final finder = find.byType(page);
    await tester.pump();
    await tester.pump();
    final at = <double>[left(tester, finder)];
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      at.add(left(tester, finder));
    }
    expect(at.first, width);
    for (var i = 1; i < at.length; i++) {
      expect(at[i], lessThan(at[i - 1]), reason: '$at');
    }
    expect(at.last, greaterThan(0));
    await tester.pumpAndSettle();
    expect(left(tester, finder), 0);
  }

  /// Expects [page] to leave through the right edge.
  Future<void> expectSlidesOut(WidgetTester tester, Type page) async {
    final finder = find.byType(page);
    await tester.pump();
    await tester.pump();
    final at = <double>[];
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      at.add(left(tester, finder));
    }
    expect(at.first, greaterThan(0));
    for (var i = 1; i < at.length; i++) {
      expect(at[i], greaterThan(at[i - 1]), reason: '$at');
    }
    expect(at.last, greaterThan(width / 2));
    await tester.pumpAndSettle();
    expect(finder, findsNothing);
  }

  Finder text(String text) => find.text(text).hitTestable();

  final entryPoints = <String, (String, Finder, Type)>{
    'recipe planned for today': ('/', text('Rezept ansehen'), RecipeScreen),
    'recipe from the search': (
      '/search',
      text('Ofenkarotten mit Feta'),
      RecipeScreen,
    ),
    'recipe from the planner': (
      '/plan',
      text('Ofenkarotten mit Feta'),
      RecipeScreen,
    ),
    'recipe from a book': (
      '/books/1',
      text('Ofenkarotten mit Feta'),
      RecipeScreen,
    ),
    'book from the start screen': ('/', text('Backen'), BookScreen),
    'book from the books tab': ('/books', text('Backen'), BookScreen),
    'settings': ('/', find.byTooltip('Einstellungen'), SettingsScreen),
    'profile': ('/settings', text('Profil'), ProfileScreen),
  };
  for (final MapEntry(key: name, value: (location, target, page))
      in entryPoints.entries) {
    testWidgets('$name slides in, and out on back', (tester) async {
      final router = await pumpApp(tester);
      router.go(location);
      await tester.pumpAndSettle();
      if (target.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          target,
          100,
          scrollable: find.byType(Scrollable).hitTestable().first,
        );
        await tester.pumpAndSettle();
      }

      await tester.tap(target);
      await expectSlidesIn(tester, page);

      // As the browser's back sends it.
      tester.binding.handlePopRoute();
      await expectSlidesOut(tester, page);
      expect(router.state.uri.toString(), location);
    });
  }

  testWidgets('the back button of the page slides it out, too', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Einstellungen'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Zurück'));
    await expectSlidesOut(tester, SettingsScreen);
  });

  testWidgets('the page below stays still', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Einstellungen'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(left(tester, find.byType(HomeScreen)), 0);
    expect(left(tester, find.byType(NavigationBar)), 0);
    await tester.pumpAndSettle();
  });

  for (final (name, location, page) in [
    ('settings', '/settings', SettingsScreen),
    // Has an `onExit`, which removes the page later.
    ('the editor', '/recipe/7/edit', EditorScreen),
  ]) {
    testWidgets('after the browser\'s own swipe back, $name is gone at once', (
      tester,
    ) async {
      final router = await pumpApp(tester);
      router.push(location);
      await tester.pumpAndSettle();
      expect(find.byType(page), findsOneWidget);

      BrowserBack.run(true, tester.binding.handlePopRoute);
      for (var i = 0; i < 3; i++) {
        await tester.pump();
      }
      expect(find.byType(page), findsNothing);
      expect(find.byType(HomeScreen).hitTestable(), findsOneWidget);
      await tester.pumpAndSettle();
      expect(BrowserBack.wasAnimated, isFalse);
    });
  }

  testWidgets('with reduced motion, a page is there almost at once', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Einstellungen'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    expect(left(tester, find.byType(SettingsScreen)), 0);
    await tester.pumpAndSettle();
  });

  testWidgets('tapping twice opens a page once', (tester) async {
    final router = await pumpApp(tester);
    await tester.tap(find.byTooltip('Einstellungen'));
    await tester.tap(find.byTooltip('Einstellungen'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(const Offset(10, 400));
    await tester.pumpAndSettle();

    expect(find.byType(SettingsScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(router.state.uri.toString(), '/');

    // Later it opens again.
    await tester.tap(find.byTooltip('Einstellungen'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  test('the native app on Apple devices keeps the system\'s slide', () {
    for (final platform in TargetPlatform.values) {
      if (platform == TargetPlatform.fuchsia) continue;
      final apple =
          platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
      expect(
        pageTransitions.builders[platform],
        apple && !kIsWeb
            ? isNot(isA<SlidePageTransitionsBuilder>())
            : isA<SlidePageTransitionsBuilder>(),
      );
    }
  });
}
