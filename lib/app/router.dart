import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../design/token_gallery.dart';
import '../domain/models/calendar_day.dart';
import '../domain/models/session.dart';
import '../features/auth/login_screen.dart';
import '../features/books/book_screen.dart';
import '../features/books/books_screen.dart';
import '../features/cook_log/cook_log_screen.dart';
import '../features/cooking/cooking_screen.dart';
import '../features/diet/food_diets_screen.dart';
import '../features/editor/editor_screen.dart';
import '../features/editor/import_screen.dart';
import '../features/feed/feed_screen.dart';
import '../features/home/home_screen.dart';
import '../features/planner/planner_screen.dart';
import '../features/recipe/cook_history_screen.dart';
import '../features/recipe/recipe_screen.dart';
import '../features/recommendations/recommendations_screen.dart';
import '../features/recommendations/seasonal_screen.dart';
import '../features/search/search_location.dart';
import '../features/search/search_screen.dart';
import '../features/settings/profile_screen.dart';
import '../features/settings/season_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/shell/app_shell.dart';
import '../features/shopping/shopping_screen.dart';
import '../features/shopping/staples_screen.dart';
import 'app_page.dart';
import 'barrier_observer.dart';
import 'session.dart';

part 'router.g.dart';

/// App-wide [GoRouter]. Kept alive so navigation state survives rebuilds.
@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  final session = ValueNotifier<AsyncValue<Session?>>(const AsyncLoading());
  ref.listen(
    sessionControllerProvider,
    (_, next) => session.value = next,
    fireImmediately: true,
  );
  final router = AppRouter(
    observers: [ref.watch(barrierObserverProvider)],
    refreshListenable: session,
    redirect: (context, state) => sessionRedirect(session.value, state.uri),
    routes: [
      tabsRoute(),
      // The search in picker mode, to choose a recipe for a day of the
      // planner. Before '/recipe/:id' is no matter; the paths differ.
      GoRoute(
        path: pickRecipePath,
        redirect: (context, state) =>
            pickDayFromUri(state.uri) == null ? planPath : null,
        pageBuilder: appPage(
          (context, state) => SearchScreen(
            query: searchQueryFromUri(state.uri),
            pickDay: pickDayFromUri(state.uri),
          ),
        ),
      ),
      GoRoute(
        path: settingsPath,
        pageBuilder: appPage((context, state) => const SettingsScreen()),
      ),
      GoRoute(
        path: profilePath,
        pageBuilder: appPage((context, state) => const ProfileScreen()),
      ),
      GoRoute(
        path: seasonPath,
        pageBuilder: appPage((context, state) => const SeasonScreen()),
      ),
      GoRoute(
        path: foodDietsPath,
        pageBuilder: appPage((context, state) => const FoodDietsScreen()),
      ),
      GoRoute(
        path: recommendationsPath,
        pageBuilder: appPage((context, state) => const RecommendationsScreen()),
      ),
      GoRoute(
        path: staplesPath,
        pageBuilder: appPage((context, state) => const StaplesScreen()),
      ),
      GoRoute(
        path: seasonalPath,
        pageBuilder: appPage((context, state) => const SeasonalScreen()),
      ),
      GoRoute(
        path: feedPath,
        pageBuilder: appPage((context, state) => const FeedScreen()),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: appPage(
          (context, state) => const LoginScreen(),
          slides: false,
        ),
      ),
      GoRoute(
        path: loadingPath,
        pageBuilder: appPage(
          (context, state) => const Scaffold(),
          slides: false,
        ),
      ),
      // Before '/recipe/:id', which would take "new" and "import" for ids.
      GoRoute(
        path: newRecipeLocation,
        pageBuilder: appPage((context, state) => const EditorScreen()),
        onExit: confirmEditorExit,
      ),
      GoRoute(
        path: importRecipeLocation,
        pageBuilder: appPage((context, state) => const ImportScreen()),
      ),
      GoRoute(
        path: importUrlLocation,
        pageBuilder: appPage((context, state) => const ImportScreen.url()),
      ),
      GoRoute(
        path: '/recipe/:id',
        redirect: (context, state) =>
            int.tryParse(state.pathParameters['id']!) == null ? '/' : null,
        pageBuilder: appPage(
          (context, state) => RecipeScreen(
            recipeId: int.parse(state.pathParameters['id']!),
            servings: _servings(state),
          ),
        ),
        routes: [
          // A sub-route, so a link straight into cooking mode still has the
          // recipe below it to return to.
          GoRoute(
            path: 'cook',
            pageBuilder: appPage(
              (context, state) => CookingScreen(
                recipeId: int.parse(state.pathParameters['id']!),
                servings: _servings(state),
              ),
            ),
          ),
          GoRoute(
            path: 'cooked',
            pageBuilder: appPage(
              (context, state) => CookLogScreen(
                recipeId: int.parse(state.pathParameters['id']!),
                servings: _servings(state),
                editId: int.tryParse(state.uri.queryParameters['edit'] ?? ''),
                pickDate: state.uri.queryParameters['pickDate'] == '1',
              ),
            ),
          ),
          GoRoute(
            path: 'history',
            pageBuilder: appPage(
              (context, state) => CookHistoryScreen(
                recipeId: int.parse(state.pathParameters['id']!),
              ),
            ),
          ),
          GoRoute(
            path: 'edit',
            pageBuilder: appPage(
              (context, state) => EditorScreen(
                recipeId: int.parse(state.pathParameters['id']!),
              ),
            ),
            onExit: confirmEditorExit,
          ),
        ],
      ),
      GoRoute(
        path: '/books/:id',
        redirect: (context, state) =>
            int.tryParse(state.pathParameters['id']!) == null
            ? booksPath
            : null,
        pageBuilder: appPage(
          (context, state) =>
              BookScreen(bookId: int.parse(state.pathParameters['id']!)),
        ),
      ),
      if (kDebugMode)
        GoRoute(
          path: '/debug/tokens',
          pageBuilder: appPage((context, state) => const TokenGalleryScreen()),
        ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    session.dispose();
  });
  return router;
}

/// The tabs of the main navigation (Start, Suchen, Planer, Einkauf, Bücher)
/// in [AppShell], each with its own navigator. Routes outside it, like the
/// recipe, cover the whole screen; back from them returns to the tab they
/// were opened from.
StatefulShellRoute tabsRoute() => StatefulShellRoute(
  // Nothing to slide over: it is the first page, or comes after the login.
  pageBuilder: (context, state, shell) =>
      AppPage<void>.of(state, slides: false, child: AppShell(shell: shell)),
  navigatorContainerBuilder: (context, shell, children) =>
      TabStack(currentIndex: shell.currentIndex, children: children),
  branches: [
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: homePath,
          pageBuilder: appPage((context, state) => const HomeScreen()),
        ),
      ],
    ),
    StatefulShellBranch(
      // Its field must exist when the start screen's search bar is tapped
      // (SearchHandoff). It loads nothing before it is shown.
      preload: true,
      routes: [
        GoRoute(
          path: searchPath,
          pageBuilder: appPage(
            (context, state) =>
                SearchScreen(query: searchQueryFromUri(state.uri)),
          ),
        ),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: planPath,
          pageBuilder: appPage(
            (context, state) => PlannerScreen(
              day: CalendarDay.tryParse(state.uri.queryParameters['day'] ?? ''),
            ),
          ),
        ),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: shoppingPath,
          pageBuilder: appPage((context, state) => const ShoppingScreen()),
        ),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: booksPath,
          pageBuilder: appPage((context, state) => const BooksScreen()),
        ),
      ],
    ),
  ],
);

/// The `?servings=` chosen on the recipe screen or planned for a meal, `null`
/// if missing or invalid.
int? _servings(GoRouterState state) =>
    switch (int.tryParse(state.uri.queryParameters['servings'] ?? '')) {
      final servings? when servings >= 1 => servings,
      _ => null,
    };

/// Shown while the stored session is read at start.
const loadingPath = '/loading';

/// Where to go instead of [location] for this [session] state, or `null` to
/// stay: login while nobody is logged in, away from login once someone is.
@visibleForTesting
String? sessionRedirect(AsyncValue<Session?> session, Uri location) {
  final path = location.path;
  if (path.startsWith('/debug/')) return null;
  if (!session.hasValue && session.isLoading) {
    if (path == loadingPath) return null;
    return Uri(
      path: loadingPath,
      queryParameters: {'from': location.toString()},
    ).toString();
  }
  if (session.value == null) return path == '/login' ? null : '/login';
  if (path == '/login') return '/';
  if (path == loadingPath) return _localPath(location.queryParameters['from']);
  return null;
}

/// [from] if it is a path in the app, so `?from=` can't lead elsewhere.
String _localPath(String? from) =>
    from != null && from.startsWith('/') && !from.startsWith('//') ? from : '/';
