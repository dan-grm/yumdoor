import '../../core/cancellation.dart';
import '../../core/failures.dart';
import '../models/food.dart';
import '../models/keyword.dart';
import '../models/recipe_draft.dart';
import '../models/recipe_query.dart';
import '../models/unit.dart';
import '../repositories/food_repository.dart';
import '../repositories/keyword_repository.dart';
import '../repositories/recipe_page_reader.dart';
import '../repositories/recipe_repository.dart';
import '../repositories/unit_repository.dart';
import 'ingredient_line.dart';
import 'recipe_json_ld.dart';
import 'text_match.dart';

/// An imported recipe, not saved yet.
class ImportedRecipe {
  const ImportedRecipe(this.draft, this.duplicate);

  final RecipeDraft draft;

  /// A recipe the space already has from the same address or with the same
  /// name.
  final ({int id, String name})? duplicate;
}

/// Turns a recipe from elsewhere, pasted or on a web page, into a draft for
/// the editor. It only
/// reads from the server: foods, units and keywords it doesn't have stay
/// names, which saving the draft creates.
class RecipeImporter {
  const RecipeImporter({
    required this._foods,
    required this._units,
    required this._keywords,
    required this._recipes,
    required this._pages,
  });

  final FoodRepository _foods;
  final UnitRepository _units;
  final KeywordRepository _keywords;
  final RecipeRepository _recipes;
  final RecipePageReader _pages;

  /// All units of a space; it has few.
  static const _unitLimit = 200;

  /// Enough to have the food among those that only contain its name ("Ei").
  static const _foodLimit = 100;
  static const _keywordLimit = 50;

  /// Requests at the same time.
  static const _parallel = 6;

  /// The recipe in the JSON-LD [text]. Throws a [JsonLdException] if it has
  /// none, and the failure of a request.
  Future<ImportedRecipe> fromJsonLd(String text) async {
    final draft = await _draft(parseRecipeJsonLd(text));
    return ImportedRecipe(draft, await _sameName(draft.name));
  }

  /// The recipe on the web page at [url]. Throws a [RecipePageException] if
  /// there is none, and the failure of a request.
  Future<ImportedRecipe> fromPage(Uri url, {CancelSignal? cancel}) async {
    final page = await _pages.read(url, cancel: cancel);
    final draft = await _draft(page.recipe);
    // Only those the space has, as in Tandoor's own importer. It misses some
    // of them ("ß").
    final others = await _lookUp<NamedRef>([
      for (final keyword in page.keywords)
        if (keyword.id == null) keyword.name,
    ], _keyword);
    return ImportedRecipe(
      draft.copyWith(
        keywords: _unique([
          for (final keyword in page.keywords)
            if (keyword.id != null)
              keyword
            else if (others[keyword.name] case final found?
                when found.id != null)
              found,
        ]),
        // As entered, not the page's canonical address: Tandoor compares it
        // with what is entered the next time.
        sourceUrl: url.toString(),
        imageUrls: [?page.image?.toString()],
      ),
      page.duplicates.firstOrNull ?? await _sameName(draft.name),
    );
  }

  /// A recipe of the space called [name].
  Future<({int id, String name})?> _sameName(String name) async {
    if (name.trim().isEmpty) return null;
    final folded = foldText(name.trim());
    try {
      final found = await _recipes.search(RecipeQuery(text: name.trim()));
      return found.items
          .where((recipe) => foldText(recipe.name.trim()) == folded)
          .map((recipe) => (id: recipe.id, name: recipe.name))
          .firstOrNull;
    } on Failure {
      // Only a warning is missing then.
      return null;
    }
  }

  Future<RecipeDraft> _draft(JsonLdRecipe recipe) async {
    final units = recipe.ingredients.isEmpty
        ? const <Unit>[]
        : await _units.autocomplete('', limit: _unitLimit);
    final lines = [
      for (final line in recipe.ingredients) IngredientLine.parse(line, units),
    ];
    final foods = await _lookUp<List<Food>>({
      for (final line in lines) ?line.foodQuery,
    }, (query) => _foods.autocomplete(query, limit: _foodLimit));
    final keywords = await _lookUp<NamedRef>(recipe.keywords, _keyword);
    final ingredients = _unified([
      for (final line in lines) line.toDraft(foods[line.foodQuery] ?? const []),
    ]);
    // JSON-LD doesn't say which step an ingredient is for.
    final steps = [
      for (final (index, step) in recipe.steps.indexed)
        StepDraft(
          name: step.name,
          instruction: step.instruction,
          ingredients: index == 0 ? ingredients : const [],
        ),
    ];
    return RecipeDraft(
      imported: true,
      name: recipe.name,
      imageUrls: recipe.images,
      description: recipe.description,
      servings: recipe.servings,
      servingsText: recipe.servingsText,
      workingTime: recipe.workingTime,
      waitingTime: recipe.waitingTime,
      keywords: _unique([for (final name in recipe.keywords) keywords[name]!]),
      sourceUrl: recipe.sourceUrl,
      steps: steps.isEmpty && ingredients.isNotEmpty
          ? [StepDraft(ingredients: ingredients)]
          : steps,
    );
  }

  Future<NamedRef> _keyword(String name) async {
    final folded = foldText(name);
    // The server doesn't find "ß" with "ss"; the names are compared here.
    final part = name
        .split(RegExp('ss|ß', caseSensitive: false))
        .reduce((a, b) => b.length > a.length ? b : a)
        .trim();
    final found = await _keywords.autocomplete(
      part.length < 3 ? name : part,
      limit: _keywordLimit,
    );
    final Keyword? keyword = found
        .where((keyword) => foldText(keyword.name) == folded)
        .firstOrNull;
    return keyword == null ? NamedRef(name: name) : NamedRef.keyword(keyword);
  }

  /// [ingredients] with one name for each new food and unit, the first one
  /// used: "1 cup" and "2 cups" are not two new units.
  List<IngredientDraft> _unified(List<IngredientDraft> ingredients) {
    final foods = <String, NamedRef>{};
    final units = <String, NamedRef>{};
    NamedRef? first(
      NamedRef? ref,
      Map<String, NamedRef> known,
      String Function(String name) key,
    ) => ref == null || ref.id != null
        ? ref
        : known.putIfAbsent(key(ref.name), () => ref);
    return [
      for (final ingredient in ingredients)
        ingredient.copyWith(
          food: first(ingredient.food, foods, foodKey),
          unit: first(ingredient.unit, units, unitKey),
        ),
    ];
  }

  /// What [load] gives for each of [keys], a few at a time.
  Future<Map<String, T>> _lookUp<T>(
    Iterable<String> keys,
    Future<T> Function(String key) load,
  ) async {
    final results = <String, T>{};
    final all = keys.toSet().toList();
    for (var i = 0; i < all.length; i += _parallel) {
      final batch = all.skip(i).take(_parallel).toList();
      final loaded = await Future.wait(batch.map(load));
      results.addAll(Map.fromIterables(batch, loaded));
    }
    return results;
  }

  List<NamedRef> _unique(List<NamedRef> refs) {
    final ids = <int>{};
    return [
      for (final ref in refs)
        if (ref.id == null || ids.add(ref.id!)) ref,
    ];
  }
}
