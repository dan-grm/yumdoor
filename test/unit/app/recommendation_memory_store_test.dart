import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/app/recommendation_memory_store.dart';
import 'package:yumdoor/domain/models/calendar_day.dart';
import 'package:yumdoor/domain/models/recommendation_memory.dart';
import 'package:yumdoor/platform/local_store/local_store.dart';

import '../../fakes/in_memory_local_store.dart';

/// A [LocalStore] that fails on every access, like a bug in a platform
/// implementation.
class _BrokenLocalStore implements LocalStore {
  @override
  String? read(String key) => throw StateError('broken');

  @override
  void write(String key, String value) => throw StateError('broken');

  @override
  void delete(String key) => throw StateError('broken');

  @override
  Iterable<String> get keys => throw StateError('broken');
}

void main() {
  final server = Uri.parse('https://a.example/tandoor');
  final day = CalendarDay(2026, 12, 4);
  final memory = const RecommendationMemory.empty().recordShown(7, day);
  late InMemoryLocalStore local;

  LocalRecommendationMemoryStore store(Uri url, int user) =>
      LocalRecommendationMemoryStore(local, serverUrl: url, userId: user);

  setUp(() => local = InMemoryLocalStore());

  test('is empty when nothing is stored', () {
    expect(store(server, 1).load(), const RecommendationMemory.empty());
  });

  test('saves and loads', () {
    store(server, 1).save(memory);

    expect(store(server, 1).load(), memory);
  });

  test('is kept apart per user and per server', () {
    store(server, 1).save(memory);

    expect(store(server, 2).load().isEmpty, isTrue);
    expect(store(Uri.parse('https://b.example'), 1).load().isEmpty, isTrue);
  });

  test('corrupt data gives an empty memory', () {
    for (final bad in ['', 'nope', '{"v": 1, "recipes": {"x": {}}}']) {
      local.write(LocalRecommendationMemoryStore.keyFor(server, 1), bad);
      expect(store(server, 1).load(), const RecommendationMemory.empty());
    }
  });

  test('an empty memory removes the stored one', () {
    store(server, 1).save(memory);
    store(server, 1).save(const RecommendationMemory.empty());

    expect(local.values, isEmpty);
  });

  test('storage that refuses writes keeps the old memory', () {
    store(server, 1).save(memory);
    local.refuseWrites = true;
    store(server, 1).save(memory.block(9));

    expect(store(server, 1).load(), memory);
  });

  test('broken storage neither throws nor remembers', () {
    final broken = LocalRecommendationMemoryStore(
      _BrokenLocalStore(),
      serverUrl: server,
      userId: 1,
    );

    expect(broken.load(), const RecommendationMemory.empty());
    expect(() => broken.save(memory), returnsNormally);
    expect(
      () => broken.save(const RecommendationMemory.empty()),
      returnsNormally,
    );
  });
}
