import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/models/pending_shopping_item.dart';
import '../../domain/repositories/pending_shopping_items.dart';
import 'cache_database.dart';

/// Keeps the [PendingShoppingItem]s for [server] in the [CacheDatabase]'s
/// `pending_shopping_item` table, with the rules of the `ShoppingCheckCache`:
/// rows of other servers are deleted when it is read, and one cache serves
/// one session, so a late write can't bring an item back after logout.
class PendingShoppingItemCache implements PendingShoppingItems {
  PendingShoppingItemCache(this._db, {required Uri server})
    : _server = server.toString(),
      _epoch = _db.queueClears;

  final CacheDatabase _db;
  final String _server;
  final int _epoch;

  bool get _cleared => _db.queueClears != _epoch;

  @override
  Future<List<PendingShoppingItem>> read() async {
    if (_cleared) return const [];
    try {
      await (_db.delete(
        _db.pendingShoppingItemRows,
      )..where((r) => r.server.equals(_server).not())).go();
      final query = _db.select(_db.pendingShoppingItemRows)
        ..where((r) => r.server.equals(_server))
        ..orderBy([(r) => OrderingTerm.asc(r.at)]);
      return [
        for (final row in await query.get())
          ?PendingShoppingItem.fromJson(jsonDecode(row.json)),
      ];
    } on Object {
      return const [];
    }
  }

  @override
  Future<void> put(PendingShoppingItem item) => _db.transaction(() async {
    if (_cleared) return;
    await _db
        .into(_db.pendingShoppingItemRows)
        .insertOnConflictUpdate(
          PendingShoppingItemRowsCompanion.insert(
            server: _server,
            itemId: item.id,
            at: item.at.microsecondsSinceEpoch,
            json: jsonEncode(item.toJson()),
          ),
        );
  });

  @override
  Future<void> remove(String id) => _db.transaction(() async {
    if (_cleared) return;
    await (_db.delete(
      _db.pendingShoppingItemRows,
    )..where((r) => r.server.equals(_server) & r.itemId.equals(id))).go();
  });
}
