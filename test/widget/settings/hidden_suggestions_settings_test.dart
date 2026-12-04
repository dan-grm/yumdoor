import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/app/recommendation_memory_store.dart';
import 'package:yumdoor/design/design.dart';
import 'package:yumdoor/domain/models/calendar_day.dart';
import 'package:yumdoor/domain/models/recommendation_memory.dart';
import 'package:yumdoor/features/settings/settings_screen.dart';

import '../../fakes/app_overrides.dart';
import '../../fakes/in_memory_local_store.dart';
import '../fonts.dart';
import '../golden.dart';
import '../harness.dart';

void main() {
  setUpAll(loadBundledFonts);

  late InMemoryLocalStore store;
  final today = CalendarDay(2026, 11, 18);
  final memoryKey = LocalRecommendationMemoryStore.keyFor(testServerUrl, 1);

  RecommendationMemory memory() =>
      RecommendationMemory.fromJson(store.read(memoryKey) ?? '') ??
      const RecommendationMemory.empty();

  setUp(() {
    store = InMemoryLocalStore();
  });

  void seed(RecommendationMemory memory) =>
      store.write(memoryKey, memory.toJson());

  Future<void> pump(WidgetTester tester, {ThemeData? theme}) async {
    await pumpRoutes(
      tester,
      location: settingsPath,
      theme: theme,
      overrides: [
        ...appOverrides(tokenStore: loggedInTokenStore(), localStore: store),
        clockProvider.overrideWithValue(() => DateTime(2026, 11, 18, 16, 5)),
      ],
      routes: [
        GoRoute(
          path: settingsPath,
          builder: (context, state) => const SettingsScreen(),
        ),
      ],
    );
    await tester.scrollUntilVisible(
      find.text('Ausgeblendete Vorschläge'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('says so when nothing is hidden', (tester) async {
    await pump(tester);

    expect(find.text('Du hast kein Rezept ausgeblendet.'), findsOneWidget);
    expect(find.text('Alles zurücksetzen'), findsOneWidget);
  });

  testWidgets('lists the hidden recipes and shows one again', (tester) async {
    seed(
      const RecommendationMemory.empty()
          .block(31, name: 'Linseneintopf')
          .block(32, name: 'Kürbiscurry')
          // Only for today: not listed.
          .skipToday(33, today),
    );
    await pump(tester);

    expect(find.text('Linseneintopf'), findsOneWidget);
    expect(find.text('Kürbiscurry'), findsOneWidget);
    expect(find.text('Du hast kein Rezept ausgeblendet.'), findsNothing);

    await tester.tap(find.byTooltip('Linseneintopf wieder vorschlagen'));
    await tester.pumpAndSettle();

    expect(find.text('Linseneintopf'), findsNothing);
    expect(find.text('Kürbiscurry'), findsOneWidget);
    expect(memory().blocked, {32});
  });

  testWidgets('names a recipe without a stored name by its number', (
    tester,
  ) async {
    seed(const RecommendationMemory.empty().block(31));
    await pump(tester);

    expect(find.text('Rezept 31'), findsOneWidget);
  });

  testWidgets('reset clears everything after asking', (tester) async {
    seed(
      const RecommendationMemory.empty()
          .block(31, name: 'Linseneintopf')
          .recordShown(32, today)
          .skipToday(33, today),
    );
    await pump(tester);

    await tester.tap(find.text('Alles zurücksetzen'));
    await tester.pumpAndSettle();
    expect(find.text('Vorschläge zurücksetzen?'), findsOneWidget);

    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle();
    expect(find.text('Linseneintopf'), findsOneWidget);
    expect(memory().isEmpty, isFalse);

    await tester.tap(find.text('Alles zurücksetzen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zurücksetzen'));
    await tester.pumpAndSettle();

    expect(find.text('Linseneintopf'), findsNothing);
    expect(find.text('Du hast kein Rezept ausgeblendet.'), findsOneWidget);
    expect(memory().isEmpty, isTrue);
  });

  group('goldens', skip: goldenSkip, () {
    for (final (name, theme) in [('light', lightTheme), ('dark', darkTheme)]) {
      testWidgets('hidden suggestions in $name', tags: goldenTags, (
        tester,
      ) async {
        seed(
          const RecommendationMemory.empty()
              .block(31, name: 'Linseneintopf mit roten Linsen und Kokosmilch')
              .block(32, name: 'Kürbiscurry'),
        );
        await pump(tester, theme: theme);
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(SettingsScreen),
          matchesGoldenFile('../goldens/settings_hidden_suggestions_$name.png'),
        );
      });
    }
  });
}
