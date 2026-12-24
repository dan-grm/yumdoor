import 'dart:async';

import 'package:yumdoor/core/cancellation.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/domain/repositories/recipe_page_reader.dart';

/// [RecipePageReader] for tests: has [page], or throws [error].
class FakeRecipePageReader implements RecipePageReader {
  RecipePage? page;
  Exception? error;

  /// While set, reading waits for it, or until it is cancelled.
  Completer<void>? gate;

  final urls = <Uri>[];

  @override
  Future<RecipePage> read(Uri url, {CancelSignal? cancel}) async {
    urls.add(url);
    if (gate case final gate?) {
      await Future.any([gate.future, ?cancel?.whenCancelled]);
      if (cancel?.isCancelled ?? false) throw const CancelledFailure();
    }
    if (error case final error?) throw error;
    return page ??
        (throw const RecipePageException(RecipePageProblem.noRecipe));
  }
}
