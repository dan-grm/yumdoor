import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/repository_providers.dart';
import '../../domain/models/recipe_book.dart';
import '../common/reload_online.dart';

part 'book_providers.g.dart';

/// The books the user owns or that are shared with them, in the order
/// Tandoor gives.
///
/// Failures are shown with a retry button instead of retrying on their own.
@Riverpod(retry: _noRetry)
Future<List<RecipeBook>> books(Ref ref) =>
    reloadOnline(ref, ref.watch(bookRepositoryProvider).books());

/// How many recipes [book] holds. Read per tile, when it is built, so a
/// long list of books doesn't start all its counts at once; kept while the
/// tile scrolls out of view, and read again by pull to refresh.
@Riverpod(keepAlive: true, retry: _noRetry)
Future<int> bookRecipeCount(Ref ref, RecipeBook book) =>
    reloadOnline(ref, ref.watch(bookRepositoryProvider).recipeCount(book));

Duration? _noRetry(int retryCount, Object error) => null;
