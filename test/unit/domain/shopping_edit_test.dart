import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/domain/models/shopping.dart';
import 'package:yumdoor/domain/models/user_ref.dart';
import 'package:yumdoor/domain/services/shopping_edit.dart';

void main() {
  List<ShoppingEntry> entries(List<double> amounts) => [
    for (final (i, amount) in amounts.indexed)
      ShoppingEntry(
        id: i + 1,
        food: const ShoppingFood(id: 1, name: 'Karotte'),
        amount: amount,
        updatedAt: DateTime.utc(2026, 12, 24),
        createdBy: const UserRef(id: 1, name: 'Anna'),
      ),
  ];

  group('distributeAmount', () {
    test('a single entry gets it all', () {
      expect(distributeAmount(entries([200]), 350), [350]);
      expect(distributeAmount(entries([0]), 1.5), [1.5]);
    });

    test('merged entries keep their share', () {
      expect(distributeAmount(entries([600, 200]), 400), [300, 100]);
    });

    test('entries without an amount stay without one', () {
      expect(distributeAmount(entries([1, 0]), 2), [2, 0]);
      expect(distributeAmount(entries([0, 1, 0]), 2), [0, 2, 0]);
    });

    test('without any amount, all get the same', () {
      expect(distributeAmount(entries([0, 0]), 3), [1.5, 1.5]);
    });

    test('0 removes every amount', () {
      expect(distributeAmount(entries([1, 2]), 0), [0, 0]);
    });

    test('shares are rounded as Tandoor stores them and still add up', () {
      final amounts = distributeAmount(entries([1, 1, 1]), 1);
      expect(amounts, [0.3333, 0.3333, 0.3334]);
    });
  });
}
