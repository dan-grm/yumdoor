import 'dart:convert';

import '../../domain/models/recipe_draft.dart';
import '../../domain/repositories/recipe_page_reader.dart';
import '../../domain/services/recipe_json_ld.dart';
import 'mapping.dart';

/// The answer of `POST /api/recipe-from-source/`
/// (docs/TANDOOR_API.md#recipe-import). Read as plain JSON: its schema calls
/// fields required that are `null` in many answers (the unit of "1 Zwiebel",
/// servings).
///
/// The recipe goes through the reader for JSON-LD, so both ways to import
/// clean texts and split ingredient lines the same.
RecipePage recipePageFromJson(Map<String, Object?> json) {
  final recipe = json['recipe'];
  if (recipe is! Map<String, Object?>) {
    throw const RecipePageException(RecipePageProblem.noRecipe);
  }
  final description = _text(recipe['description']);
  final steps = _maps(recipe['steps']);
  final lines = [
    for (final step in steps)
      for (final ingredient in _maps(step['ingredients']))
        _text(ingredient['original_text']),
  ];
  final instructions = [
    for (final (index, step) in steps.indexed)
      index == 0
          ? _withoutDescription(_text(step['instruction']), description)
          : _text(step['instruction']),
  ].where((text) => text.trim().isNotEmpty).toList();
  final name = _text(recipe['name']);
  if (name.trim().isEmpty || (lines.isEmpty && instructions.isEmpty)) {
    throw const RecipePageException(RecipePageProblem.noRecipe);
  }
  final servings = recipe['servings'];
  // For a page that only has a number, a list or nothing, Tandoor sends that
  // as Python writes it: "4", "['4 Portionen']", "None".
  final servingsText = switch (_text(recipe['servings_text']).trim()) {
    final text when RegExp(r'^(?:None|\[.*|\d+)$').hasMatch(text) => '',
    final text => text,
  };
  final read = parseRecipeJsonLd(
    jsonEncode({
      '@type': 'Recipe',
      'name': name,
      'description': description,
      if (servings is int) 'recipeYield': '$servings $servingsText',
      'prepTime': _duration(recipe['working_time']),
      'cookTime': _duration(recipe['waiting_time']),
      'url': _text(recipe['source_url']),
      'recipeIngredient': lines,
      // One step per line only for a page without steps of its own.
      'recipeInstructions': instructions.length == 1
          ? instructions
          : [
              for (final text in instructions)
                {'@type': 'HowToStep', 'text': text},
            ],
    }),
  );
  final image = optionalUri(_text(recipe['image_url']));
  return RecipePage(
    recipe: read,
    keywords: [
      for (final keyword in _maps(recipe['keywords']))
        if (keyword['name'] case final String name when name.isNotEmpty)
          NamedRef(id: keyword['id'] as int?, name: name),
    ],
    image: image != null && (image.isScheme('https') || image.isScheme('http'))
        ? image
        : null,
    duplicates: [
      for (final duplicate in _maps(json['duplicates']))
        if (duplicate case {'id': final int id, 'name': final String name})
          (id: id, name: name),
    ],
  );
}

/// Tandoor puts a description of more than 256 characters before the first
/// step, too.
String _withoutDescription(String instruction, String description) {
  final repeated = '*$description*';
  return description.length > 256 && instruction.startsWith(repeated)
      ? instruction.substring(repeated.length)
      : instruction;
}

String _text(Object? value) => value is String ? value : '';

String _duration(Object? minutes) =>
    minutes is int && minutes > 0 ? 'PT${minutes}M' : '';

List<Map<String, Object?>> _maps(Object? value) =>
    value is List ? value.whereType<Map<String, Object?>>().toList() : const [];
