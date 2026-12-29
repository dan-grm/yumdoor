import '../models/pending_shopping_item.dart';

/// Keeps the items added to the shopping list that Tandoor doesn't have yet
/// on the device. Like the `ShoppingCheckQueue`, they survive a restart of
/// the app and belong to the session: logout deletes them.
abstract interface class PendingShoppingItems {
  /// The items in the order they were added; empty if they can't be read.
  Future<List<PendingShoppingItem>> read();

  /// Stores [item], in place of the one with its id.
  Future<void> put(PendingShoppingItem item);

  /// Forgets the item with [id].
  Future<void> remove(String id);
}
