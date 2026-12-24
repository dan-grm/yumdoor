import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/design/design.dart';

void main() {
  /// Opens a page and stops halfway.
  Future<void> openHalfway(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        // The theme keeps the platform it was first used on.
        theme: lightTheme.copyWith(
          platform: debugDefaultTargetPlatformOverride,
        ),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const Scaffold(body: Text('neu')),
              ),
            ),
            child: const Text('öffnen'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('öffnen'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
  }

  testWidgets('a page fades in while moving a short way', (tester) async {
    await openHalfway(tester);
    final x = tester.getTopLeft(find.text('neu')).dx;
    expect(x, inExclusiveRange(0, 0.08 * 800));

    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('neu')).dx, 0);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets(
    'on Apple devices it slides from the edge',
    (tester) async {
      await openHalfway(tester);
      expect(tester.getTopLeft(find.text('neu')).dx, greaterThan(0.08 * 800));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('neu')).dx, 0);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.macOS,
    }),
  );
}
