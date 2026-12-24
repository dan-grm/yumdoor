import '../models/food.dart';
import '../models/recipe_draft.dart';
import '../models/unit.dart';
import 'amount_input.dart';
import 'text_match.dart';

/// An imported ingredient line ("400g geschälte und gegarte Maronen") split
/// in the app: Tandoor's own parser would create every food and unit it
/// doesn't know, before the user has saved anything.
///
/// [IngredientLine.parse] splits off amount, unit and what is clearly a note
/// (in brackets, or after a comma). Which words before the food describe it
/// is only known with the foods there are, so [toDraft] gets those that match
/// [foodQuery]:
///
/// - The longest end of the text that is the name of a food is the food;
///   words before it that only describe it go to the note.
/// - Without one, the food is new and called by what is left without the
///   describing words. It is only created when the recipe is saved.
class IngredientLine {
  const IngredientLine._({
    required this.original,
    this.amount = 0,
    this.unit,
    this.food = '',
    this._notesBefore = const [],
    this._notesAfter = const [],
    this.isHeader = false,
  });

  factory IngredientLine.parse(String line, List<Unit> units) =>
      _parseLine(line, units);

  /// The line as imported.
  final String original;

  /// 0 for none.
  final double amount;

  /// One of the space's units, or a new one without an id.
  final NamedRef? unit;

  /// The food with the words that describe it; empty if there is none.
  final String food;
  final List<String> _notesBefore;
  final List<String> _notesAfter;

  /// "Für den Teig:"
  final bool isHeader;

  List<String> get _words => food.split(' ');

  /// Where in [_words] the food ends: before an addition ("zum Braten"), a
  /// size ("Größe M") and describing words ("fein gehackt").
  int get _tail {
    final words = _words;
    var end = words.length;
    for (var i = 1; i < words.length; i++) {
      if (_additions.contains(words[i].toLowerCase()) &&
          !words.take(i).every((w) => _describes(w, words.skip(i)))) {
        end = i;
        break;
      }
    }
    if (end > 2 && _size.hasMatch(words[end - 2])) end -= 2;
    while (end > 1 && _describesAlone(words[end - 1])) {
      end--;
    }
    return end;
  }

  /// What to look for among the foods: every name [toDraft] could use has
  /// it. `null` if there is no food.
  String? get foodQuery {
    if (isHeader || food.isEmpty) return null;
    return _stem(_words[_tail - 1]);
  }

  /// The ingredient, with one of [foods] if there is one that matches.
  IngredientDraft toDraft(Iterable<Food> foods) {
    if (isHeader) return IngredientDraft.header(_clip(food, _maxNote));
    final originalText = _clip(original, _maxOriginal);
    final unparsed = IngredientDraft(
      note: _clip(original, _maxNote),
      originalText: originalText,
    );
    if (food.isEmpty) return unparsed;
    final words = _words;
    final tail = _tail;
    IngredientDraft result(NamedRef food, int start, int end) =>
        IngredientDraft(
          food: food,
          unit: unit,
          amount: amount,
          note: _clip(
            [
              ..._notesBefore,
              if (start > 0) words.take(start).join(' '),
              if (end < words.length) words.skip(end).join(' '),
              ..._notesAfter,
            ].join(', '),
            _maxNote,
          ),
          originalText: originalText,
        );

    // Up to a name such as "saure Sahne", which isn't just some "Sahne".
    final starts = <int>[];
    for (var i = 0; i < tail; i++) {
      if (!_canStart(words, i, tail)) continue;
      starts.add(i);
      if (_names.contains(foldText(words.sublist(i, tail).join(' ')))) break;
    }
    for (final start in starts) {
      for (final end in {words.length, tail}) {
        final found = _find(words.sublist(start, end).join(' '), foods);
        if (found != null) return result(NamedRef.food(found), start, end);
      }
    }
    // New: without the describing words.
    final start = starts.last;
    final name = words.sublist(start, tail).join(' ');
    if (name.runes.length > _maxFoodName) return unparsed;
    return result(NamedRef(name: name), start, tail);
  }
}

/// The most characters Tandoor stores.
const _maxNote = 256;
const _maxOriginal = 512;
const _maxFoodName = 128;

String _clip(String text, int max) => text.runes.length <= max
    ? text
    : '${String.fromCharCodes(text.runes.take(max - 1))}…';

const _number =
    r'(?:\d{1,6}(?:[.,]\d+)?(?:\s+\d{1,3}\s*/\s*\d{1,3}|\s*[½¼¾⅓⅔⅛])?'
    r'|[½¼¾⅓⅔⅛])';
const _fraction = r'\d{1,3}\s*/\s*\d{1,3}';

/// An amount or a range of them at the start, not part of a percentage.
final _amount = RegExp(
  '^((?:$_fraction|$_number)(?![\\d/]))'
  '(?:\\s*(?:-|–|—|bis|to)\\s*((?:$_fraction|$_number)(?![\\d/])))?'
  r'(?![\d.,/%½¼¾⅓⅔⅛]|\s*%)\s*',
  caseSensitive: false,
);

final _about = RegExp(
  r'^(?:ca\.?|circa|etwa|ungefähr|about|approx\.?|approximately)\s+(?=[\d½¼¾⅓⅔⅛])',
  caseSensitive: false,
);

/// Vague amounts before the food.
final _vague = RegExp(
  r'^(?:n\.\s?B\.|nach (?:Belieben|Geschmack|Bedarf)|evtl\.|eventuell|ggf\.'
  r'|gegebenenfalls|optional|etwas|einige|ein (?:wenig|paar|bisschen)|some'
  r'|a (?:little|few|bit of)):?\s+',
  caseSensitive: false,
);

final _article = RegExp(r'^(?:eine?|einen|an?)\s+', caseSensitive: false);

IngredientLine _parseLine(String line, List<Unit> units) {
  final original = line.trim();
  var rest = original
      .replaceAll('⁄', '/')
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceFirst(RegExp(r'^[-–•*·▢☐]\s*(?=\S)'), '')
      // "Zwiebel(n)", "Stange/n"
      .replaceAllMapped(
        RegExp(
          r'(\p{L})(?:\(\p{Ll}{1,3}\)|/-?(?:n|e|en|er|s)(?!\p{L}))',
          unicode: true,
        ),
        (match) => match.group(1)!,
      );
  final before = <String>[];
  final after = <String>[];
  String? take(RegExp pattern) {
    final match = pattern.firstMatch(rest);
    if (match == null || match.end == rest.length) return null;
    rest = rest.substring(match.end);
    return match.group(0)!.trim();
  }

  if (take(_about) case final about?) before.add(about);
  var amount = 0.0;
  if (_amount.firstMatch(rest) case final match?) {
    final behind = rest.substring(match.end);
    final value = _value(match.group(1)!, behind);
    if (value != null) {
      amount = value;
      if (match.group(2) case final upper?) {
        before.add('${match.group(1)!.trim()}–${upper.trim()}');
      }
      rest = behind;
      // "2 x 400 g": as one amount, with how it is packed as note.
      final times = RegExp(r'^[x×](?:\s+(?=\S)|(?=\d))').firstMatch(rest);
      if (times != null) {
        final each = rest.substring(times.end);
        final inner = _amount.firstMatch(each);
        final size = inner == null
            ? null
            : _value(inner.group(1)!, each.substring(inner.end));
        if (size != null && inner!.group(2) == null) {
          final pack = RegExp(
            r'^\p{L}+',
            unicode: true,
          ).firstMatch(each.substring(inner.end))?.group(0);
          before.add(
            '${match.group(1)!.trim()} × ${inner.group(1)!.trim()}'
            '${pack == null ? '' : ' $pack'}',
          );
          amount *= size;
          rest = each.substring(inner.end);
        } else {
          rest = each;
        }
      }
    }
  } else if (take(_vague) case final vague?) {
    before.add(vague);
  } else if (RegExp(r':$').hasMatch(rest)) {
    return IngredientLine._(
      original: original,
      food: rest.substring(0, rest.length - 1).trim(),
      isHeader: true,
    );
  } else if (take(_article) != null) {
    amount = 1;
  }

  NamedRef? unit;
  if (amount > 0) {
    // "1 (400 g) Dose", "200 g/7 oz"
    if (RegExp(r'^\(([^()]+)\)\s*').firstMatch(rest) case final match?) {
      after.add(match.group(1)!.trim());
      rest = rest.substring(match.end);
    }
    if (_secondMeasure.firstMatch(rest) case final match?
        when _unit(match.group(1)!, units) != null &&
            _unit(match.group(3)!, units) != null) {
      before.add(match.group(2)!);
      rest = '${match.group(1)} ${rest.substring(match.end)}';
    }
    final found = _takeUnit(rest, units);
    if (found != null) {
      unit = found.unit;
      rest = found.rest;
      if (found.size.isNotEmpty) before.add(found.size);
    }
  }

  // Notes in brackets.
  final brackets = RegExp(r'\s*[(\[]([^()\[\]]*)[)\]]\s*');
  // Again for the outer ones of nested brackets.
  while (brackets.hasMatch(rest)) {
    rest = rest.replaceAllMapped(brackets, (match) {
      final note = match.group(1)!.trim();
      if (note.isNotEmpty) after.add(note);
      return ' ';
    });
  }
  rest = rest.replaceAll(RegExp(r'[()\[\]]'), ' ').trim();
  // And after a comma, unless it only separates describing words.
  for (final match in RegExp(r'\s*(?:[,;]\s+|\s[-–—]\s)').allMatches(rest)) {
    final words = rest.substring(0, match.start).trim().split(' ');
    final later = rest.substring(match.end).trim().split(' ');
    if (!_isCapitalized(later.first) &&
        words.every((w) => w.isEmpty || _describes(w, later))) {
      continue;
    }
    final note = rest.substring(match.end).trim();
    if (note.isNotEmpty) after.insert(0, note);
    rest = rest.substring(0, match.start);
    break;
  }
  return IngredientLine._(
    original: original,
    amount: amount,
    unit: unit,
    food: rest
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'^[\s,;:.]+|[\s,;:]+$'), ''),
    notesBefore: before,
    notesAfter: after,
  );
}

/// The amount [text] says, `null` if it is none. "1.000" is a thousand
/// before a small unit (g, ml), else 1: "1.250 kg".
double? _value(String text, String behind) {
  // Some sites have thirds as "0.33333334326744".
  final value = parseAmount(
    text.replaceFirstMapped(
      RegExp(r'([.,]\d{5})\d+'),
      (match) => match.group(1)!,
    ),
  );
  if (value != null) return value;
  final digits = RegExp(r'^(\d+)[.,](\d{3})$').firstMatch(text.trim());
  if (digits == null) return null;
  final thousands = RegExp(
    r'^(?:m?g|gr|grams?|gramm|ml|milli\p{L}+)(?!\p{L})',
    unicode: true,
    caseSensitive: false,
  ).hasMatch(behind);
  return double.parse(
    '${digits.group(1)}${thousands ? '' : '.'}${digits.group(2)}',
  );
}

/// Different ways to write a unit. The first group a word is in counts.
const _unitGroups = [
  ['g', 'gr', 'gramm', 'gram', 'grams'],
  ['kg', 'kilogramm', 'kilo', 'kilogram', 'kilograms'],
  ['mg', 'milligramm'],
  ['ml', 'milliliter', 'milliliters', 'millilitre', 'millilitres'],
  ['cl', 'zentiliter'],
  ['dl', 'deziliter'],
  ['l', 'liter', 'liters', 'litre', 'litres'],
  ['el', 'essl', 'esslöffel', 'tbsp', 'tbsps', 'tablespoon', 'tablespoons'],
  ['tl', 'teel', 'teelöffel', 'tsp', 'tsps', 'teaspoon', 'teaspoons'],
  ['prise', 'prisen', 'pr', 'pinch', 'pinches'],
  ['msp', 'messerspitze', 'messerspitzen'],
  ['dose', 'dosen', 'can', 'cans', 'tin', 'tins'],
  ['glas', 'gläser', 'jar', 'jars'],
  ['flasche', 'flaschen', 'bottle', 'bottles'],
  ['bund', 'bunde', 'bd', 'bunch', 'bunches'],
  ['zehe', 'zehen', 'clove', 'cloves'],
  ['stück', 'stücke', 'stk', 'st', 'piece', 'pieces'],
  [
    'pck',
    'pkg',
    'pkt',
    'päckchen',
    'packung',
    'packungen',
    'pack',
    'packs',
    'package',
    'packages',
    'packet',
    'packets',
  ],
  ['tüte', 'tüten'],
  ['becher'],
  ['tasse', 'tassen'],
  ['cup', 'cups'],
  ['scheibe', 'scheiben', 'slice', 'slices'],
  ['handvoll', 'handful', 'handfuls'],
  ['zweig', 'zweige', 'sprig', 'sprigs'],
  ['blatt', 'blätter', 'leaf', 'leaves'],
  ['stange', 'stangen', 'stalk', 'stalks'],
  ['kopf', 'köpfe', 'head', 'heads'],
  ['knolle', 'knollen'],
  ['würfel', 'cube', 'cubes'],
  ['tropfen', 'drop', 'drops'],
  ['spritzer', 'schuss', 'dash', 'dashes', 'splash'],
  ['kugel', 'kugeln'],
  ['cm', 'zentimeter'],
  ['oz', 'ounce', 'ounces'],
  ['fl oz', 'fl. oz', 'fluid ounce', 'fluid ounces'],
  ['lb', 'lbs', 'pound', 'pounds'],
]; //

/// What spellings of the same unit have in common: "TL", "Teelöffel".
String unitKey(String name) {
  final word = name.toLowerCase();
  return _unitGroups
          .where((group) => group.contains(word))
          .firstOrNull
          ?.first ??
      word;
}

/// What singular and plural of the same food have in common.
String foodKey(String name) => _stem(foldText(name));

/// A second measure after a slash: "g/7oz ", "oz / 200 g ".
final _secondMeasure = RegExp(
  r'^(\p{L}+)\s*/\s*((?:\d+(?:[.,]\d+)?|[½¼¾⅓⅔⅛])\s*(\p{L}+))\.?\s+',
  unicode: true,
);

/// What a unit is like: "gehäufte EL", "große Dose".
final _unitSize = RegExp(
  r'^(?:geh(?:äuft|\.)|gestr(?:ichen|\.)|gro(?:ß|ss)|klein|mittelgro(?:ß|ss)'
  r'|heaped|heaping|level|large|small|medium)(?:e[nrsm]?)?$',
  caseSensitive: false,
);

/// The unit at the start of [text], and what follows it. `null` if there is
/// none, or nothing follows: "2 Zehen" are the food.
({NamedRef unit, String size, String rest})? _takeUnit(
  String text,
  List<Unit> units,
) {
  final words = text.split(' ');
  var first = 0;
  while (first < words.length - 1 && _unitSize.hasMatch(words[first])) {
    first++;
  }
  for (final length in [2, 1]) {
    final end = first + length;
    if (end >= words.length) continue;
    final written = words
        .sublist(first, end)
        .join(' ')
        .replaceFirst(RegExp(r'[.,;:]+$'), '');
    if (written.isEmpty) continue;
    final unit = _unit(written, units);
    if (unit == null) continue;
    final rest = words
        .sublist(end)
        .join(' ')
        .replaceFirst(RegExp('^of ', caseSensitive: false), '');
    return (unit: unit, size: words.take(first).join(' '), rest: rest);
  }
  return null;
}

NamedRef? _unit(String written, List<Unit> units) {
  final word = written.toLowerCase();
  Unit? named(String name) => units
      .where(
        (u) =>
            u.name.toLowerCase() == name || u.pluralName?.toLowerCase() == name,
      )
      .firstOrNull;
  if (named(word) case final unit?) return NamedRef.unit(unit);
  for (final group in _unitGroups) {
    if (!group.contains(word)) continue;
    for (final name in group) {
      if (named(name) case final unit?) return NamedRef.unit(unit);
    }
    return NamedRef(name: written);
  }
  return null;
}

/// Words that start an addition after the food: "Öl zum Braten".
const _additions = {
  'zum', 'zur', 'für', 'nach', 'oder', 'aus', 'in', 'im', 'mit', 'ohne', //
  'for', 'to', 'or', 'with', 'without', 'from', 'such', 'like', //
};

/// Words after which nothing says what kind of word came before.
final _stops = {
  ..._additions.where((word) => word != 'oder'),
  'von', 'vom', 'wie', 'as', 'by', //
};

/// "Größe M", "Gr. L"
final _size = RegExp(r'^(?:größe|gr\.|size)$', caseSensitive: false);

/// Words that link two others: what follows one doesn't stand alone.
const _links = {'und', 'u.', 'and', '&', '+', 'sowie', 'oder', 'or', 'bis'};

/// German words that describe a food, by their start: "frische",
/// "gemahlener", "tiefgekühlte". Nouns can look the same ("Gewürzgurken").
final _describingGerman = RegExp(
  r'^(?:frisch|gro(?:ß|ss)|klein|mittelgro(?:ß|ss)|fein|grob|reif|weich|kalt'
  r'|warm|heiß|flüssig|ganz|halb|dünn|dick|zimmerwarm|unbehandelt|passiert'
  r'|püriert|mariniert|entsteint|tiefgekühlt|vorgekocht|abgetropft'
  r'|(?:auf|ab|an|zer|vor|klein|fein|grob)?ge\p{L}{3,}(?:t|en))'
  r'(?:e|er|es|en|em)?$',
  caseSensitive: false,
  unicode: true,
);

final _describing = RegExp(
  r'^(?:bio|tk'
  r'|chopped|diced|sliced|minced|peeled|grated|shredded|crushed|cooked|melted'
  r'|softened|toasted|beaten|sifted|cubed|halved|pitted|rinsed|drained|thawed'
  r'|frozen|fresh|freshly|finely|roughly|coarsely|thinly|lightly|large|small'
  r'|medium|medium-sized|big|ripe|organic)$',
  caseSensitive: false,
);

/// Names whose first word looks like a description but says what it is.
final _names = {
  for (final name in [
    'saure Sahne', 'süße Sahne', 'saure Gurke', 'saure Gurken', //
    'rote Bete', 'rote Beete', 'rote Linsen', 'gelbe Linsen', //
    'grüne Bohnen', 'weiße Bohnen', 'schwarze Bohnen', 'dicke Bohnen', //
    'grüner Spargel', 'weißer Spargel', 'grüner Tee', 'schwarzer Tee', //
    'schwarzer Pfeffer', 'weißer Pfeffer', 'weiße Schokolade', //
    'dunkle Schokolade', 'brauner Zucker', 'süßer Senf', 'gemischtes Hack', //
    'gemischtes Hackfleisch', 'getrocknete Tomaten', 'passierte Tomaten', //
    'stückige Tomaten', 'gemahlene Mandeln', 'gemahlene Haselnüsse', //
  ])
    foldText(name),
};

/// Whether [word] describes what comes [later] rather than being a name: one
/// of the known words, or, as German writes nouns with a capital, any word in
/// lower case before one.
bool _describes(String word, Iterable<String> rest) {
  final later = rest.takeWhile((w) => !_stops.contains(w.toLowerCase()));
  final bare = word.replaceAll(RegExp(r'[,;.]+$'), '');
  if (_links.contains(word.toLowerCase()) || _describing.hasMatch(bare)) {
    return true;
  }
  if (!_isCapitalized(bare)) {
    return later.any(_isCapitalized) || _describingGerman.hasMatch(bare);
  }
  // At the start of a line: "Frische Petersilie", "Frisch gemahlener Pfeffer".
  final next = later.firstOrNull;
  return next != null &&
      _describingGerman.hasMatch(bare) &&
      later.any(_isCapitalized) &&
      (_isCapitalized(next) ||
          _links.contains(next.toLowerCase()) ||
          _describingGerman.hasMatch(next));
}

/// Whether [word] describes the food before it: "Zwiebel gewürfelt".
bool _describesAlone(String word) {
  final bare = word.replaceAll(RegExp(r'[,;.]+$'), '');
  return !_isCapitalized(bare) &&
      (_describing.hasMatch(bare) || _describingGerman.hasMatch(bare));
}

bool _isCapitalized(String word) =>
    RegExp(r'^\p{Lu}\p{L}', unicode: true).hasMatch(word);

/// Whether a food's name can start at [start] in [words] (up to [end]): only
/// describing words before it, and it isn't one half of "Salz und Pfeffer".
bool _canStart(List<String> words, int start, int end) {
  if (start == 0) return true;
  bool isLink(String word) => _links.contains(word.toLowerCase());
  if (isLink(words[start]) || isLink(words[start - 1])) return false;
  final name = words.sublist(start, end);
  return words.take(start).every((word) => _describes(word, name));
}

/// The one of [foods] called [name]: exactly, else but for its ending
/// ("Maronen", "Marone").
Food? _find(String name, Iterable<Food> foods) {
  final folded = foldText(name);
  final stem = _stem(folded);
  Food? similar;
  for (final food in foods) {
    for (final known in [food.name, ?food.pluralName]) {
      final other = foldText(known);
      if (other == folded) return food;
      if (_stem(other) == stem) similar ??= food;
    }
  }
  return similar;
}

/// [word] without the ending a plural may add.
String _stem(String word) {
  if (word.toLowerCase() == 'eier') return word.substring(0, 2);
  for (final ending in ['en', 'es', 'n', 'e', 's']) {
    if (word.length - ending.length >= 3 && word.endsWith(ending)) {
      return word.substring(0, word.length - ending.length);
    }
  }
  return word;
}
