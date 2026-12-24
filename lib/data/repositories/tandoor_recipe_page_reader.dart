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
  Future<RecipePage> read(Uri url, {CancelSignal? cancel}) {
    final token = CancelToken();
    unawaited(cancel?.whenCancelled.then((_) => token.cancel()));
    return _read(url, token);
  }

  /// In the user's language, or [inEnglish]. Tandoor translates some of the
  /// recipe, too, such as the symbols of Thermomix recipes, so English is
  /// only for an error in a language not known here.
  Future<RecipePage> _read(
    Uri url,
    CancelToken token, {
    bool inEnglish = false,
  }) async {
    final Response<Object?> response;
    try {
      response = await _dio.post<Object?>(
        '/api/recipe-from-source/',
        data: {'url': url.toString()},
        cancelToken: token,
        options: inEnglish ? Options(headers: {'Accept-Language': 'en'}) : null,
      );
    } on DioException catch (e) {
      if (e.response case Response(statusCode: 400, :final data)
          when !inEnglish && _refusal(data) == null) {
        return _read(url, token, inEnglish: true);
      }
      final problem = switch (e.response) {
        Response(statusCode: 400, :final data) =>
          _refusal(data) ?? RecipePageProblem.unreachable,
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
  /// language; `null` for one that isn't known here.
  static RecipePageProblem? _refusal(Object? data) => switch (data) {
    {'msg': final String text} => switch (text) {
      'No usable data could be found.' ||
      'Es konnten keine passenden Daten gefunden werden.' =>
        RecipePageProblem.noRecipe,
      'Connection Refused.' ||
      'Verbindung fehlgeschlagen.' => RecipePageProblem.unreachable,
      // With the status the page answered.
      _ when text.contains(RegExp(r'\b[45]\d\d\b')) =>
        RecipePageProblem.unreachable,
      _ => null,
    },
    _ => null,
  };
}
