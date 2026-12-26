import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/app/app.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/features/common/layout.dart';
import 'package:yumdoor/platform/safe_area/safe_area_insets.dart';

import '../fakes/app_overrides.dart';
import '../fakes/fake_safe_area_insets.dart';
import 'fonts.dart';
import 'golden.dart';

void main() {
  setUpAll(loadBundledFonts);

  const portrait = (left: 0.0, top: 0.0, right: 0.0, bottom: 34.0);
  const landscape = (left: 47.0, top: 0.0, right: 47.0, bottom: 21.0);

  Future<FakeSafeAreaInsets> pump(
    WidgetTester tester, {
    EdgeInsetsValues insets = portrait,
    Size size = const Size(390, 844),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.localesTestValue = const [Locale('de')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final safeArea = FakeSafeAreaInsets(insets);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...appOverrides(safeArea: safeArea, tokenStore: loggedInTokenStore()),
          clockProvider.overrideWithValue(() => DateTime(2026, 11, 18, 12)),
        ],
        child: const YumdoorApp(),
      ),
    );
    await tester.pumpAndSettle();
    return safeArea;
  }

  double labelsBottom(WidgetTester tester) => tester
      .getRect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Suchen'),
        ),
      )
      .bottom;

  testWidgets('the tab bar keeps its labels clear of the home indicator', (
    tester,
  ) async {
    final safeArea = await pump(tester, insets: noInsets);
    final before = labelsBottom(tester);
    final height = tester.getSize(find.byType(NavigationBar)).height;

    safeArea.set(portrait);
    await tester.pumpAndSettle();
    // 8 px more than the indicator takes, the bar still down to the edge.
    expect(labelsBottom(tester), before - 34 - 8);
    final bar = tester.getRect(find.byType(NavigationBar));
    expect(bar.bottom, 844);
    expect(bar.height, height + 34 + 8);

    // Without an indicator, nothing is added.
    safeArea.set(noInsets);
    await tester.pumpAndSettle();
    expect(labelsBottom(tester), before);
  });

  testWidgets('the keyboard covers the inset', (tester) async {
    await pump(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();

    final media = MediaQuery.of(tester.element(find.byType(Navigator).first));
    expect(media.padding.bottom, 0);
    expect(media.viewPadding.bottom, 34);
  });

  testWidgets('in landscape, the sides count for the layout', (tester) async {
    await pump(tester, insets: landscape, size: const Size(800, 390));

    final context = tester.element(find.byType(NavigationBar));
    // Without them it would be wide enough for two columns.
    expect(isWideLayout(context), isFalse);
    expect(
      tester.getRect(find.text('Start').last).left,
      greaterThanOrEqualTo(47),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('next to the rail, the tabs end above the indicator', (
    tester,
  ) async {
    await pump(
      tester,
      insets: (left: 0, top: 0, right: 0, bottom: 20),
      size: const Size(1024, 768),
    );

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(
      tester.getRect(find.byType(RefreshIndicator).first).bottom,
      768 - 20,
    );
  });

  group('goldens', skip: goldenSkip, () {
    for (final (name, size, insets) in [
      ('portrait', const Size(390, 844), portrait),
      ('landscape', const Size(844, 390), landscape),
    ]) {
      testWidgets(name, tags: goldenTags, (tester) async {
        await pump(tester, size: size, insets: insets);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/home_indicator_$name.png'),
        );
      });
    }
  });
}
