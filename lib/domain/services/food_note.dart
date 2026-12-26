/// The note of an item on the shopping list is typed after its name: "Burger
/// Patties, von Vegetarian Butcher" is the item "Burger Patties" with the
/// note "von Vegetarian Butcher". It starts at the first ", ".
///
/// The entry keeps it (`ShoppingEntry.note`). Older entries have it in the
/// name of their food, as do some ingredients ("Kreuzkümmel, gemahlen"), so
/// names are split to show them (docs/TANDOOR_API.md#shopping-list).
const _separator = ', ';

/// The most characters the note of an entry can have in Tandoor.
const maxItemNoteLength = 32;

/// [foodName] split at its first ", ": the name, and the note (empty if
/// there is none). Both are trimmed; a name that would be empty stays whole.
({String name, String note}) splitFoodNote(String foodName) {
  final at = foodName.indexOf(_separator);
  if (at <= 0) return (name: foodName, note: '');
  final name = foodName.substring(0, at).trim();
  final note = foodName.substring(at + _separator.length).trim();
  if (name.isEmpty) return (name: foodName, note: '');
  return (name: name, note: note);
}

/// [name] with [note], the inverse of [splitFoodNote]; just [name] without a
/// note.
String joinFoodNote(String name, String note) {
  final trimmed = note.trim();
  return trimmed.isEmpty ? name : '$name$_separator$trimmed';
}

/// How to show an entry of the food called [foodName] with [note]: a note in
/// the food's name comes first.
({String name, String note}) shownItem(String foodName, String note) {
  final (:name, note: inName) = splitFoodNote(foodName);
  return (
    name: name,
    note: [
      inName,
      note.trim(),
    ].where((part) => part.isNotEmpty).join(_separator),
  );
}

/// The ways to split [text] ("Kreuzkümmel, gemahlen, fein") into a name and a
/// note, the longest name first, the whole text without a note included.
List<({String name, String note})> noteSplits(String text) {
  final whole = text.trim();
  if (splitFoodNote(whole).note.isEmpty) return [(name: whole, note: '')];
  final parts = whole.split(_separator);
  return [
    for (var i = parts.length; i > 0; i--)
      if (parts.take(i).join(_separator).trim() case final name
          when name.isNotEmpty)
        (name: name, note: parts.skip(i).join(_separator).trim()),
  ];
}
