import '../models/recommendation_memory.dart';

/// The current account's [RecommendationMemory], stored on this device only.
abstract interface class RecommendationMemoryStore {
  /// The stored memory; empty if there is none or it can't be read.
  RecommendationMemory load();

  /// Stores [memory], replacing the stored one. Does nothing if the device
  /// refuses.
  void save(RecommendationMemory memory);
}
