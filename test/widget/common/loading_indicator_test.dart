import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/features/common/loading_indicator.dart';

void main() {
  testWidgets('shows only when loading takes a while, in the same place', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoadingIndicator()));
    final spinner = find.byType(CircularProgressIndicator);
    bool visible() => tester
        .widget<Visibility>(
          find.ancestor(of: spinner, matching: find.byType(Visibility)).first,
        )
        .visible;
    final before = tester.getRect(spinner);

    await tester.pump(loadingIndicatorDelay - const Duration(milliseconds: 1));
    expect(visible(), isFalse);
    await tester.pump(const Duration(milliseconds: 1));
    expect(visible(), isTrue);
    expect(tester.getRect(spinner), before);
  });

  testWidgets('leaves nothing behind when loading was quick', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoadingIndicator()));
    await tester.pumpWidget(const MaterialApp(home: Text('da')));
    await tester.pump(loadingIndicatorDelay);
    expect(tester.takeException(), isNull);
  });
}
