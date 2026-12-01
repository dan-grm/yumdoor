import 'dart:typed_data';

import 'package:yumdoor/domain/repositories/offline_cache.dart';

/// [OfflineCache] for tests: answers from [images] and counts [clear] calls.
class FakeOfflineCache implements OfflineCache {
  FakeOfflineCache({Map<Uri, Uint8List>? images, Set<int>? recipes})
    : images = images ?? {},
      recipes = recipes ?? {};

  final Map<Uri, Uint8List> images;

  /// The ids of the stored recipes.
  final Set<int> recipes;
  int clearCount = 0;

  /// The `keepShoppingQueue` of the last [clear].
  bool? keptShoppingQueue;

  @override
  Future<Uint8List?> image(Uri url) async => images[url];

  @override
  Future<Set<int>> recipeIds() async => {...recipes};

  @override
  Future<void> clear({bool keepShoppingQueue = false}) async {
    clearCount++;
    keptShoppingQueue = keepShoppingQueue;
    images.clear();
    recipes.clear();
  }
}
