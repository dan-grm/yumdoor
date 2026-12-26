import '../models/unit.dart';
import 'amount_input.dart';

/// A line typed into "Artikel hinzufügen", split into its parts.
class ShoppingLine {
  const ShoppingLine({required this.amount, required this.food, this.unit});

  /// 0 for none.
  final double amount;

  /// One of the space's existing units, or `null`.
  final Unit? unit;

  /// The item's name, with a note after a comma still in it
  /// ("Burger Patties, von Vegetarian Butcher").
  final String food;
}

/// The amount at the start of a line: a number with optional decimals and
/// fraction (`1,5`, `1 1/2`, `1 ½`, `1½`), a fraction (`1/2`) or a glyph
/// (`½`). It must end the line, a space or a letter (`200g`), so a range such
/// as `2-3` or a number like `4x` isn't cut in half.
final _leadingAmount = RegExp(
  r'^(?:\d{1,6}(?:[.,]\d{1,6})?(?:\s+\d{1,3}\s*/\s*\d{1,3}|\s*[½¼¾⅓⅔⅛])?'
  r'|\d{1,3}\s*/\s*\d{1,3}|[½¼¾⅓⅔⅛])(?![\d.,/\-–½¼¾⅓⅔⅛])',
);

final _tightComma = RegExp(r',(?=\p{L})', unicode: true);

/// Splits [line] into amount, unit and food in the app, without Tandoor's
/// ingredient parser, which creates every unit it doesn't know.
///
/// - The amount is read from the start (see [parseAmount]).
/// - The word after it is the unit only if it is the name or plural name of
///   one of [loadUnits]' units (ignoring case) and something is left for the
///   food. [loadUnits] is only called when there is such a word.
/// - All the rest, a note after a comma included, is the food's name.
///
/// Returns `null` if there is no food name (an empty line or only an amount).
Future<ShoppingLine?> parseShoppingLine(
  String line,
  Future<List<Unit>> Function() loadUnits,
) async {
  var rest = line.trim().replaceAll(RegExp(r'\s+'), ' ');
  var amount = 0.0;
  var hasAmount = false;
  final match = _leadingAmount.firstMatch(rest);
  if (match != null) {
    final value = parseAmount(match.group(0)!);
    if (value != null) {
      amount = value;
      hasAmount = true;
      rest = rest.substring(match.end).replaceFirst(RegExp(r'^[\s,;:]+'), '');
    }
  }
  Unit? unit;
  if (hasAmount) {
    final space = rest.indexOf(' ');
    if (space > 0) {
      final word = rest.substring(0, space).toLowerCase();
      for (final candidate in await loadUnits()) {
        if (candidate.name.toLowerCase() == word ||
            candidate.pluralName?.toLowerCase() == word) {
          unit = candidate;
          rest = rest.substring(space + 1).trimLeft();
          break;
        }
      }
    }
  }
  // "Zucchini,": no note yet.
  rest = rest.replaceFirst(RegExp(r'[\s,]+$'), '');
  if (rest.isEmpty) return null;
  // "Zucchini,groß"; a number ("0,5") stays.
  rest = rest.replaceAll(_tightComma, ', ');
  return ShoppingLine(amount: amount, unit: unit, food: rest);
}
