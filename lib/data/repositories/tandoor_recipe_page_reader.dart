import 'dart:async';

import 'package:dio/dio.dart';

import '../../core/cancellation.dart';
import '../../core/failures.dart';
import '../../domain/repositories/recipe_page_reader.dart';
import '../api/api_failures.dart';
import '../mappers/recipe_page_mapper.dart';

/// [RecipePageReader] with Tandoor's importer, `POST /api/recipe-from-source/`
/// (docs/TANDOOR_API.md#recipe-import).
class TandoorRecipePageReader implements RecipePageReader {
  const TandoorRecipePageReader(this._dio);

  final Dio _dio;

  @override
  Future<RecipePage> read(Uri url, {CancelSignal? cancel}) async {
    final token = CancelToken();
    unawaited(cancel?.whenCancelled.then((_) => token.cancel()));
    final Response<Object?> response;
    try {
      response = await _dio.post<Object?>(
        '/api/recipe-from-source/',
        data: {'url': url.toString()},
        cancelToken: token,
      );
    } on DioException catch (e) {
      final problem = switch (e.response) {
        Response(statusCode: 400, :final data) => _refusal(data),
        Response(statusCode: 500) => RecipePageProblem.serverError,
        _ => null,
      };
      throw problem == null
          ? failureFromDioException(e)
          : RecipePageException(problem);
    }
    return switch (response.data) {
      final Map<String, Object?> json => recipePageFromJson(json),
      final body => throw ServerFailure(cause: body),
    };
  }

  /// Tandoor gives no code for what went wrong, only a text in the user's
  /// language.
  static RecipePageProblem _refusal(Object? data) => switch (data) {
    {'msg': final String text} when _noRecipe.contains(text) =>
      RecipePageProblem.noRecipe,
    _ => RecipePageProblem.unreachable,
  };

  static const _noRecipe = {
    'No usable data could be found.',
    'Es konnten keine passenden Daten gefunden werden.',
  };
}
