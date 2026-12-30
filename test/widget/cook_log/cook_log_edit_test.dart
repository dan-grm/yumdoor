import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/design/design.dart';
import 'package:yumdoor/domain/models/cook_log.dart';
import 'package:yumdoor/domain/models/user_ref.dart';
import 'package:yumdoor/features/cook_log/cook_log_screen.dart';
import 'package:yumdoor/features/feed/feed_screen.dart';
import 'package:yumdoor/features/recipe/cook_history_screen.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/fake_connectivity_service.dart';
import '../../fakes/fake_cook_log_repository.dart';
import '../../fakes/fake_recipe_repository.dart';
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

  setUp(() {
    cookLogs = FakeCookLogRepository(now: _now);
    connectivity = FakeConnectivityService();
    cookLogs.recipes[7] = ofenkarotten.summary;
  });

  void cooked(
    int id,
    UserRef by,
    Duration ago, {
    int? rating,
    String? comment,
    double? servings = 2,
  }) {
    cookLogs.entries.add(
      CookLog(
        id: id,
        recipeId: 7,
        rating: rating,
        servings: servings,
        comment: comment,
        createdBy: by,
        createdAt: _now.subtract(ago),
      ),
    );
  }

  Future<GoRouter> pump(
    WidgetTester tester, {
    String location = '/feed',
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
      ),
      clockProvider.overrideWithValue(() => _now),
    ],
    routes: [
      GoRoute(path: '/feed', builder: (context, state) => const FeedScreen()),
      GoRoute(
        path: '/recipe/:id',
        builder: (context, state) => const Scaffold(body: Text('recipe')),
        routes: [
          GoRoute(
            path: 'cooked',
            builder: (context, state) => CookLogScreen(
              recipeId: int.parse(state.pathParameters['id']!),
              editId: int.tryParse(state.uri.queryParameters['edit'] ?? ''),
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

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openEdit(WidgetTester tester) async {
    await tap(tester, find.byTooltip('Eintrag-Optionen'));
    await tap(tester, find.text('Bearbeiten'));
  }

  const own = 'Du hast Ofenkarotten mit Feta gekocht';

  testWidgets('only own entries have a menu, admins included', (tester) async {
    cooked(1, _anna, const Duration(hours: 5), comment: 'Von Anna');
    cooked(2, _me, const Duration(hours: 2), comment: 'Von mir');
    await pump(tester);

    expect(find.text(own), findsOneWidget);
    expect(find.text('Anna hat Ofenkarotten mit Feta gekocht'), findsOneWidget);
    expect(find.byTooltip('Eintrag-Optionen'), findsOneWidget);
  });

  testWidgets('edits rating, comment and servings, the feed updates', (
    tester,
  ) async {
    cooked(1, _me, const Duration(hours: 2), rating: 2, comment: 'Alt');
    await pump(tester);
    await openEdit(tester);

    expect(find.text('Eintrag bearbeiten'), findsOneWidget);
    expect(find.text('Alt'), findsOneWidget);
    // The saved stars are filled.
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(2));

    await tap(tester, find.byTooltip('4 Sterne'));
    await tester.enterText(find.byType(TextField), 'Neu und besser');
    await tap(tester, find.byTooltip('Eine Portion mehr'));
    await tap(tester, find.text('Speichern'));

    final entry = cookLogs.entries.single;
    expect(entry.rating, 4);
    expect(entry.comment, 'Neu und besser');
    expect(entry.servings, 3);
    expect(entry.createdAt, _now.subtract(const Duration(hours: 2)));

    expect(find.byType(CookLogScreen), findsNothing);
    expect(find.text('Änderungen gespeichert'), findsOneWidget);
    expect(find.text('Neu und besser'), findsOneWidget);
    expect(find.text('Alt'), findsNothing);
    expect(find.text('3 Portionen'), findsOneWidget);
  });

  testWidgets('keeps servings that are not whole', (tester) async {
    cooked(1, _me, const Duration(hours: 2), servings: 2.5);
    await pump(tester);
    await openEdit(tester);

    expect(find.text('2,5'), findsOneWidget);
    await tap(tester, find.byTooltip('4 Sterne'));
    await tap(tester, find.text('Speichern'));

    expect(cookLogs.entries.single.servings, 2.5);
  });

  testWidgets('changes the date and keeps the time', (tester) async {
    cooked(1, _me, const Duration(hours: 2), rating: 3);
    cooked(2, _me, const Duration(days: 1), rating: 5);
    await pump(tester);

    await tap(tester, find.byTooltip('Eintrag-Optionen').first);
    await tap(tester, find.text('Bearbeiten'));
    expect(find.text('18. Nov. 2026'), findsOneWidget);
    await tap(tester, find.text('18. Nov. 2026'));
    await tap(tester, find.text('10'));
    await tap(tester, find.text('OK'));
    expect(find.text('10. Nov. 2026'), findsOneWidget);
    await tap(tester, find.text('Speichern'));

    expect(cookLogs.entries.first.createdAt, DateTime(2026, 11, 10, 14, 5));
    // The edited entry is the older one now.
    expect(find.text('vor 1 Woche'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cancelling leaves the entry as it was', (tester) async {
    cooked(1, _me, const Duration(hours: 2), rating: 2);
    await pump(tester);
    await openEdit(tester);
    await tap(tester, find.byTooltip('5 Sterne'));
    await tap(tester, find.text('Abbrechen'));

    expect(find.byType(FeedScreen), findsOneWidget);
    expect(cookLogs.entries.single.rating, 2);
  });

  testWidgets('a failure keeps the edits and can be retried', (tester) async {
    cooked(1, _me, const Duration(hours: 2), rating: 2);
    await pump(tester);
    await openEdit(tester);
    await tap(tester, find.byTooltip('5 Sterne'));
    await tester.enterText(find.byType(TextField), 'Kommt noch');
    cookLogs.failure = const ServerFailure(statusCode: 500);
    await tap(tester, find.text('Speichern'));

    expect(find.byType(CookLogScreen), findsOneWidget);
    expect(
      find.text('Nicht gespeichert. Der Server hat einen Fehler gemeldet.'),
      findsOneWidget,
    );
    expect(find.text('Kommt noch'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(5));

    cookLogs.failure = null;
    await tap(tester, find.text('Speichern'));
    expect(cookLogs.entries.single.rating, 5);
    expect(cookLogs.entries.single.comment, 'Kommt noch');
    expect(find.byType(FeedScreen), findsOneWidget);
  });

  testWidgets('deletes after confirmation', (tester) async {
    cooked(1, _me, const Duration(hours: 2), comment: 'Weg damit');
    cooked(2, _anna, const Duration(hours: 5), comment: 'Bleibt');
    await pump(tester);

    await tap(tester, find.byTooltip('Eintrag-Optionen'));
    await tap(tester, find.text('Löschen'));
    expect(find.text('Eintrag löschen?'), findsOneWidget);

    await tap(tester, find.text('Behalten'));
    expect(cookLogs.entries, hasLength(2));
    expect(find.text('Weg damit'), findsOneWidget);

    await tap(tester, find.byTooltip('Eintrag-Optionen'));
    await tap(tester, find.text('Löschen'));
    await tap(tester, find.text('Löschen').last);

    expect(cookLogs.entries.map((e) => e.id), [2]);
    expect(find.text('Eintrag gelöscht'), findsOneWidget);
    expect(find.text('Weg damit'), findsNothing);
    expect(find.text('Bleibt'), findsOneWidget);
  });

  testWidgets('a failed delete keeps the entry and says why', (tester) async {
    cooked(1, _me, const Duration(hours: 2), comment: 'Bleibt doch');
    await pump(tester);

    await tap(tester, find.byTooltip('Eintrag-Optionen'));
    await tap(tester, find.text('Löschen'));
    cookLogs.failure = const ServerFailure(statusCode: 500);
    await tap(tester, find.text('Löschen').last);

    expect(cookLogs.entries, hasLength(1));
    expect(
      find.text('Nicht gelöscht. Der Server hat einen Fehler gemeldet.'),
      findsOneWidget,
    );
    expect(find.text('Bleibt doch'), findsOneWidget);
  });

  testWidgets('offline the menu is disabled with the reason', (tester) async {
    cooked(1, _me, const Duration(hours: 2));
    await pump(tester);
    connectivity.isOnline = false;
    await tester.pumpAndSettle();

    await tap(tester, find.byTooltip('Eintrag-Optionen'));
    expect(
      find.textContaining('Offline kannst du nichts ändern'),
      findsWidgets,
    );
    await tester.tap(find.text('Löschen'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('Eintrag löschen?'), findsNothing);
    await tester.tap(find.text('Bearbeiten'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byType(CookLogScreen), findsNothing);
  });

  testWidgets('saving is disabled while offline', (tester) async {
    cooked(1, _me, const Duration(hours: 2), rating: 2);
    await pump(tester);
    await openEdit(tester);
    connectivity.isOnline = false;
    await tester.pumpAndSettle();

    await tester.tap(find.text('Speichern'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byType(CookLogScreen), findsOneWidget);
    expect(cookLogs.entries.single.rating, 2);
  });

  testWidgets('an entry stored for offline use isn\'t edited', (tester) async {
    cooked(1, _me, const Duration(hours: 2), rating: 2);
    // A request timed out: the app doesn't count as offline, the history
    // comes from the cache.
    cookLogs
      ..storedHistories[7] = CookLogHistory(
        entries: [cookLogs.entries.single],
        cachedAt: DateTime(2026, 11, 17, 9, 30),
      )
      ..failure = const OfflineFailure();
    await pump(tester, location: cookLogEditLocation(7, 1));

    expect(find.text('Speichern'), findsNothing);
    expect(find.text('Nochmal versuchen'), findsOneWidget);

    cookLogs.failure = null;
    await tap(tester, find.text('Nochmal versuchen'));
    expect(find.text('Speichern'), findsOneWidget);
  });

  testWidgets('the recipe history has the menu for own entries too', (
    tester,
  ) async {
    cooked(1, _me, const Duration(hours: 2), comment: 'Meins');
    cooked(2, _anna, const Duration(hours: 5), comment: 'Annas');
    await pump(tester, location: '/recipe/7/history');

    expect(find.byTooltip('Eintrag-Optionen'), findsOneWidget);
    await openEdit(tester);
    await tester.enterText(find.byType(TextField), 'Meins, nochmal');
    await tap(tester, find.text('Speichern'));

    expect(find.byType(CookHistoryScreen), findsOneWidget);
    expect(find.text('Meins, nochmal'), findsOneWidget);
    expect(find.text('Annas'), findsOneWidget);

    await tap(tester, find.byTooltip('Eintrag-Optionen'));
    await tap(tester, find.text('Löschen'));
    await tap(tester, find.text('Löschen').last);
    expect(find.text('Meins, nochmal'), findsNothing);
    expect(find.text('Annas'), findsOneWidget);
  });

  testWidgets('someone else\'s entry can\'t be opened for editing', (
    tester,
  ) async {
    cooked(1, _anna, const Duration(hours: 2));
    await pump(tester, location: '/recipe/7/cooked?edit=1');

    expect(
      find.text('Du kannst nur deine eigenen Einträge bearbeiten.'),
      findsOneWidget,
    );
    expect(find.text('Speichern'), findsNothing);
  });

  testWidgets('an entry that is gone says so', (tester) async {
    await pump(tester, location: '/recipe/7/cooked?edit=9');

    expect(find.text('Diesen Eintrag gibt es nicht mehr.'), findsOneWidget);
  });

  group('goldens', skip: goldenSkip, () {
    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets('edit in $name', tags: goldenTags, (tester) async {
        cooked(
          1,
          _me,
          const Duration(hours: 2),
          rating: 4,
          comment: 'Mit Thymian',
        );
        await pump(tester, location: '/recipe/7/cooked?edit=1', theme: theme);

        await expectLater(
          find.byType(CookLogScreen),
          matchesGoldenFile('../goldens/cook_log_edit_$name.png'),
        );
      });
    }
  });
}
