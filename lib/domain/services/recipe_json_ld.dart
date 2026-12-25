import 'dart:convert';

import 'text_match.dart';

/// Why a pasted text can't be imported.
enum JsonLdProblem {
  /// Not JSON at all.
  invalidJson,

  /// JSON, but without a schema.org `Recipe` in it.
  noRecipe,
}

/// Thrown by [parseRecipeJsonLd].
class JsonLdException implements Exception {
  const JsonLdException(this.problem);

  final JsonLdProblem problem;

  @override
  String toString() => 'JsonLdException: ${problem.name}';
}

/// A schema.org `Recipe` as read from JSON-LD: plain text only, HTML removed.
/// Whatever is missing or can't be read is empty.
class JsonLdRecipe {
  const JsonLdRecipe({
    this.name = '',
    this.description = '',
    this.servings = 1,
    this.servingsText = '',
    this.workingTime = Duration.zero,
    this.waitingTime = Duration.zero,
    this.keywords = const [],
    this.sourceUrl,
    this.ingredients = const [],
    this.steps = const [],
    this.images = const [],
  });

  final String name;
  final String description;
  final int servings;

  /// What a serving is ("Stück"), empty for portions or persons.
  final String servingsText;
  final Duration workingTime;
  final Duration waitingTime;

  /// Keywords, category and cuisine, each once.
  final List<String> keywords;
  final String? sourceUrl;

  /// The ingredient lines ("200 g Mehl").
  final List<String> ingredients;
  final List<({String name, String instruction})> steps;

  /// The addresses of its photos.
  final List<String> images;
}

/// How deep recipes are looked for; real pages nest them a few levels deep.
const _maxDepth = 12;

/// The longest text Tandoor stores for the name of a step, a keyword and the
/// servings.
const _maxStepName = 128;
const _maxKeyword = 64;
const _maxServingsText = 32;

/// More is a mistake in the data, e.g. grams.
const _maxServings = 1000;
const _maxTime = Duration(days: 60);

/// Reads the schema.org `Recipe` in [text]: a JSON-LD object, an array or an
/// `@graph` with one, or HTML with JSON-LD in its `script` tags. With several,
/// the first that has ingredients or instructions counts.
///
/// Throws a [JsonLdException] if there is none.
JsonLdRecipe parseRecipeJsonLd(String text) {
  final scripts = [
    for (final match in _script.allMatches(text))
      if (match.group(1)!.toLowerCase().contains('ld+json')) match.group(2)!,
  ];
  final recipes = <Map<String, Object?>>[];
  var anyJson = false;
  for (final source in scripts.isEmpty ? [text] : scripts) {
    final json = _decode(source);
    if (json == null) continue;
    anyJson = true;
    _collectRecipes(json, recipes, 0);
  }
  if (!anyJson) throw const JsonLdException(JsonLdProblem.invalidJson);
  if (recipes.isEmpty) throw const JsonLdException(JsonLdProblem.noRecipe);
  final recipe =
      recipes
          .where(
            (r) =>
                _ingredients(r).isNotEmpty ||
                _steps(r['recipeInstructions']).isNotEmpty,
          )
          .firstOrNull ??
      recipes.first;
  return _read(recipe);
}

final _script = RegExp(
  r'<script\b([^>]*)>(.*?)</script\s*>',
  caseSensitive: false,
  dotAll: true,
);

/// [source] as JSON, `null` if it is none. Line breaks and tabs inside of
/// strings, which JSON forbids but some sites have, are read as spaces.
Object? _decode(String source) {
  final trimmed = source.replaceAll('\uFEFF', '').trim();
  for (final candidate in [
    trimmed,
    trimmed.replaceAll(RegExp(r'[\u0000-\u001F]+'), ' '),
  ]) {
    try {
      return jsonDecode(candidate);
    } on FormatException {
      continue;
    }
  }
  return null;
}

void _collectRecipes(
  Object? json,
  List<Map<String, Object?>> recipes,
  int depth,
) {
  if (depth > _maxDepth) return;
  switch (json) {
    case final List<Object?> list:
      for (final item in list) {
        _collectRecipes(item, recipes, depth + 1);
      }
    case final Map<String, Object?> map:
      if (_isType(map, 'recipe')) recipes.add(map);
      for (final value in map.values) {
        _collectRecipes(value, recipes, depth + 1);
      }
  }
}

/// Whether [map] is of the schema.org type [type] (lower case), written as
/// `Recipe`, `schema:Recipe` or `https://schema.org/Recipe`.
bool _isType(Map<String, Object?> map, String type) => _list(map['@type']).any(
  (value) =>
      value is String &&
      value.split(RegExp('[/:#]')).last.trim().toLowerCase() == type,
);

JsonLdRecipe _read(Map<String, Object?> recipe) {
  final (:servings, :text) = _servings(recipe['recipeYield']);
  final prep = _duration(recipe['prepTime']);
  final cook = _duration(recipe['cookTime']);
  final total = _duration(recipe['totalTime']);
  // The total also counts resting, which has no field of its own.
  final (working, waiting) = switch ((prep, cook)) {
    (Duration.zero, Duration.zero) => (total, Duration.zero),
    (Duration.zero, _) => (Duration.zero, total > cook ? total : cook),
    _ => (prep, total > prep + cook ? total - prep : cook),
  };
  return JsonLdRecipe(
    name: _text(recipe['name'] ?? recipe['headline']),
    description: _text(recipe['description'], lines: true),
    servings: servings,
    servingsText: text,
    workingTime: working,
    waitingTime: waiting,
    keywords: _keywords(recipe),
    sourceUrl: _url(recipe),
    ingredients: _ingredients(recipe),
    steps: _steps(recipe['recipeInstructions']),
    images: _images(recipe['image']),
  );
}

/// More is unlikely to be of the finished dish.
const _maxImages = 10;

/// The addresses in [value]: a text, an `ImageObject`, or a list of them.
/// Relative ones are left out; the page they belong to isn't known for sure.
List<String> _images(Object? value) {
  final found = <String>{};
  for (final image in _list(value)) {
    final addresses = switch (image) {
      {'url': final url?} => _list(url),
      {'contentUrl': final url?} => _list(url),
      _ => [image],
    };
    for (final address in addresses) {
      if (address is! String) continue;
      final url = Uri.tryParse(address.trim());
      if (url == null || url.host.isEmpty) continue;
      if (url.isScheme('https') || url.isScheme('http')) {
        found.add(url.toString());
      }
    }
  }
  return found.take(_maxImages).toList();
}

List<Object?> _list(Object? value) => switch (value) {
  null => const [],
  final List<Object?> list => list,
  _ => [value],
};

/// The plain text of [value]: a text, a number, or an object with a name or
/// value; of a list, the first one that has any. Line breaks are kept only
/// with [lines].
String _text(Object? value, {bool lines = false}) {
  switch (value) {
    case final String text:
      final plain = plainText(text);
      return lines ? plain : plain.replaceAll('\n', ' ');
    case final num number:
      return '$number';
    case final Map<String, Object?> map:
      for (final key in ['@value', 'name', 'text']) {
        final text = map[key] is Map ? '' : _text(map[key], lines: lines);
        if (text.isNotEmpty) return text;
      }
      return '';
    case final List<Object?> list:
      for (final item in list) {
        final text = item is List ? '' : _text(item, lines: lines);
        if (text.isNotEmpty) return text;
      }
      return '';
    default:
      return '';
  }
}

List<String> _ingredients(Map<String, Object?> recipe) {
  final value = recipe['recipeIngredient'] ?? recipe['ingredients'];
  return [
    for (final item in _list(value))
      for (final line in _text(item, lines: true).split('\n'))
        if (line.isNotEmpty) line,
  ];
}

/// The steps of `recipeInstructions`: a text with one step per line, texts,
/// `HowToStep`s, or `HowToSection`s of them, whose name goes to their first
/// step.
List<({String name, String instruction})> _steps(
  Object? value, [
  int depth = 0,
]) {
  if (depth > _maxDepth) return const [];
  switch (value) {
    case final String text:
      return [
        for (final line in plainText(text).split('\n'))
          if (_withoutNumber(line) case final step when step.isNotEmpty)
            (name: '', instruction: _withoutTemplates(step)),
      ];
    case final List<Object?> list:
      return [for (final item in list) ..._steps(item, depth + 1)];
    case final Map<String, Object?> map:
      // The step of a ListItem.
      if (map['item'] case final item? when item is! String) {
        return _steps(item, depth + 1);
      }
      final name = _withoutNumber(_text(map['name']));
      final items = map['itemListElement'];
      final text = _text(map['text'] ?? map['description'], lines: true);
      if (_isType(map, 'howtostep') || items == null) {
        // The text of some is in its directions only.
        final body = text.isNotEmpty
            ? text
            : _steps(items, depth + 1).map((s) => s.instruction).join('\n');
        return _named(name, [
          if (body.isNotEmpty || name.isNotEmpty)
            (name: '', instruction: _withoutTemplates(_withoutNumber(body))),
        ]);
      }
      return _named(name, _steps(items, depth + 1), isSection: true);
    default:
      return const [];
  }
}

/// [steps] with [name] at the first one, unless it has a name or its text
/// starts the same (some sites repeat it). The name of a section is always
/// kept, before that of its first step.
List<({String name, String instruction})> _named(
  String name,
  List<({String name, String instruction})> steps, {
  bool isSection = false,
}) {
  if (name.isEmpty || steps.isEmpty) return steps;
  final first = steps.first;
  final start = foldText(name.replaceFirst(RegExp(r'\s*(…|\.{2,})$'), ''));
  if (first.instruction.isEmpty) {
    return [(name: '', instruction: _withoutTemplates(name)), ...steps.skip(1)];
  }
  if (!isSection &&
      (first.name.isNotEmpty ||
          foldText(first.instruction).startsWith(start))) {
    return steps;
  }
  final full = first.name.isEmpty ? name : '$name: ${first.name}';
  if (full.runes.length > _maxStepName) {
    return [
      (
        name: first.name,
        instruction: '${_withoutTemplates(name)}\n\n${first.instruction}',
      ),
      ...steps.skip(1),
    ];
  }
  return [(name: full, instruction: first.instruction), ...steps.skip(1)];
}

/// [line] without its number ("1. ", "2) ", "Schritt 3: ").
String _withoutNumber(String line) => line
    .replaceFirst(
      RegExp(
        r'^\s*(?:(?:schritt|step)\s*\d{1,2}\s*[.:)\-–]?(?:\s+|$)|\d{1,2}[.)]\s+)',
        caseSensitive: false,
      ),
      '',
    )
    .trim();

/// Tandoor runs step texts as templates; an imported text is only text.
String _withoutTemplates(String text) =>
    text.replaceAllMapped(RegExp(r'\{(?=[{%#])'), (_) => '{ ');

final _generic = RegExp(
  r'^(?:portion(?:en|s)?|serving(?:s)?|person(?:en|s)?|people|pers\.?|port\.?)$',
  caseSensitive: false,
);

/// A number that can count servings: not a weight or volume, or the size of a
/// pan ("9-inch", "26er", "20 x 30 cm").
final _count = RegExp(
  r'(?<![\d.,/x×]|[x×]\s)(\d{1,6})(?![\d/])(?:[.,]\d+)?'
  r'(?!\s*-?\s*(?:inch|in\b|["″]|cm\b|mm\b|er\b|kg\b|g\b|ml\b|l\b|[x×]\s*\d))'
  r'(?:\s*(?:-|–|bis|to)\s*\d{1,6})?\s*(.*)$',
  caseSensitive: false,
);

({int servings, String text}) _servings(Object? value) {
  final found = <({int number, String unit})>[];
  for (final item in _list(value)) {
    final text = switch (item) {
      final Map<String, Object?> map =>
        '${_text(map['value'] ?? map['minValue'])} '
            '${_text(map['unitText'] ?? map['name'])}',
      _ => _text(item),
    };
    final match = _count.firstMatch(text);
    if (match == null) continue;
    final number = int.parse(match.group(1)!);
    if (number < 1 || number > _maxServings) continue;
    found.add((number: number, unit: match.group(2)!.trim()));
  }
  if (found.isEmpty) return (servings: 1, text: '');
  // One that says servings is right: ["1 pie", "8 servings"].
  for (final (:number, :unit) in found) {
    if (_generic.hasMatch(unit)) return (servings: number, text: '');
  }
  final servings = found.first.number;
  return (
    servings: servings,
    text:
        found
            .where(
              (f) =>
                  f.number == servings &&
                  f.unit.isNotEmpty &&
                  f.unit.runes.length <= _maxServingsText,
            )
            .firstOrNull
            ?.unit ??
        '',
  );
}

final _iso = RegExp(
  r'^P(?:([\d.,]+)Y)?(?:([\d.,]+)M)?(?:([\d.,]+)W)?(?:([\d.,]+)D)?'
  r'(?:T(?:([\d.,]+)H)?(?:([\d.,]+)M)?(?:([\d.,]+)S)?)?$',
  caseSensitive: false,
);

/// An ISO 8601 duration (`PT1H30M`) in whole minutes; zero for anything else.
Duration _duration(Object? value) {
  final match = _iso.firstMatch(_text(value).replaceAll(' ', ''));
  if (match == null) return Duration.zero;
  double part(int group) =>
      double.tryParse(match.group(group)?.replaceAll(',', '.') ?? '') ?? 0;
  final minutes =
      ((part(3) * 7 + part(4)) * 24 + part(5)) * 60 + part(6) + part(7) / 60;
  if (minutes > _maxTime.inMinutes) return Duration.zero;
  return Duration(minutes: minutes.round());
}

List<String> _keywords(Map<String, Object?> recipe) {
  final seen = <String>{};
  return [
    for (final key in ['recipeCategory', 'recipeCuisine', 'keywords'])
      for (final item in _list(recipe[key]))
        for (final part in _text(item).split(','))
          if (part.trim() case final keyword
              when keyword.isNotEmpty &&
                  keyword.runes.length <= _maxKeyword &&
                  !keyword.contains('://') &&
                  seen.add(foldText(keyword)))
            keyword,
  ];
}

String? _url(Map<String, Object?> recipe) {
  final page = recipe['mainEntityOfPage'];
  for (final value in [
    recipe['url'],
    page is Map ? page['@id'] ?? page['url'] : page,
    recipe['@id'],
  ]) {
    final uri = value is String ? Uri.tryParse(value.trim()) : null;
    if (uri != null &&
        (uri.isScheme('https') || uri.isScheme('http')) &&
        uri.host.isNotEmpty) {
      return value! as String;
    }
  }
  return null;
}

/// [html] as plain text: tags removed, entities decoded, each block or line
/// break on a line of its own, without blank lines and repeated spaces.
String plainText(String html) {
  var text = html;
  // Some sites encode twice ("&amp;uuml;").
  for (var i = 0; i < 2; i++) {
    text = _decodeEntities(text);
  }
  return text
      .replaceAll(
        RegExp(
          r'<(?:br|/?p|/?div|/?li|/?ul|/?ol|/?h\d)\b[^>]*>',
          caseSensitive: false,
        ),
        '\n',
      )
      .replaceAll(RegExp('</?[a-zA-Z][^>]*>'), '')
      .split(RegExp(r'[\r\n\u2028]+'))
      .map((line) => line.replaceAll(RegExp(r'[\s\u200B\u00AD]+'), ' ').trim())
      .where((line) => line.isNotEmpty)
      .join('\n');
}

String _decodeEntities(String text) => text.replaceAllMapped(
  RegExp('&(#[0-9]{1,7}|#[xX][0-9a-fA-F]{1,6}|[a-zA-Z][a-zA-Z0-9]{1,8});'),
  (match) {
    final entity = match.group(1)!;
    if (!entity.startsWith('#')) return _entities[entity] ?? match.group(0)!;
    final code = entity[1].toLowerCase() == 'x'
        ? int.parse(entity.substring(2), radix: 16)
        : int.parse(entity.substring(1));
    final valid =
        code > 0 && code <= 0x10FFFF && !(code >= 0xD800 && code <= 0xDFFF);
    return valid ? String.fromCharCode(code) : '';
  },
);

const _entities = {
  'amp': '&', 'lt': '<', 'gt': '>', 'quot': '"', 'apos': "'", 'nbsp': ' ', //
  'auml': 'ä', 'ouml': 'ö', 'uuml': 'ü', 'Auml': 'Ä', 'Ouml': 'Ö', //
  'Uuml': 'Ü', 'szlig': 'ß', 'eacute': 'é', 'egrave': 'è', 'ecirc': 'ê', //
  'agrave': 'à', 'acirc': 'â', 'aacute': 'á', 'ccedil': 'ç', 'icirc': 'î', //
  'iacute': 'í', 'ntilde': 'ñ', 'oacute': 'ó', 'ocirc': 'ô', 'ucirc': 'û', //
  'uacute': 'ú', 'ugrave': 'ù', 'deg': '°', 'frac12': '½', 'frac14': '¼', //
  'frac34': '¾', 'ndash': '–', 'mdash': '—', 'hellip': '…', 'rsquo': '’', //
  'lsquo': '‘', 'sbquo': '‚', 'ldquo': '“', 'rdquo': '”', 'bdquo': '„', //
  'laquo': '«', 'raquo': '»', 'times': '×', 'euro': '€', 'bull': '•', //
  'middot': '·', 'shy': '', 'thinsp': ' ', 'ensp': ' ', 'emsp': ' ', //
  'zwnj': '', 'zwj': '', 'reg': '®', 'trade': '™', 'copy': '©', //
};
