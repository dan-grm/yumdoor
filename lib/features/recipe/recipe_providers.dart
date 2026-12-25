import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/offline.dart';
import '../../app/repository_providers.dart';
import '../../core/failures.dart';
import '../../domain/models/recipe.dart';
import '../../domain/models/recipe_picture.dart';

part 'recipe_providers.g.dart';

/// The recipe with its steps, shared by the recipe screen and cooking mode.
/// Loading it records a view for the "recently viewed" search order, like
/// opening a recipe in Tandoor; if that fails, it just isn't recorded.
///
/// Failures are shown with a retry button instead of retrying on their own.
@Riverpod(retry: _noRetry)
Future<Recipe> recipe(Ref ref, int id) async {
  final repository = ref.watch(recipeRepositoryProvider);
  final recipe = await repository.fetchRecipe(id);
  // Offline is read-only; a view then simply isn't recorded.
  if (!ref.read(isOfflineProvider)) {
    unawaited(_ignoreFailure(repository.recordView(id)));
  }
  return recipe;
}

/// The pictures of the recipe [id], the title picture first. Only that one
/// offline, for Tandoor's guests, and if the others can't be loaded.
@Riverpod(retry: _noRetry)
Future<List<RecipePicture>> recipePictures(Ref ref, int id) async {
  final title = await ref.watch(
    recipeProvider(id).selectAsync((recipe) => recipe.image),
  );
  if (!ref.watch(isOfflineProvider)) {
    try {
      final pictures = await ref
          .watch(recipePictureRepositoryProvider)
          .pictures(id, title: title);
      return pictures.all;
    } on Failure {
      // The recipe is of use without them.
    }
  }
  return [if (title != null) RecipePicture.title(title)];
}

Future<void> _ignoreFailure(Future<void> request) async {
  try {
    await request;
  } on Failure {
    // A missed view only makes the order less accurate.
  }
}

Duration? _noRetry(int retryCount, Object error) => null;
