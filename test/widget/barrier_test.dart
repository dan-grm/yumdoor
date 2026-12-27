import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/app/app.dart';
import 'package:yumdoor/design/design.dart';
import 'package:yumdoor/features/common/app_sheet.dart';
import 'package:yumdoor/features/home/home_screen.dart';
import 'package:yumdoor/features/shell/app_shell.dart';
import 'package:yumdoor/platform/safe_area/safe_area_insets.dart';

import '../fakes/app_overrides.dart';
import '../fakes/fake_page_background.dart';
import '../fakes/fake_safe_area_insets.dart';

void main() {
  late FakePageBackground page;

  Future<BuildContext> pump(
    WidgetTester tester,
    Brightness brightness, {
    EdgeInsetsValues insets = noInsets,
  }) async {
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    page = FakePageBackground();
    await tester.pumpWidget(
      ProviderScope(
        overrides: appOverrides(
          pageBackground: page,
          safeArea: FakeSafeAreaInsets(insets),
          tokenStore: loggedInTokenStore(),
        ),
        child: const YumdoorApp(),
      ),
    );
    await tester.pumpAndSettle();
    return tester.element(find.byType(HomeScreen));
  }

  int dimmed(Color color, [int times = 1]) {
    var result = color;
    for (var i = 0; i < times; i++) {
      result = Color.alphaBlend(Colors.black54, result);
    }
    return result.toARGB32();
  }

  for (final (brightness, tokens) in [
    (Brightness.light, YumdoorTokens.light),
    (Brightness.dark, YumdoorTokens.dark),
  ]) {
    testWidgets('a sheet dims behind the status bar, ${brightness.name}', (
      tester,
    ) async {
      final context = await pump(tester, brightness);
      expect(page.shown, [tokens.bg.toARGB32()]);

      showAppSheet<void>(context, builder: (_) => const Text('Blatt')).ignore();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      // On the way there, not all at once.
      expect(page.shown.last, isNot(tokens.bg.toARGB32()));
      expect(page.shown.last, isNot(dimmed(tokens.bg)));
      await tester.pumpAndSettle();
      expect(page.shown.last, dimmed(tokens.bg));

      // As dark as the barrier makes the app itself.
      final barrier = tester.widget<AnimatedModalBarrier>(
        find.byType(AnimatedModalBarrier).last,
      );
      expect(barrier.color.value, Colors.black54);

      // A dialog over it dims once more, and back.
      showDialog<void>(
        context: context,
        builder: (_) => const AlertDialog(title: Text('Frage')),
      ).ignore();
      await tester.pumpAndSettle();
      expect(page.shown.last, dimmed(tokens.bg, 2));
      Navigator.of(context, rootNavigator: true).pop();
      await tester.pumpAndSettle();
      expect(page.shown.last, dimmed(tokens.bg));

      Navigator.of(context, rootNavigator: true).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(page.shown.last, isNot(tokens.bg.toARGB32()));
      await tester.pumpAndSettle();
      expect(page.shown.last, tokens.bg.toARGB32());
    });
  }

  testWidgets('a page opened from a sheet is not dimmed', (tester) async {
    final context = await pump(tester, Brightness.light);
    final bg = YumdoorTokens.light.bg;
    final navigator = Navigator.of(context, rootNavigator: true);
    showAppSheet<void>(context, builder: (_) => const Text('Blatt')).ignore();
    await tester.pumpAndSettle();
    navigator
        .push(MaterialPageRoute<void>(builder: (_) => const Text('Seite')))
        .ignore();
    await tester.pumpAndSettle();
    expect(page.shown.last, bg.toARGB32());

    navigator.pop();
    await tester.pumpAndSettle();
    expect(page.shown.last, dimmed(bg));

    // Removed without fading out, as when the app goes elsewhere.
    navigator.popUntil((route) => route.isFirst);
    await tester.pumpAndSettle();
    expect(page.shown.last, bg.toARGB32());
  });

  testWidgets('a tall sheet covers the tab bar and stays below the top', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final context = await pump(
      tester,
      Brightness.light,
      insets: (left: 0, top: 40, right: 0, bottom: 0),
    );
    showAppSheet<void>(
      context,
      builder: (_) => SingleChildScrollView(
        child: Column(
          children: [for (var i = 0; i < 100; i++) Text('Zeile $i')],
        ),
      ),
    ).ignore();
    await tester.pumpAndSettle();

    final top = tester.getTopLeft(find.byType(BottomSheet)).dy;
    expect(top, 40 + YumdoorTokens.light.space4);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationBar).hitTestable(), findsNothing);
    expect(find.byType(AppShell), findsOneWidget);
  });
}
