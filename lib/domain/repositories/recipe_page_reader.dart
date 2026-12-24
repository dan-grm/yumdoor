import '../../core/cancellation.dart';
import '../models/recipe_draft.dart';
import '../services/recipe_json_ld.dart';

/// Reads recipes from web pages, through the server: the app itself sends no
/// request to the page.
abstract interface class RecipePageReader {
  /// The recipe on the page at [url], as the page has it. Nothing is written.
  /// [url] must have passed `parseImportUrl`: there are links for which
  /// Tandoor saves something right away.
  ///
  /// Throws a [RecipePageException] if there is none to be had, and a
  /// `Failure` if the request to the server fails.
  Future<RecipePage> read(Uri url, {CancelSignal? cancel});
}

/// A recipe read from a page.
class RecipePage {
  const RecipePage({
    required this.recipe,
    this.keywords = const [],
    this.image,
    this.duplicates = const [],
  });

  /// Without keywords, which are in [keywords].
  final JsonLdRecipe recipe;

  /// Those the space has, with their id, and others, among them the page's
  /// site and author, without.
  final List<NamedRef> keywords;

  /// The photo on the page, for `RecipeRepository.importImage`. Not to be
  /// loaded by the app: that would be a request to a third party.
  final Uri? image;

  /// The recipes the space has from the same address.
  final List<({int id, String name})> duplicates;
}

enum RecipePageProblem {
  /// The page can't be loaded, or refuses the server.
  unreachable,

  /// The page has no recipe that can be read.
  noRecipe,

  /// Tandoor failed on it: the page was too slow, or it's an address Tandoor
  /// doesn't open, such as one in the local network.
  serverError,
}

class RecipePageException implements Exception {
  const RecipePageException(this.problem);

  final RecipePageProblem problem;

  @override
  String toString() => 'RecipePageException: ${problem.name}';
}
