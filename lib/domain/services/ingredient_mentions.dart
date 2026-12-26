import '../models/ingredient.dart';
import 'text_match.dart';

/// Ingredients named in a step's text: `text.substring(start, end)` is the
/// word (or words), [ingredients] every line of the step with that food.
typedef IngredientMention = ({
  int start,
  int end,
  List<Ingredient> ingredients,
});

/// Finds the ingredients of a step in its text, so they can be highlighted.
///
/// It ignores case and knows German and English endings ("Apfel" in
/// "Äpfeln", "onion" in "onions"), adjectives in front ("brauner Zucker" in
/// "den braunen Zucker"), the noun alone if only one ingredient can be meant
/// ("Zwiebel" for "rote Zwiebel", "Öl" for "Olivenöl"), and names with more
/// after them ("Kreuzkümmel, gemahlen").
///
/// Only whole words count: neither "Ei" in "Eis" nor "Mehl" in
/// "Mehlschwitze". Where it can't be sure, it finds nothing: the ingredients
/// are listed below the text anyway.
class IngredientMentions {
  IngredientMentions(Iterable<Ingredient> ingredients) {
    final foods = <int, _Food>{};
    for (final ingredient in ingredients) {
      final food = ingredient.food;
      if (food == null || ingredient.isHeader) continue;
      foods
          .putIfAbsent(
            food.id,
            () => _Food([
              for (final name in {food.name, ?food.pluralName})
                if (_nameWords(name) case final words when words.isNotEmpty)
                  words,
            ]),
          )
          .ingredients
          .add(ingredient);
    }
    _foods = [...foods.values];
  }

  late final List<_Food> _foods;

  /// The mentions in [text], in order, never overlapping.
  List<IngredientMention> find(String text) {
    if (_foods.isEmpty) return const [];
    final words = [
      for (final match in _word.allMatches(text))
        (
          start: match.start,
          end: match.end,
          text: match.group(0)!.toLowerCase(),
        ),
    ];

    /// How many words from [at] on are one of the names of [food], 0 if none.
    int matchedWords(_Food food, int at) {
      var best = 0;
      for (final name in food.names) {
        if (name.length <= best || at + name.length > words.length) continue;
        var matches = true;
        for (var i = 0; matches && i < name.length; i++) {
          final last = i == name.length - 1;
          final word = words[at + i];
          matches =
              (_sameWord(name[i], word.text) ||
                  !last && _sameAdjective(name[i], word.text)) &&
              // Nothing but spaces to the next one.
              (last ||
                  text
                      .substring(word.end, words[at + i + 1].start)
                      .trim()
                      .isEmpty);
        }
        if (matches) best = name.length;
      }
      return best;
    }

    final found = <IngredientMention>[];
    for (var at = 0; at < words.length;) {
      final lengths = [for (final food in _foods) matchedWords(food, at)];
      final longest = lengths.reduce((a, b) => a > b ? a : b);
      var mentioned = [
        for (final (i, food) in _foods.indexed)
          if (longest > 0 && lengths[i] == longest) food,
      ];
      if (longest == 0) {
        mentioned = [
          for (final food in _foods)
            if (food.isShortenedTo(words[at].text)) food,
        ];
        // Which one is meant?
        if (mentioned.length > 1) mentioned = const [];
      }
      final length = longest == 0 ? 1 : longest;
      if (mentioned.isNotEmpty) {
        found.add((
          start: words[at].start,
          end: words[at + length - 1].end,
          ingredients: [for (final food in mentioned) ...food.ingredients],
        ));
      }
      at += length;
    }
    return found;
  }
}

/// A food of the step, with its names (singular, plural) as lower-case words.
class _Food {
  _Food(this.names);

  final List<List<String>> names;
  final ingredients = <Ingredient>[];

  /// Whether [word] may be short for it: the noun of "rote Zwiebel" or of the
  /// compound "Olivenöl".
  bool isShortenedTo(String word) => names.any((name) {
    if (name.length > 1) {
      return !name.any(_connectors.contains) &&
          !_description.hasMatch(name.last) &&
          _sameWord(name.last, word);
    }
    final folded = foldText(name.single);
    return _compoundNouns.any(
      (noun) =>
          _sameWord(noun, foldText(word)) &&
          [for (final ending in _endings) '$noun$ending', noun].any(
            (tail) =>
                folded.endsWith(tail) &&
                folded.length - tail.length >= _minCompoundStart,
          ),
    );
  });
}

/// A word, with its hyphens: "Karotten-Ingwer-Suppe" is one, and so is the
/// "Kirsch-" of "Kirsch- und Apfelsaft".
final _word = RegExp(
  r"[\p{L}\p{M}\p{N}]+(?:[-‐‑'’][\p{L}\p{M}\p{N}]+)*[-‐‑]?",
  unicode: true,
);

final _brackets = RegExp(r'\([^)]*\)?');

/// Descriptions after a name: "Parmesan gerieben", "Petersilie frisch".
final _description = RegExp(
  r'^(\p{Ll}*ge\p{Ll}+(t|en)|frisch|fein|grob|klein|groß|trocken|weich|kalt|'
  r'warm|ganz|bio|typ|type|edelsüß|scharf|mild|süß|sauer|natur|laktosefrei|'
  r'rot|gelb|grün|weiß|schwarz|braun|hell|dunkel|bunt)$',
  unicode: true,
);

final _letter = RegExp(r'\p{L}', unicode: true);

/// The words of a food's name that a text would use, in lower case. A number
/// ends it: "Milch 3,5%", "Mehl Type 550", "Sahne 30% Fett".
List<String> _nameWords(String name) {
  final words = [
    for (final match in _word.allMatches(
      name.replaceAll(_brackets, ' ').split(',').first,
    ))
      match.group(0)!,
  ];
  final number = words.indexWhere((word) => !_letter.hasMatch(word));
  if (number > 0) words.length = number;
  if (number == 0) return const [];
  while (words.length > 1 && _description.hasMatch(words.last.toLowerCase())) {
    words.removeLast();
  }
  return [for (final word in words) word.toLowerCase()];
}

/// Names with these are more than adjectives and a noun: the last word of
/// "Tomaten in Stücken" isn't the ingredient.
const _connectors = {
  'in', 'im', 'mit', 'ohne', 'aus', 'von', 'vom', 'zum', 'zur', 'für', //
  'und', 'oder', 'à', 'of', 'with', 'without', 'for', 'and', 'or', 'from',
};

/// Nouns (folded) that texts use alone for a compound: "Öl" for "Olivenöl".
/// Not every last part: "in Stücke schneiden" isn't about "Tomatenstücke".
const _compoundNouns = {
  'ol', 'mehl', 'zucker', 'essig', 'reis', 'kase', 'bruhe', 'milch', //
  'sahne', 'brot', 'nudel', 'fleisch', 'salz', 'pfeffer', 'tomate', //
  'zwiebel', 'kartoffel', 'bohne', 'linse', 'pilz', 'kurbis', 'senf', //
  'saft', 'wein', 'schokolade', 'joghurt', 'hefe', 'honig', 'sirup', //
  'wurst', 'schinken', 'fisch', 'kohl', 'nuss',
};

/// Fewer letters before it aren't a word of their own: "Eis" in "Reis".
const _minCompoundStart = 3;

/// Endings of nouns, German cases and plurals and English plurals.
const _endings = ['e', 'n', 'en', 'er', 'ern', 'es', 's'];

/// Those of very short nouns: "Eier", "Öle", but not "Eis".
const _shortEndings = ['e', 'er', 'ern'];

const _adjectiveEndings = ['e', 'er', 'en', 'em', 'es'];

/// Words (folded) that look like an ingredient with an ending, but aren't:
/// "mit Pfeffer salzen".
const _otherWords = {
  'salze', 'salzen', 'pfeffern', 'buttern', 'zuckern', 'ole', 'olen', //
  'mehlen', 'fette', 'fetten', 'fetter', 'fettes', 'wassern', 'fischen', //
  'reise', 'reisen', 'kohle', 'kohlen', 'weinen', 'muss', 'musse', //
  'mussen', 'rinde', 'rinden', 'hacke', 'hacken', 'schmalzen', 'beten',
};

/// Whether [text] is [name] in another form; both in lower case.
bool _sameWord(String name, String text) {
  if (name == text) return true;
  final a = foldText(name);
  final b = foldText(text);
  final (short, long) = a.length <= b.length ? (a, b) : (b, a);
  // "Apfel" and "Äpfel", but not "Topfen" (quark) and "Töpfen" (pots).
  if (_umlauts(name) != _umlauts(text) && short.endsWith('en')) return false;
  if (a == b) return true;
  if (b.isEmpty || _otherWords.contains(b)) return false;
  // "berry" and "berries".
  if (short.length > 3 &&
      short.endsWith('y') &&
      long == '${short.substring(0, short.length - 1)}ies') {
    return true;
  }
  return long.startsWith(short) &&
      (short.length < 3 ? _shortEndings : _endings).contains(
        long.substring(short.length),
      );
}

/// Whether [name] and [text] are an adjective with different endings:
/// "brauner" and "braunen".
bool _sameAdjective(String name, String text) {
  String stem(String word) {
    for (final ending in _adjectiveEndings) {
      if (word.endsWith(ending) && word.length - ending.length >= 3) {
        return word.substring(0, word.length - ending.length);
      }
    }
    return word;
  }

  return stem(name) == stem(text);
}

final _umlaut = RegExp('[äöü\u0308]');

int _umlauts(String word) => _umlaut.allMatches(word).length;
