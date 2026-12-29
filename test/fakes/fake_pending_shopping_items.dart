import 'dart:convert';

import 'package:yumdoor/domain/models/pending_shopping_item.dart';
import 'package:yumdoor/domain/repositories/pending_shopping_items.dart';

/// [PendingShoppingItems] for tests: keeps them in [stored] as JSON, as a
/// database on the device would across starts of the app.
class FakePendingShoppingItems implements PendingShoppingItems {
  final stored = <String, String>{};

  List<PendingShoppingItem> get items => [
    for (final json in stored.values)
      PendingShoppingItem.fromJson(jsonDecode(json))!,
  ];

  @override
  Future<List<PendingShoppingItem>> read() async => items;

  @override
  Future<void> put(PendingShoppingItem item) async =>
      stored[item.id] = jsonEncode(item.toJson());

  @override
  Future<void> remove(String id) async => stored.remove(id);
}
