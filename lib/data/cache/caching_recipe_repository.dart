import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import '../../core/cancellation.dart';
import '../../core/failures.dart';
import '../../domain/models/image_upload.dart';
import '../../domain/models/diet.dart';
import '../../domain/models/recipe.dart';
import '../../domain/models/recipe_draft.dart';
import '../../domain/models/recipe_query.dart';
import '../../domain/models/recipe_sort.dart';
import '../../domain/models/recipe_summary.dart';
import '../../domain/models/result_page.dart';
import '../../domain/repositories/recipe_repository.dart';
import '../../domain/services/recipe_order.dart';
import '../../domain/services/text_match.dart';
import 'recipe_cache.dart';

/// Asks the server first and falls back to the [RecipeCache] when it can't be
/// reached ([OfflineFailure]).
///
/// Every recipe fetched is stored, with its image if [downloadImage] is
/// given. Search results are not stored; offline search goes through the
/// stored recipes instead.
///
/// One repository serves one session: once the cache is cleared (logout),
/// it stores nothing more, so a request that ends late can't bring the
/// previous user's recipes back.
class CachingRecipeRepository implements RecipeRepository {
  CachingRecipeRepository(this._remote, this._cache, {this.downloadImage})
    : _epoch = _cache.epoch;

  final RecipeRepository _remote;
  final RecipeCache _cache;

  /// `RecipeCache.epoch` when this session started.
  final int _epoch;

  /// The image at a URL, `null` if it shouldn't be stored. May throw.
  final Future<Uint8List?> Function(Uri url)? downloadImage;

  @override
  Future<Recipe> fetchRecipe(
    int id, {
    bool allowCached = true,
    bool opened = true,
  }) async {
    final Recipe recipe;
    try {
      // Not opened: neither stored nor taken from the cache, which would
      // count it as opened and could push out recipes the user did open.
      if (!opened) return await _remote.fetchRecipe(id, opened: false);
      recipe = await _remote.fetchRecipe(id);
    } on OfflineFailure {
      if (!allowCached || !opened) rethrow;
      return await _cache.get(id) ?? (throw const OfflineFailure());
    } on NotFoundFailure {
      // Deleted, or no longer shared with the user.
      await _ignoreErrors(_cache.remove(id));
      rethrow;
    }
    // In the background: the recipe is there, however slow the cache is.
    unawaited(_ignoreErrors(_store(recipe).then(_storeImage)));
    return recipe;
  }

  /// The recipes [keepOffline] is storing, by id.
  final _keeping = <int, Future<void>>{};

  /// Stores the recipe [summary] stands for, with its image, for recipes
  /// the user is likely to open, such as the planned ones; returns once both
  /// are stored (or the same recipe being stored already is). A stored copy
  /// as new as [RecipeSummary.updatedAt] is left as it is (and doesn't count
  /// as opened). Throws a [Failure] if the recipe can't be fetched.
  Future<void> keepOffline(RecipeSummary summary) {
    final id = summary.id;
    return _keeping[id] ??= _keepOffline(summary).whenComplete(() {
      // A block: returning the removed future would wait for itself.
      _keeping.remove(id);
    });
  }

  Future<void> _keepOffline(RecipeSummary summary) async {
    final id = summary.id;
    if (_cache.epoch != _epoch) return;
    final updatedAt = summary.updatedAt;
    if (updatedAt != null && await _cache.has(id, updatedAt: updatedAt)) {
      return;
    }
    final Recipe recipe;
    try {
      recipe = await _remote.fetchRecipe(id);
    } on NotFoundFailure {
      await _ignoreErrors(_cache.remove(id));
      rethrow;
    }
    await _storeImage(await _store(recipe, opened: false));
  }

  @override
  Future<ResultPage<RecipeSummary>> search(
    RecipeQuery query, {
    int page = 1,
    int pageSize = 25,
    CancelSignal? cancel,
  }) async {
    try {
      return await _remote.search(
        query,
        page: page,
        pageSize: pageSize,
        cancel: cancel,
      );
    } on OfflineFailure {
      // Offline results come as one page; a later page can't fall back.
      if (page != 1) rethrow;
      // Which books a recipe is in isn't stored, nor saved searches; nothing
      // is known to match.
      final recipes =
          query.bookIds.isEmpty &&
              query.savedSearchOfBook == null &&
              query.savedFilter == null
          ? await _cache.all()
          : const <Recipe>[];
      if (cancel?.isCancelled ?? false) throw const CancelledFailure();
      final text = TextMatcher(query.text);
      final items = <RecipeSummary>[];
      final unclear = <int>{};
      for (final recipe in recipes) {
        if (!_matches(recipe, query, text)) continue;
        // As the foods were classified when the recipe was stored.
        switch (query.diet) {
          case final diet?
              when dietMatch(recipe.foods, diet) == DietMatch.unclear:
            unclear.add(recipe.id);
          case final diet? when dietMatch(recipe.foods, diet) == DietMatch.no:
            break;
          case _:
            items.add(recipe.summary);
        }
      }
      _sort(items, query);
      return ResultPage(
        items: items,
        totalCount: items.length,
        hasMore: false,
        fromCache: true,
        unclear: unclear,
      );
    }
  }

  /// Saves go to the server only; offline they fail with [OfflineFailure]
  /// (offline is read-only). The saved recipe is stored before they return;
  /// its image, if it needs downloading, afterwards.
  @override
  Future<Recipe> createRecipe(RecipeDraft draft) async {
    return _storeSaved(await _remote.createRecipe(draft));
  }

  @override
  Future<Recipe> updateRecipe(int id, RecipeDraft draft) async => _storeSaved(
    await _forgetIfGone(id, () => _remote.updateRecipe(id, draft)),
  );

  /// Like saves: the stored copy gets the new image, downloaded in the
  /// background, so it shows offline too.
  @override
  Future<Uri> uploadImage(
    int id,
    ImageUpload image, {
    void Function(double progress)? onProgress,
  }) async {
    final url = await _forgetIfGone(
      id,
      () => _remote.uploadImage(id, image, onProgress: onProgress),
    );
    unawaited(_ignoreErrors(_storeImageChange(id, url)));
    return url;
  }

  @override
  Future<Uri> importImage(int id, Uri url) async {
    final image = await _forgetIfGone(id, () => _remote.importImage(id, url));
    unawaited(_ignoreErrors(_storeImageChange(id, image)));
    return image;
  }

  @override
  Future<void> removeImage(int id) async {
    await _forgetIfGone(id, () => _remote.removeImage(id));
    unawaited(_ignoreErrors(_storeImageChange(id, null)));
  }

  /// Gives the stored copy of the recipe [id], if there is one, the image
  /// at [url].
  Future<void> _storeImageChange(int id, Uri? url) async {
    final stored = await _cache.get(id);
    if (stored != null) await _storeSaved(stored.copyWith(image: url));
  }

  /// Runs [save] for the recipe [id], forgetting the stored copy if the
  /// server no longer has it.
  Future<T> _forgetIfGone<T>(int id, Future<T> Function() save) async {
    try {
      return await save();
    } on NotFoundFailure {
      // Deleted, or no longer shared with the user.
      await _ignoreErrors(_cache.remove(id));
      rethrow;
    }
  }

  /// Deletes go to the server only (offline is read-only). The stored copy
  /// goes with the recipe, and with it its image once no other recipe uses
  /// it; also when the server says the recipe is gone already.
  @override
  Future<void> deleteRecipe(int id) async {
    await _forgetIfGone(id, () => _remote.deleteRecipe(id));
    await _ignoreErrors(_cache.remove(id));
  }

  /// Views are only recorded online; offline there is nothing to record
  /// them in (offline is read-only).
  @override
  Future<void> recordView(int id) => _remote.recordView(id);

  /// Stores a recipe that was just saved, its image in the background, and
  /// returns it as stored.
  Future<Recipe> _storeSaved(Recipe recipe) async {
    try {
      recipe = await _store(recipe);
    } on Object {
      // The cache is a convenience; the save went through.
      return recipe;
    }
    unawaited(_ignoreErrors(_storeImage(recipe)));
    return recipe;
  }

  /// Stores [recipe], unless the cache was cleared since this session
  /// started, and returns it as stored. See [RecipeCache.put] for [opened].
  Future<Recipe> _store(Recipe recipe, {bool opened = true}) async {
    // A missing date usually means the cook log couldn't be read (see
    // TandoorRecipeRepository.lastCooked); keep the one stored before.
    if (recipe.lastCooked == null) {
      final stored = (await _cache.peek(recipe.id))?.lastCooked;
      if (stored != null) recipe = recipe.copyWith(lastCooked: stored);
    }
    await _cache.put(recipe, epoch: _epoch, opened: opened);
    return recipe;
  }

  Future<void> _storeImage(Recipe recipe) async {
    final url = recipe.image;
    final download = downloadImage;
    if (download == null || url == null) return;
    if (!url.isScheme('https') && !url.isScheme('http')) return;
    if (await _cache.hasImage(url)) return;
    final bytes = await download(url);
    if (bytes != null) await _cache.putImage(url, bytes, epoch: _epoch);
  }
}

/// Sorts [items], which come most recently opened first, in the order of
/// [query] ([RecipeQuery.effectiveSort]), as close to the server as the
/// stored data allows. By relevance (there is no score offline; the universal
/// search puts name matches first), by how often they were cooked (the count isn't
/// stored) and by recently viewed (opened in Yumdoor) they stay as they are;
/// equal ones too.
void _sort(List<RecipeSummary> items, RecipeQuery query) {
  if (query.effectiveSort == RecipeSort.random) {
    items.shuffle(Random());
    return;
  }
  final order = recipeOrder(query.effectiveSort);
  if (order == null) return;
  final position = {for (final (i, r) in items.indexed) r.id: i};
  items.sort((a, b) {
    final result = order(a, b);
    return result != 0 ? result : position[a.id]! - position[b.id]!;
  });
}

/// Whether [recipe] matches [query], as close to the server as the stored
/// data allows: the text against the name, the ingredients' foods and the
/// keywords (like the universal search), and foods and keywords without
/// their children. All of the query but its [RecipeQuery.diet].
bool _matches(Recipe recipe, RecipeQuery query, TextMatcher text) {
  final foods = recipe.foods;
  final foodIds = {for (final food in foods) food.id};
  final keywordIds = {for (final keyword in recipe.keywords) keyword.id};
  if (!text.isEmpty &&
      !text.contains(recipe.name) &&
      !foods.any(text.food) &&
      !recipe.keywords.any(text.keyword)) {
    return false;
  }
  if (!keywordIds.containsAll(query.keywordIds)) return false;
  if (!foodIds.containsAll(query.foodIds)) return false;
  if (query.anyFoodIds.isNotEmpty && !query.anyFoodIds.any(foodIds.contains)) {
    return false;
  }
  if (query.anyKeywordIds.isNotEmpty &&
      !query.anyKeywordIds.any(keywordIds.contains)) {
    return false;
  }
  if (query.minRating case final minRating?) {
    if ((recipe.rating ?? 0) < minRating) return false;
  }
  if (query.lastCookedBefore case final before?) {
    final cooked = recipe.lastCooked;
    if (cooked == null) return false;
    final day = DateTime(before.year, before.month, before.day + 1);
    if (!cooked.isBefore(day)) return false;
  }
  // The cache has no cook counts, only when it was last cooked: "never" is
  // exact, "at least n times" can only tell cooked from not cooked.
  if (query.neverCooked && recipe.lastCooked != null) return false;
  if (query.minTimesCooked != null && recipe.lastCooked == null) return false;
  if (query.quick &&
      !isQuickRecipe(
        working: recipe.workingTime,
        waiting: recipe.waitingTime,
      )) {
    return false;
  }
  if (query.createdBy case final user? when recipe.createdBy?.id != user) {
    return false;
  }
  if (query.createdAfter case final after?) {
    final created = recipe.createdAt;
    if (created == null) return false;
    if (created.toLocal().isBefore(
      DateTime(after.year, after.month, after.day),
    )) {
      return false;
    }
  }
  // On hand as of when the recipe was stored, and without the substitutes
  // Tandoor also counts. Tandoor doesn't skip an ignore-shopping food that is
  // itself a recipe, which the cache can't tell.
  if (query.maxMissingFoods case final max?) {
    final missing = foods.where((f) => !f.onHand && !f.ignoreShopping);
    if (missing.length > max) return false;
  }
  return true;
}

/// The cache is a convenience: when it fails, the app works as without it.
Future<void> _ignoreErrors(Future<void> future) async {
  try {
    await future;
  } on Object {
    // Nothing to do; the next fetch tries again.
  }
}
