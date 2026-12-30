import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/design/design.dart';
import 'package:yumdoor/domain/models/cook_log.dart';
import 'package:yumdoor/domain/models/recipe_summary.dart';
import 'package:yumdoor/domain/models/user_ref.dart';
import 'package:yumdoor/features/feed/feed_screen.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/fake_connectivity_service.dart';
import '../../fakes/fake_cook_log_repository.dart';
import '../fonts.dart';
import '../golden.dart';
import '../harness.dart';

const _me = UserRef(id: 1, name: 'Ich', username: 'ich');
const _anna = UserRef(id: 2, name: 'Anna', username: 'anna');
const _ben = UserRef(id: 3, name: '', username: 'ben');

final _now = DateTime(2026, 11, 18, 16, 5);

void main() {
  setUpAll(loadBundledFonts);

  late FakeCookLogRepository cookLogs;

  void cooked(
    int id,
    String name,
    UserRef? by,
    Duration ago, {
    int? rating,
    double? servings,
    String? comment,
  }) {
    cookLogs.recipes[id] = RecipeSummary(id: id, name: name, servings: 2);
    cookLogs.entries.add(
      CookLog(
        id: id,
        recipeId: id,
        rating: rating,
        servings: servings,
        comment: comment,
        createdBy: by,
        createdAt: _now.subtract(ago),
      ),
    );
  }

  setUp(() {
    cookLogs = FakeCookLogRepository();
  });

  Future<void> pumpFeed(
    WidgetTester tester, {
    FakeConnectivityService? connectivity,
    ThemeData? theme,
  }) => pumpRoutes(
    tester,
    location: '/feed',
    theme: theme,
    overrides: [
      ...appOverrides(
        tokenStore: loggedInTokenStore(),
        connectivity: connectivity,
        cookLogs: cookLogs,
      ),
      clockProvider.overrideWithValue(() => _now),
    ],
    routes: [
      GoRoute(path: '/feed', builder: (context, state) => const FeedScreen()),
      GoRoute(
        path: '/recipe/:id',
        builder: (context, state) =>
            Scaffold(body: Text('recipe ${state.uri}')),
      ),
    ],
  );

  testWidgets('shows everyone\'s entries, the own ones as "Du"', (
    tester,
  ) async {
    cooked(
      1,
      'Linsensuppe',
      _anna,
      const Duration(hours: 3),
      rating: 4,
      servings: 3,
    );
    cooked(2, 'Eigenes Gericht', _me, const Duration(hours: 4));
    cooked(3, 'Pilzpfanne', _ben, const Duration(days: 2), servings: 1);
    await pumpFeed(tester);

    expect(find.text('Newsfeed'), findsOneWidget);
    expect(find.text('Anna hat Linsensuppe gekocht'), findsOneWidget);
    expect(find.text('3 Portionen'), findsOneWidget);
    expect(find.text('1 Portion'), findsOneWidget);
    expect(find.text('vor 3 Std.'), findsOneWidget);
    expect(find.text('Du hast Eigenes Gericht gekocht'), findsOneWidget);
    expect(find.text('Ich hat Eigenes Gericht gekocht'), findsNothing);
    expect(find.text('ben hat Pilzpfanne gekocht'), findsOneWidget);
    // Only the rated entry has stars.
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(4));
    expect(find.byIcon(Icons.star_outline_rounded), findsOneWidget);
    // Newest first.
    expect(
      tester.getTopLeft(find.text('Anna hat Linsensuppe gekocht')).dy,
      lessThan(tester.getTopLeft(find.text('ben hat Pilzpfanne gekocht')).dy),
    );
  });

  testWidgets('the exact date shows on long press of the time', (tester) async {
    cooked(1, 'Linsensuppe', _anna, const Duration(hours: 3));
    await pumpFeed(tester);

    await tester.longPress(find.text('vor 3 Std.'));
    await tester.pumpAndSettle();

    expect(find.text('18. Nov. 2026, 1:05 PM'), findsNothing);
    expect(find.textContaining('18. Nov. 2026'), findsOneWidget);
  });

  testWidgets('loads the next page when the end comes into view', (
    tester,
  ) async {
    for (var i = 1; i <= 25; i++) {
      cooked(i, 'Rezept $i', _anna, Duration(hours: i));
    }
    cookLogs.feedPageSize = 10;
    await pumpFeed(tester);

    expect(cookLogs.feedCalls.first, isNull);
    expect(find.text('Anna hat Rezept 1 gekocht'), findsOneWidget);

    final list = find.byType(Scrollable).first;
    for (var i = 0; i < 40; i++) {
      await tester.drag(list, const Offset(0, -600));
      await tester.pumpAndSettle();
    }

    expect(cookLogs.feedCalls, hasLength(3));
    expect(find.text('Anna hat Rezept 25 gekocht'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('a failure while loading more can be retried', (tester) async {
    for (var i = 1; i <= 15; i++) {
      cooked(i, 'Rezept $i', _anna, Duration(hours: i));
    }
    cookLogs.feedPageSize = 10;
    cookLogs.laterPagesFailure = const ServerFailure();
    await pumpFeed(tester);

    final list = find.byType(Scrollable).first;
    await tester.drag(list, const Offset(0, -5000));
    await tester.pumpAndSettle();
    expect(find.textContaining('Weitere Einträge'), findsOneWidget);
    expect(
      find.text('Anna hat Rezept 1 gekocht', skipOffstage: false),
      findsOneWidget,
    );

    cookLogs.laterPagesFailure = null;
    await tester.tap(find.text('Nochmal versuchen'));
    await tester.pumpAndSettle();
    await tester.drag(list, const Offset(0, -5000));
    await tester.pumpAndSettle();

    expect(find.text('Anna hat Rezept 15 gekocht'), findsOneWidget);
    expect(find.textContaining('Weitere Einträge'), findsNothing);
  });

  testWidgets('pull to refresh loads the newest entries', (tester) async {
    cooked(1, 'Linsensuppe', _anna, const Duration(hours: 3));
    await pumpFeed(tester);

    cooked(2, 'Pilzpfanne', _ben, const Duration(hours: 1));
    await tester.fling(
      find.byType(Scrollable).first,
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();

    expect(find.text('ben hat Pilzpfanne gekocht'), findsOneWidget);
    expect(find.text('Anna hat Linsensuppe gekocht'), findsOneWidget);
  });

  testWidgets('a failed refresh keeps the entries and says so', (tester) async {
    cooked(1, 'Linsensuppe', _anna, const Duration(hours: 3));
    await pumpFeed(tester);

    cookLogs.failure = const ServerFailure();
    await tester.fling(
      find.byType(Scrollable).first,
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();

    expect(find.text('Anna hat Linsensuppe gekocht'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('a long comment is plain text and can be expanded', (
    tester,
  ) async {
    cooked(
      1,
      'Linsensuppe',
      _anna,
      const Duration(hours: 1),
      comment:
          '**Sehr** gut, siehe [hier](https://evil.example) <b>wirklich</b>. '
          '${'Viel zu langer Kommentar. ' * 20}',
    );
    cooked(2, 'Pilzpfanne', _ben, const Duration(hours: 2), comment: 'Kurz.');
    await pumpFeed(tester);

    final comment = find.textContaining('**Sehr** gut');
    expect(tester.widget<Text>(comment).textSpan, isNull);
    expect(tester.widget<Text>(comment).maxLines, 3);
    // Only the long one has a button.
    expect(find.text('Mehr'), findsOneWidget);
    final collapsed = tester.getSize(comment).height;

    await tester.tap(find.text('Mehr'));
    await tester.pumpAndSettle();
    expect(tester.getSize(comment).height, greaterThan(collapsed));
    // The entry did not open the recipe.
    expect(find.textContaining('recipe /'), findsNothing);

    await tester.tap(find.text('Weniger'));
    await tester.pumpAndSettle();
    expect(tester.getSize(comment).height, collapsed);
  });

  testWidgets('an entry opens its recipe', (tester) async {
    cooked(1, 'Linsensuppe', _anna, const Duration(hours: 1));
    await pumpFeed(tester);

    await tester.tap(find.text('Anna hat Linsensuppe gekocht'));
    await tester.pumpAndSettle();

    expect(find.text('recipe /recipe/1'), findsOneWidget);
  });

  testWidgets('says so when nothing was cooked', (tester) async {
    await pumpFeed(tester);

    expect(
      find.text('Auf diesem Server wurde noch nichts gekocht.'),
      findsOneWidget,
    );
  });

  testWidgets('a failure can be retried', (tester) async {
    cooked(1, 'Linsensuppe', _anna, const Duration(hours: 1));
    cookLogs.failure = const ServerFailure();
    await pumpFeed(tester);

    expect(find.text('Nochmal versuchen'), findsOneWidget);

    cookLogs.failure = null;
    await tester.tap(find.text('Nochmal versuchen'));
    await tester.pumpAndSettle();
    expect(find.text('Anna hat Linsensuppe gekocht'), findsOneWidget);
  });

  testWidgets('offline shows the usual error', (tester) async {
    cooked(1, 'Linsensuppe', _anna, const Duration(hours: 1));
    cookLogs.failure = const OfflineFailure();
    await pumpFeed(
      tester,
      connectivity: FakeConnectivityService(isOnline: false),
    );

    expect(find.textContaining('Linsensuppe'), findsNothing);
    expect(find.text('Nochmal versuchen'), findsOneWidget);
  });

  testWidgets('offline shows the stored first page, read-only', (tester) async {
    final soup = RecipeSummary(id: 1, name: 'Linsensuppe', servings: 2);
    final own = RecipeSummary(id: 2, name: 'Eigenes Gericht', servings: 2);
    cookLogs
      ..failure = const OfflineFailure()
      ..storedFeed = CookLogFeedPage(
        items: [
          RecentCookLog(
            entry: CookLog(
              id: 1,
              recipeId: 1,
              createdBy: _anna,
              createdAt: _now.subtract(const Duration(hours: 3)),
            ),
            recipe: soup,
          ),
          RecentCookLog(
            entry: CookLog(
              id: 2,
              recipeId: 2,
              createdBy: _me,
              createdAt: _now.subtract(const Duration(hours: 4)),
            ),
            recipe: own,
          ),
        ],
        cachedAt: DateTime(2026, 11, 17, 9, 30),
      );
    await pumpFeed(
      tester,
      connectivity: FakeConnectivityService(isOnline: false),
    );

    expect(find.text('Offline · Stand vom 17. Nov., 09:30'), findsOneWidget);
    expect(find.text('Anna hat Linsensuppe gekocht'), findsOneWidget);
    expect(find.text('Du hast Eigenes Gericht gekocht'), findsOneWidget);
    // Nothing more to load.
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(cookLogs.feedCalls, [null]);

    // The own entry can't be changed.
    await tester.tap(find.byTooltip('Eintrag-Optionen'));
    await tester.pumpAndSettle();
    for (final action in ['Bearbeiten', 'Löschen']) {
      final item = find.ancestor(
        of: find.text(action),
        matching: find.byWidgetPredicate((w) => w is PopupMenuItem),
      );
      expect(tester.widget<PopupMenuItem<Object?>>(item).enabled, isFalse);
    }
    await tester.tap(find.text('Bearbeiten'));
    await tester.pumpAndSettle();
    expect(find.textContaining('recipe'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  group('goldens', skip: goldenSkip, () {
    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets('newsfeed in $name', tags: goldenTags, (tester) async {
        cooked(
          1,
          'Linsensuppe',
          _anna,
          const Duration(hours: 3),
          rating: 4,
          servings: 4,
          comment:
              'Mit etwas mehr Zitrone war sie perfekt, das nächste Mal '
              'nehme ich noch eine Zwiebel mehr und koche sie länger, '
              'damit die Linsen richtig weich werden und alles gut '
              'zusammenpasst.',
        );
        cooked(
          2,
          'Kürbis-Risotto mit Salbei',
          _me,
          const Duration(hours: 5),
          rating: 5,
          servings: 2,
          comment: 'Gab es gestern Abend.',
        );
        cooked(3, 'Pilzpfanne', _ben, const Duration(days: 2), servings: 2);
        cooked(4, 'Kürbiscurry', _anna, const Duration(days: 9), rating: 3);
        await pumpFeed(tester, theme: theme);

        await expectLater(
          find.byType(FeedScreen),
          matchesGoldenFile('../goldens/feed_$name.png'),
        );
      });

      testWidgets('stored newsfeed offline in $name', tags: goldenTags, (
        tester,
      ) async {
        cooked(1, 'Linsensuppe', _anna, const Duration(hours: 3), rating: 4);
        cooked(2, 'Kürbis-Risotto mit Salbei', _me, const Duration(hours: 5));
        cooked(3, 'Pilzpfanne', _ben, const Duration(days: 2), servings: 2);
        cookLogs
          ..storedFeed = CookLogFeedPage(
            items: await cookLogs.recent(limit: 10),
            cachedAt: DateTime(2026, 11, 17, 9, 30),
          )
          ..failure = const OfflineFailure();
        await pumpFeed(
          tester,
          theme: theme,
          connectivity: FakeConnectivityService(isOnline: false),
        );

        await expectLater(
          find.byType(FeedScreen),
          matchesGoldenFile('../goldens/feed_offline_$name.png'),
        );
      });
    }
  });
}
