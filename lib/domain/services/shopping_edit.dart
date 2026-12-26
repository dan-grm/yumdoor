import '../models/shopping.dart';
import '../models/unit.dart';

/// What [entry] (as shown on the list) should become. Only what differs from
/// [entry] is changed.
class ShoppingEntryEdit {
  const ShoppingEntryEdit({
    required this.entry,
    required this.foodId,
    required this.unit,
    required this.amount,
    this._note,
  });

  final ShoppingEntry entry;
  final int foodId;

  /// `null` for none.
  final Unit? unit;

  /// 0 for none.
  final double amount;

  final String? _note;

  /// Empty for none.
  String get note => _note ?? entry.note;

  bool get changesNote => note != entry.note;
  bool get changesFood => foodId != entry.food.id;
  bool get changesUnit => unit?.id != entry.unit?.id;
  bool get changesAmount => amount != entry.amount;
  bool get changesAnything =>
      changesFood || changesUnit || changesAmount || changesNote;
}

/// The amounts of [entries], in order, once their row's amount is [total]:
/// the row merges them, for example from two recipes, and each keeps its
/// share. Entries without an amount stay without one, unless none has any;
/// then all get the same. The amounts add up to [total].
List<double> distributeAmount(List<ShoppingEntry> entries, double total) {
  final sum = entries.fold(0.0, (sum, entry) => sum + entry.amount);
  if (total <= 0) return List.filled(entries.length, 0);
  final shares = [
    for (final entry in entries)
      sum > 0 ? entry.amount / sum : 1 / entries.length,
  ];
  // Rounded as Tandoor stores them. The last entry with a share takes what
  // rounding leaves.
  final last = shares.lastIndexWhere((share) => share > 0);
  final amounts = [for (final share in shares) _round(share * total)];
  var others = 0.0;
  for (final (i, amount) in amounts.indexed) {
    if (i != last) others += amount;
  }
  amounts[last] = _round(total - others);
  return amounts;
}

/// To the 4 decimals Tandoor keeps.
double _round(double amount) => double.parse(amount.toStringAsFixed(4));
