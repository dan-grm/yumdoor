import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/locale.dart';
import '../../app/offline.dart';
import '../../app/platform_providers.dart';
import '../../app/repository_providers.dart';
import '../../core/failures.dart';
import '../../domain/models/pending_shopping_item.dart';
import '../../domain/models/shopping.dart';
import '../../domain/repositories/pending_shopping_items.dart';
import '../../domain/services/shopping_line.dart';
import '../../l10n/l10n.dart';
import 'shopping_providers.dart';

part 'pending_items.g.dart';

/// How long adding waits for the server before it goes on in the
/// background, with the item shown as not sent yet.
const pendingItemPatience = Duration(seconds: 4);

/// How long sending pauses after the server couldn't be reached, unless the
/// connection comes back or the user does something.
const _retryAfterOffline = Duration(seconds: 10);

/// How long an item the server answered with an error waits for the next try.
const _retryAfterFailure = Duration(minutes: 1);

/// Why an item isn't on Tandoor's list, although the server answered.
sealed class PendingItemProblem {
  const PendingItemProblem();
}

/// The line has no name ("2 kg").
class UnparsedItem extends PendingItemProblem {
  const UnparsedItem();
}

/// The note is longer than Tandoor allows (`maxItemNoteLength`).
class ItemNoteTooLong extends PendingItemProblem {
  const ItemNoteTooLong();
}

class ItemRefused extends PendingItemProblem {
  const ItemRefused(this.failure, this.at);

  final Failure failure;
  final DateTime at;
}

/// How [PendingItems.add] ended.
sealed class AddItemResult {
  const AddItemResult();
}

/// It is on Tandoor's list.
class ItemAdded extends AddItemResult {
  const ItemAdded();
}

/// It is kept on the device and sent later.
class ItemKept extends AddItemResult {
  const ItemKept();
}

/// It wasn't added.
class ItemNotAdded extends AddItemResult {
  const ItemNotAdded(this.problem);

  final PendingItemProblem problem;
}

/// An item shown above the list, with what is wrong with it, if anything.
typedef PendingItem = ({PendingShoppingItem item, PendingItemProblem? problem});

/// Items typed into the shopping list that Tandoor doesn't have yet.
///
/// Every typed line goes through here. Online it is sent right away and only
/// shown if that takes longer than [pendingItemPatience] or the server can't
/// be reached; offline it is kept ([PendingShoppingItems]) and sent when the
/// server answers again: back online, and after each read of the list.
///
/// Items are sent one after another. Before a request, what it asks for is
/// stored ([PendingShoppingAttempt]); if no answer comes, the next try first
/// looks for the entry on the list, so nothing is added twice. An item
/// that was changed or deleted while its request may have gone through is
/// kept, hidden, until that is known, and its entry is then deleted.
@Riverpod(keepAlive: true)
class PendingItems extends _$PendingItems {
  late PendingShoppingItems _store;

  /// In the order they were added.
  final _items = <String, PendingShoppingItem>{};
  final _problems = <String, PendingItemProblem>{};

  /// Items being added that aren't shown (yet).
  final _hidden = <String>{};

  /// Items whose turn to be sent has come.
  final _sending = <String>{};

  late Future<void> _loaded;
  Future<void> _writes = Future.value();

  /// The deliveries, one after another.
  Future<void> _deliveries = Future.value();
  Future<void>? _sendingAll;

  /// Runs while sending pauses ([_retryAfterOffline]).
  Timer? _pause;
  var _nextId = 0;

  @override
  List<PendingItem> build() {
    final store = _store = ref.watch(pendingShoppingItemsProvider);
    _items.clear();
    _problems.clear();
    _hidden.clear();
    _sending.clear();
    _sendingAll = null;
    _pause?.cancel();
    _pause = null;
    ref.onDispose(() => _pause?.cancel());
    ref.listen(isOfflineProvider, (_, offline) {
      if (!offline) unawaited(send());
    });
    // Known by the time an item is added.
    ref.listen(shoppingMeProvider, (_, _) {});
    _loaded = _load(store);
    return const [];
  }

  Future<void> _load(PendingShoppingItems store) async {
    await _writes;
    final stored = await store.read();
    if (!_isCurrent(store) || stored.isEmpty) return;
    final added = Map.of(_items);
    _items
      ..clear()
      ..addAll({for (final item in stored) item.id: item})
      ..addAll(added);
    _publish();
    unawaited(send());
  }

  bool _isCurrent(PendingShoppingItems store) =>
      ref.mounted && identical(store, _store);

  void _publish() => state = List.unmodifiable([
    for (final item in _items.values)
      if (!item.deleted && !_hidden.contains(item.id))
        (item: item, problem: _problems[item.id]),
  ]);

  void _write(Future<void> Function(PendingShoppingItems store) write) {
    final store = _store;
    _writes = _writes
        .then((_) => write(store))
        .then(
          (_) {},
          onError: (Object _) {
            // Still sent while the app runs; only a restart would lose it.
          },
        );
  }

  void _put(PendingShoppingItem item) {
    _items[item.id] = item;
    _write((store) => store.put(item));
  }

  void _remove(String id) {
    if (_items.remove(id) == null) return;
    _problems.remove(id);
    _hidden.remove(id);
    _write((store) => store.remove(id));
  }

  PendingShoppingItem _new(String line, {bool checked = false, DateTime? at}) {
    final now = ref.read(clockProvider)();
    return PendingShoppingItem(
      id: '${now.microsecondsSinceEpoch}-${_nextId++}',
      line: line,
      at: at ?? now,
      checked: checked,
      userId: ref.read(shoppingMeProvider).value,
    );
  }

  /// Whether items wait to be sent, once those just added are stored.
  Future<bool> hasPending() async {
    await _loaded;
    await _writes;
    return _items.isNotEmpty;
  }

  /// Adds the typed [line] ("2 Zitronen").
  Future<AddItemResult> add(String line) async {
    final store = _store;
    // Without the units: enough to see whether there is a name.
    if (await parseShoppingLine(line, () async => const []) == null) {
      return const ItemNotAdded(UnparsedItem());
    }
    if (!_isCurrent(store)) return const ItemKept();
    final item = _new(line);
    final offline = ref.read(isOfflineProvider);
    if (!offline) _hidden.add(item.id);
    _put(item);
    if (offline) {
      _publish();
      await _writes;
      return const ItemKept();
    }
    final waited = Completer<AddItemResult>();
    void show() {
      if (!_isCurrent(store) || !_hidden.remove(item.id)) return;
      _publish();
    }

    final timer = Timer(pendingItemPatience, () {
      show();
      if (!waited.isCompleted) waited.complete(const ItemKept());
    });
    unawaited(
      _deliver(item.id).then((reached) {
        timer.cancel();
        if (waited.isCompleted) return;
        if (!_isCurrent(store)) return waited.complete(const ItemKept());
        if (_problems[item.id] case final problem?) {
          // The line goes back into the field.
          _remove(item.id);
          return waited.complete(ItemNotAdded(problem));
        }
        show();
        waited.complete(reached ? const ItemAdded() : const ItemKept());
      }),
    );
    return waited.future;
  }

  /// Checks an item off, or back on.
  void setChecked(String id, {required bool checked}) {
    final item = _items[id];
    if (item == null) return;
    _put(item.copyWith(checked: checked));
    _publish();
    unawaited(send());
  }

  /// Changes the text of an item; the same text tries it again. Returns
  /// whether the item was still here.
  bool setLine(String id, String line) {
    final item = _items[id];
    if (item == null) return false;
    _problems.remove(id);
    if (line == item.line) {
      _publish();
    } else if (_mayExist(item)) {
      _put(item.copyWith(deleted: true));
      _put(_new(line, checked: item.checked, at: item.at));
      _publish();
    } else {
      _put(item.copyWith(line: line));
      _publish();
    }
    unawaited(send());
    return true;
  }

  /// Takes an item off the list. Returns whether it was still here.
  bool delete(String id) {
    final item = _items[id];
    if (item == null) return false;
    if (_mayExist(item)) {
      _put(item.copyWith(deleted: true));
    } else {
      _remove(id);
    }
    _publish();
    unawaited(send());
    return true;
  }

  /// Puts a deleted [item] back.
  void restore(PendingShoppingItem item) {
    _put(_new(item.line, checked: item.checked, at: item.at));
    _publish();
    unawaited(send());
  }

  /// Whether Tandoor may have [item] already, or gets it right now.
  bool _mayExist(PendingShoppingItem item) =>
      item.attempt != null || _sending.contains(item.id);

  /// Sends what waits, unless offline. Never throws: what can't be sent stays
  /// for the next try.
  ///
  /// [afterRead] (the list was read) it doesn't when it just failed: that
  /// itself reads the list again.
  Future<void> send({bool afterRead = false}) async {
    if (afterRead && (_pause?.isActive ?? false)) return;
    await (_sendingAll ??= _sendAll(_store));
  }

  Future<void> _sendAll(PendingShoppingItems store) async {
    try {
      await _loaded;
      final tried = <String>{};
      while (_isCurrent(store) && !ref.read(isOfflineProvider)) {
        final id = _items.keys
            .where(
              (id) =>
                  !tried.contains(id) &&
                  !_hidden.contains(id) &&
                  !_waits(_problems[id]),
            )
            .firstOrNull;
        if (id == null) return;
        tried.add(id);
        if (!await _deliver(id)) return;
      }
    } finally {
      if (identical(store, _store)) _sendingAll = null;
    }
  }

  /// Whether an item with [problem] isn't tried again (yet).
  bool _waits(PendingItemProblem? problem) => switch (problem) {
    null => false,
    ItemRefused(:final at) =>
      ref.read(clockProvider)().difference(at) < _retryAfterFailure,
    UnparsedItem() || ItemNoteTooLong() => true,
  };

  /// Sends one item after the deliveries before it, if it still waits then.
  /// Returns whether the server could be reached; what it didn't take is in
  /// [_problems].
  Future<bool> _deliver(String id) {
    final store = _store;
    final delivery = _deliveries.then((_) async {
      if (!_isCurrent(store) || !_items.containsKey(id)) return true;
      _sending.add(id);
      _problems.remove(id);
      try {
        final problem = await _create(store, id);
        if (problem != null && _isCurrent(store)) _problems[id] = problem;
        return true;
      } on OfflineFailure {
        if (_isCurrent(store)) {
          _pause?.cancel();
          _pause = Timer(_retryAfterOffline, () => unawaited(send()));
        }
        return false;
      } on Object catch (error, stack) {
        final failure = error is Failure ? error : ServerFailure(cause: error);
        if (error is! Failure) {
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: error,
              stack: stack,
              library: 'shopping',
            ),
          );
        }
        if (_isCurrent(store) && _items.containsKey(id)) {
          _problems[id] = ItemRefused(failure, ref.read(clockProvider)());
        }
        return true;
      } finally {
        if (_isCurrent(store)) {
          _sending.remove(id);
          _publish();
        }
      }
    });
    _deliveries = delivery.then((_) {});
    return delivery;
  }

  /// Creates the entry of the item with [id], unless an earlier request did,
  /// and brings it to the item's state. Throws the [Failure].
  Future<PendingItemProblem?> _create(
    PendingShoppingItems store,
    String id,
  ) async {
    final list = ref.read(shoppingListProvider.notifier);
    var me = await ref.read(shoppingMeProvider.future);
    if (me == null && _isCurrent(store)) {
      // Not known offline: worth asking again.
      ref.invalidate(shoppingMeProvider);
      me = await ref.read(shoppingMeProvider.future);
    }
    var item = _items[id];
    if (!_isCurrent(store) || item == null) return null;
    if (item.userId != null && item.userId != me) {
      // Maybe only not known yet.
      if (me == null) throw const OfflineFailure();
      _remove(id);
      return null;
    }

    ShoppingEntry? entry;
    if (item.attempt case final attempt?) {
      entry = _match(await list.fresh(), attempt, me);
      if (!_isCurrent(store)) return null;
    }
    if (entry == null) {
      if (_dropDeleted(id)) return null;
      final parsed = await parseShoppingLine(
        item.line,
        () => ref.read(unitRepositoryProvider).autocomplete('', limit: 200),
      );
      if (parsed == null) return const UnparsedItem();
      if (!_isCurrent(store)) return null;
      // The note goes to the entry, so "Zucchini, groß" is the food
      // "Zucchini"; a new food becomes a shopping item.
      final found = await ref
          .read(shoppingItemsProvider)
          .itemFor(
            parsed.food,
            groupText: shoppingItemsGroupText(
              lookupAppLocalizations(
                ref.read(localeOverrideProvider) ??
                    resolveLocale(PlatformDispatcher.instance.locales),
              ),
            ),
          );
      if (found == null) return const ItemNoteTooLong();
      final before = await list.newestEntryId();
      if (!_isCurrent(store) || _dropDeleted(id)) return null;
      final attempt = PendingShoppingAttempt(
        foodId: found.food.id,
        amount: parsed.amount,
        unitId: parsed.unit?.id,
        note: found.note,
        afterEntryId: before,
      );
      _put(_items[id]!.copyWith(attempt: attempt));
      await _writes;
      final added = await list.addEntry(
        attempt.foodId,
        attempt.amount,
        unitId: attempt.unitId,
        note: attempt.note,
      );
      if (added.failure case final failure?) throw failure;
      entry = added.entry;
      if (entry == null || !_isCurrent(store)) return null;
    }

    // As it was left meanwhile. An entry someone else checked off stays so.
    item = _items[id]!;
    var checked = item.checked && entry.checked;
    while (!item!.deleted && item.checked != checked) {
      checked = item.checked;
      final failure = await list.setChecked([entry.id], checked: checked);
      if (!_isCurrent(store)) return null;
      if (failure != null) throw failure;
      item = _items[id]!;
    }
    if (item.deleted) {
      final failure = await list.delete([entry]);
      if (!_isCurrent(store)) return null;
      if (failure != null && failure is! NotFoundFailure) throw failure;
    }
    _remove(id);
    return null;
  }

  /// Forgets the item with [id] if it was deleted; Tandoor doesn't have it.
  bool _dropDeleted(String id) {
    if (!(_items[id]?.deleted ?? true)) return false;
    _remove(id);
    return true;
  }

  static ShoppingEntry? _match(
    List<ShoppingEntry> entries,
    PendingShoppingAttempt attempt,
    int? me,
  ) => entries
      .where(
        (entry) =>
            entry.id > attempt.afterEntryId &&
            (me == null || entry.createdBy.id == me) &&
            entry.source == null &&
            entry.food.id == attempt.foodId &&
            entry.unit?.id == attempt.unitId &&
            entry.amount == attempt.amount &&
            entry.note == attempt.note,
      )
      .firstOrNull;
}
