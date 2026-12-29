import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/data/cache/cache_database.dart';
import 'package:yumdoor/data/cache/pending_shopping_item_cache.dart';
import 'package:yumdoor/data/cache/recipe_cache.dart';
import 'package:yumdoor/domain/models/pending_shopping_item.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late CacheDatabase db;
  final server = Uri.parse('https://tandoor.example.com');
  final at = DateTime.utc(2026, 12, 29, 12);
  PendingShoppingItem item(String id, {int minute = 0}) => PendingShoppingItem(
    id: id,
    line: '2 Zitronen, $id',
    at: at.add(Duration(minutes: minute)),
    userId: 1,
  );
  PendingShoppingItemCache cache([Uri? other]) =>
      PendingShoppingItemCache(db, server: other ?? server);
  Future<List<String>> ids(PendingShoppingItemCache cache) async => [
    for (final item in await cache.read()) item.id,
  ];

  setUp(() => db = CacheDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('stores items, reads them in order and forgets them', () async {
    await cache().put(item('b', minute: 1));
    await cache().put(item('a'));
    await cache().put(
      item('b', minute: 1).copyWith(
        checked: true,
        deleted: true,
        attempt: const PendingShoppingAttempt(
          foodId: 7,
          amount: 2.5,
          unitId: null,
          note: 'groß',
          afterEntryId: 41,
        ),
      ),
    );

    final [a, b] = await cache().read();
    expect(a.toJson(), item('a').toJson());
    expect(
      (b.checked, b.deleted, b.at),
      (true, true, at.add(const Duration(minutes: 1))),
    );
    expect(b.attempt!.toJson(), {
      'foodId': 7,
      'amount': 2.5,
      'unitId': null,
      'note': 'groß',
      'afterEntryId': 41,
    });

    await cache().remove('a');
    expect(await ids(cache()), ['b']);
  });

  test('logout clears them, and a late write brings nothing back', () async {
    final old = cache();
    await old.put(item('a'));
    await RecipeCache(db).clear();
    await old.put(item('b'));
    expect(await ids(cache()), isEmpty);
  });

  test('a rejected token keeps them; another server drops them', () async {
    await cache().put(item('a'));
    await RecipeCache(db).clear(keepShoppingQueue: true);
    expect(await ids(cache()), ['a']);

    expect(await ids(cache(Uri.parse('https://other.example.com'))), isEmpty);
    expect(await ids(cache()), isEmpty);
  });

  test('a new version keeps them; one before them drops them', () async {
    final dir = Directory.systemTemp.createTempSync('yumdoor_items_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/cache.sqlite');
    Future<List<String>> open(int version, {bool put = false}) async {
      final db = _VersionedCacheDatabase(NativeDatabase(file), version);
      final cache = PendingShoppingItemCache(db, server: server);
      if (put) await cache.put(item('a'));
      final found = await ids(cache);
      await db.close();
      return found;
    }

    final current = db.schemaVersion;
    expect(await open(current, put: true), ['a']);
    expect(await open(current + 1), ['a']);
    // Rolled back: that version's logout doesn't know them.
    await open(CacheDatabase.firstItemsVersion - 1);
    expect(await open(current), isEmpty);
  });
}

/// The cache database as another app version would open it.
class _VersionedCacheDatabase extends CacheDatabase {
  _VersionedCacheDatabase(super.executor, this.version);

  final int version;

  @override
  int get schemaVersion => version;
}
