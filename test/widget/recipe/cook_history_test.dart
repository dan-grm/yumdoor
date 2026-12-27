import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/design/design.dart';
import 'package:yumdoor/domain/models/cook_log.dart';
import 'package:yumdoor/domain/models/user_ref.dart';
import 'package:yumdoor/features/common/user_avatar.dart';
import 'package:yumdoor/features/cook_log/cook_log_entry.dart';
import 'package:yumdoor/features/cook_log/cook_log_screen.dart';
import 'package:yumdoor/features/recipe/cook_history_screen.dart';
import 'package:yumdoor/features/recipe/recipe_meta.dart';
import 'package:yumdoor/features/recipe/recipe_screen.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/fake_connectivity_service.dart';
import '../../fakes/fake_cook_log_repository.dart';
import '../../fakes/fake_recipe_repository.dart';
import '../../fakes/fake_user_picture_repository.dart';

import '../../fixtures/recipes.dart';
import '../fonts.dart';
import '../golden.dart';
import '../harness.dart';

const _me = UserRef(id: 1, name: 'Ich', username: 'ich');
const _anna = UserRef(id: 2, name: 'Anna', username: 'anna');

final _now = DateTime(2026, 11, 18, 16, 5);

void main() {
  setUpAll(loadBundledFonts);

  late FakeCookLogRepository cookLogs;
  late FakeConnectivityService connectivity;
  late FakeUserPictureRepository pictures;

  setUp(() {
    cookLogs = FakeCookLogRepository(now: _now);
    connectivity = FakeConnectivityService();
    pictures = FakeUserPictureRepository();
  });

  void cooked(
    int id,
    UserRef by,
    Duration ago, {
    int? rating,
    String? comment,
    int recipeId = 7,
  }) {
    cookLogs.entries.add(
      CookLog(
        id: id,
        recipeId: recipeId,
        rating: rating,
        servings: 2,
        comment: comment,
        createdBy: by,
        createdAt: _now.subtract(ago),
      ),
    );
  }

  Future<GoRouter> pump(
    WidgetTester tester, {
    String location = '/recipe/7',
    ThemeData? theme,
  }) => pumpRoutes(
    tester,
    location: location,
    theme: theme,
    overrides: [
      ...appOverrides(
        tokenStore: loggedInTokenStore(),
        recipes: FakeRecipeRepository([ofenkarotten]),
        cookLogs: cookLogs,
        connectivity: connectivity,
        userPictures: pictures,
      ),
      clockProvider.overrideWithValue(() => _now),
    ],
    routes: [
      GoRoute(
        path: '/recipe/:id',
        builder: (context, state) =>
            RecipeScreen(recipeId: int.parse(state.pathParameters['id']!)),
        routes: [
          GoRoute(
            path: 'cooked',
            builder: (context, state) => CookLogScreen(
              recipeId: int.parse(state.pathParameters['id']!),
              servings: int.tryParse(
                state.uri.queryParameters['servings'] ?? '2',
              ),
              pickDate: state.uri.queryParameters['pickDate'] == '1',
            ),
          ),
          GoRoute(
            path: 'history',
            builder: (context, state) => CookHistoryScreen(
              recipeId: int.parse(state.pathParameters['id']!),
            ),
          ),
        ],
      ),
    ],
  );

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }

  void fillHistory() {
    cooked(1, _anna, const Duration(days: 30), rating: 3);
    cooked(2, _me, const Duration(days: 9), rating: 5, comment: 'Mit Thymian');
    cooked(3, _anna, const Duration(days: 3), rating: 4);
    cooked(4, _me, const Duration(hours: 2));
    // Another recipe's entry isn't counted.
    cooked(5, _anna, const Duration(hours: 1), rating: 1, recipeId: 8);
  }

  testWidgets('shows the profile picture of who cooked', (tester) async {
    pictures.stored[_anna.id] = Uri.parse('https://example.com/anna.png');
    fillHistory();
    await pump(tester);
    await scrollTo(tester, find.text('Anna').first);

    Finder picture(Finder entry) => find.descendant(
      of: find.ancestor(of: entry, matching: find.byType(CookLogEntryCard)),
      matching: find.descendant(
        of: find.byType(UserAvatar),
        matching: find.byType(Image),
      ),
    );
    expect(picture(find.text('Anna').first), findsOneWidget);
    expect(picture(find.text('Du').first), findsNothing);
  });

  testWidgets('shows count, average and the 3 newest entries', (tester) async {
    fillHistory();
    await pump(tester);
    await scrollTo(tester, find.text('Gekocht'));

    expect(find.text('Gekocht'), findsOneWidget);
    expect(find.text('4× gekocht · Ø 4'), findsOneWidget);
    expect(find.text('Du'), findsNWidgets(2));
    expect(find.text('Anna'), findsOneWidget);
    // The oldest of the four isn't shown.
    expect(find.text('vor 4 Wochen'), findsNothing);
    expect(find.text('Alle anzeigen'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  Future<void> tapText(WidgetTester tester, String text) async {
    await scrollTo(tester, find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  testWidgets('the button is only in "Gekocht", also if never cooked', (
    tester,
  ) async {
    await pump(tester);
    await scrollTo(tester, find.text('Als gekocht markieren'));

    expect(find.text('Als gekocht markieren'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Als gekocht markieren')).dy,
      greaterThan(tester.getTopLeft(find.text('Noch nie gekocht')).dy),
    );
  });

  testWidgets('"Nochmal gekocht" adds an entry, "Rückgängig" removes it', (
    tester,
  ) async {
    cooked(1, _me, const Duration(days: 3), rating: 4);
    await pump(tester);
    await tester.tap(find.byTooltip('Mehr Portionen'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Nochmal gekocht');

    // The chosen servings, but not the previous rating.
    expect(find.text('Ofenkarotten mit Feta · 3 Portionen'), findsOneWidget);
    await tapText(tester, 'Speichern');
    expect(cookLogs.entries, hasLength(2));
    expect(cookLogs.entries.last.rating, isNull);
    expect(cookLogs.entries.last.servings, 3);
    expect(find.text('2× gekocht · Ø 4'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('gerade eben')).dy,
      lessThan(tester.getTopLeft(find.text('vor 3 Tagen')).dy),
    );

    await tester.tap(find.text('Rückgängig'));
    await tester.pumpAndSettle();
    expect(cookLogs.entries.single.id, 1);
    expect(find.text('1× gekocht · Ø 4'), findsOneWidget);
    expect(find.text('Eintrag wieder entfernt'), findsOneWidget);
  });

  testWidgets('undoing says why it failed', (tester) async {
    await pump(tester);
    await tapText(tester, 'Als gekocht markieren');
    await tapText(tester, 'Speichern');
    cookLogs.failure = const ServerFailure();
    await tester.tap(find.text('Rückgängig'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Nicht gelöscht.'), findsOneWidget);
    expect(cookLogs.entries, hasLength(1));
  });

  testWidgets('asks before a second own entry on one day', (tester) async {
    cooked(1, _me, const Duration(hours: 2));
    await pump(tester);
    await tapText(tester, 'Nochmal gekocht');
    expect(find.text('Heute schon eingetragen'), findsOneWidget);
    await tapText(tester, 'Abbrechen');
    expect(find.byType(CookLogScreen), findsNothing);

    await tapText(tester, 'Nochmal gekocht');
    await tapText(tester, 'Hinzufügen');
    expect(find.byType(CookLogScreen), findsOneWidget);
  });

  testWidgets('doesn\'t ask for yesterday or someone else\'s entry', (
    tester,
  ) async {
    cooked(1, _me, const Duration(hours: 17));
    cooked(2, _anna, const Duration(hours: 2));
    await pump(tester);
    await tapText(tester, 'Nochmal gekocht');

    expect(find.byType(CookLogScreen), findsOneWidget);
  });

  testWidgets('the rating line scrolls to "Gekocht"', (tester) async {
    fillHistory();
    await pump(tester);
    double top() => tester.getTopLeft(find.text('Gekocht')).dy;
    final before = top();
    await tester.tap(find.byType(RecipeMetaLine));
    await tester.pumpAndSettle();

    expect(top(), lessThan(before));
    expect(find.text('Gekocht').hitTestable(), findsOneWidget);
  });

  testWidgets('the average has one decimal at most', (tester) async {
    cooked(1, _anna, const Duration(days: 3), rating: 4);
    cooked(2, _me, const Duration(days: 2), rating: 5);
    cooked(3, _me, const Duration(days: 1), rating: 4);
    await pump(tester);
    await scrollTo(tester, find.text('Gekocht'));

    expect(find.text('3× gekocht · Ø 4,3'), findsOneWidget);
    expect(find.text('Alle anzeigen'), findsNothing);
  });

  testWidgets('without ratings only the count shows', (tester) async {
    cooked(1, _anna, const Duration(days: 3));
    await pump(tester);
    await scrollTo(tester, find.text('Gekocht'));

    expect(find.text('1× gekocht'), findsOneWidget);
  });

  testWidgets('nothing cooked yet is one line', (tester) async {
    await pump(tester);
    await scrollTo(tester, find.text('Gekocht'));

    expect(find.text('Noch nie gekocht'), findsOneWidget);
    expect(find.text('Alle anzeigen'), findsNothing);
  });

  testWidgets('"Alle anzeigen" opens the whole history', (tester) async {
    fillHistory();
    await pump(tester);
    await scrollTo(tester, find.text('Alle anzeigen'));
    await tester.tap(find.text('Alle anzeigen'));
    await tester.pumpAndSettle();

    expect(find.text('Ofenkarotten mit Feta'), findsOneWidget);
    expect(find.text('4× gekocht · Ø 4'), findsOneWidget);
    expect(find.text('Mit Thymian'), findsOneWidget);
    expect(find.text('Anna'), findsNWidgets(2));
    expect(find.text('Du'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows the new entry after logging a cook', (tester) async {
    cooked(1, _anna, const Duration(days: 3), rating: 4);
    final router = await pump(tester);
    await scrollTo(tester, find.text('Gekocht'));
    expect(find.text('1× gekocht · Ø 4'), findsOneWidget);

    router.push<void>('/recipe/7/cooked').ignore();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    await scrollTo(tester, find.text('Gekocht'));
    expect(find.text('2× gekocht · Ø 4'), findsOneWidget);
    expect(find.text('gerade eben'), findsOneWidget);
  });

  testWidgets('offline without a stored history it is one line', (
    tester,
  ) async {
    fillHistory();
    cookLogs.failure = const OfflineFailure();
    connectivity.isOnline = false;
    await pump(tester);
    await scrollTo(tester, find.text('Gekocht'));

    expect(
      find.text('Der Kochverlauf braucht eine Verbindung zum Server.'),
      findsOneWidget,
    );
    expect(find.text('Alle anzeigen'), findsNothing);
  });

  testWidgets('offline it shows the stored history, read-only', (tester) async {
    fillHistory();
    cookLogs
      ..storedHistories[7] = CookLogHistory(
        entries: [
          CookLog(
            id: 4,
            recipeId: 7,
            rating: 5,
            createdBy: _me,
            createdAt: _now.subtract(const Duration(hours: 2)),
          ),
          CookLog(
            id: 3,
            recipeId: 7,
            rating: 4,
            createdBy: _anna,
            createdAt: _now.subtract(const Duration(days: 3)),
          ),
        ],
        cachedAt: DateTime(2026, 11, 17, 9, 30),
      )
      ..failure = const OfflineFailure();
    connectivity.isOnline = false;
    await pump(tester);
    await scrollTo(tester, find.text('Gekocht'));

    expect(find.text('Offline · Stand vom 17. Nov., 09:30'), findsOneWidget);
    expect(find.text('2× gekocht · Ø 4,5'), findsOneWidget);
    expect(find.text('Du'), findsOneWidget);
    expect(find.text('Anna'), findsOneWidget);

    // The own entry can't be changed.
    await scrollTo(tester, find.byTooltip('Eintrag-Optionen'));
    await tester.tap(find.byTooltip('Eintrag-Optionen'));
    await tester.pumpAndSettle();
    for (final action in ['Bearbeiten', 'Löschen']) {
      final item = find.ancestor(
        of: find.text(action),
        matching: find.byWidgetPredicate((w) => w is PopupMenuItem),
      );
      expect(tester.widget<PopupMenuItem<Object?>>(item).enabled, isFalse);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('the whole stored history shows offline', (tester) async {
    cookLogs
      ..storedHistories[7] = CookLogHistory(
        entries: [
          CookLog(
            id: 3,
            recipeId: 7,
            rating: 4,
            createdBy: _anna,
            createdAt: _now.subtract(const Duration(days: 3)),
          ),
        ],
        cachedAt: DateTime(2026, 11, 17, 9, 30),
      )
      ..failure = const OfflineFailure();
    connectivity.isOnline = false;
    await pump(tester, location: '/recipe/7/history');

    expect(find.text('Offline · Stand vom 17. Nov., 09:30'), findsOneWidget);
    expect(find.text('1× gekocht · Ø 4'), findsOneWidget);
    expect(find.text('Anna'), findsOneWidget);
  });

  testWidgets('a timeout without a stored history can be retried', (
    tester,
  ) async {
    fillHistory();
    // The server didn't answer in time; the app doesn't count as offline.
    cookLogs.failure = const OfflineFailure();
    await pump(tester);
    await scrollTo(tester, find.text('Gekocht'));

    expect(
      find.text('Der Kochverlauf braucht eine Verbindung zum Server.'),
      findsNothing,
    );
    cookLogs.failure = null;
    await tester.tap(find.text('Nochmal versuchen'));
    await tester.pumpAndSettle();
    expect(find.text('4× gekocht · Ø 4'), findsOneWidget);
  });

  testWidgets('a failure is explained and can be retried', (tester) async {
    fillHistory();
    cookLogs.failure = const ServerFailure();
    await pump(tester);
    await scrollTo(tester, find.text('Gekocht'));

    expect(
      find.textContaining('Der Kochverlauf konnte nicht geladen werden.'),
      findsOneWidget,
    );

    cookLogs.failure = null;
    await tester.tap(find.text('Nochmal versuchen'));
    await tester.pumpAndSettle();
    expect(find.text('4× gekocht · Ø 4'), findsOneWidget);
  });

  testWidgets('the full history of a missing recipe explains itself', (
    tester,
  ) async {
    await pump(tester, location: '/recipe/99/history');

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Nochmal versuchen'), findsOneWidget);
  });

  testWidgets('long German comments fit at 390 px', (tester) async {
    cooked(
      1,
      _anna,
      const Duration(days: 3),
      rating: 5,
      comment:
          'Außergewöhnlichkeitsbeschreibung ohne Leerzeichen '
          'Donaudampfschifffahrtsgesellschaftskapitänsmütze und noch mehr Text '
          'damit der Kommentar länger als drei Zeilen wird, wirklich lang.',
    );
    await pump(tester, location: '/recipe/7/history');

    expect(tester.takeException(), isNull);
  });

  group('goldens', skip: goldenSkip, () {
    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets('history in $name', tags: goldenTags, (tester) async {
        fillHistory();
        await pump(tester, theme: theme);
        await scrollTo(tester, find.text('Alle anzeigen'));

        await expectLater(
          find.byType(RecipeScreen),
          matchesGoldenFile('../goldens/recipe_cook_history_$name.png'),
        );
      });
    }
  });
}
