import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/app/platform_providers.dart';
import 'package:yumdoor/app/repository_providers.dart';
import 'package:yumdoor/app/session.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/models/shopping.dart';
import 'package:yumdoor/domain/models/user_ref.dart';
import 'package:yumdoor/features/shopping/pending_items.dart';
import 'package:yumdoor/features/shopping/shopping_providers.dart';

import '../../../fakes/app_overrides.dart';
import '../../../fakes/fake_book_user_repositories.dart';
import '../../../fakes/fake_connectivity_service.dart';
import '../../../fakes/fake_food_keyword_repositories.dart';
import '../../../fakes/fake_pending_shopping_items.dart';
import '../../../fakes/fake_shopping_check_queue.dart';
import '../../../fakes/fake_shopping_repository.dart';
import '../../../fakes/in_memory_local_store.dart';

const _anna = UserRef(id: 1, name: 'Anna');

/// Creates the entry, but the answer to the first [lost] requests gets lost.
class _LossyRepository extends FakeShoppingRepository {
  var lost = 0;

  @override
  Future<ShoppingEntry> addItem(
    int foodId,
    double amount, {
    int? unitId,
    String note = '',
  }) async {
    final entry = await super.addItem(
      foodId,
      amount,
      unitId: unitId,
      note: note,
    );
    if (lost > 0) {
      lost--;
      throw const OfflineFailure();
    }
    return entry;
  }
}

void main() {
  late _LossyRepository repository;
  late FakeFoodRepository foods;
  late FakePendingShoppingItems store;
  late FakeConnectivityService connectivity;
  var userId = _anna.id;

  Future<ProviderContainer> create() async {
    final container = ProviderContainer(
      overrides: [
        tokenStoreProvider.overrideWithValue(loggedInTokenStore()),
        shoppingRepositoryProvider.overrideWithValue(repository),
        foodRepositoryProvider.overrideWithValue(foods),
        unitRepositoryProvider.overrideWithValue(FakeUnitRepository()),
        userRepositoryProvider.overrideWithValue(
          FakeUserRepository(const [
            _anna,
            UserRef(id: 2, name: 'Ben'),
          ], userId),
        ),
        shoppingCheckQueueProvider.overrideWithValue(FakeShoppingCheckQueue()),
        pendingShoppingItemsProvider.overrideWithValue(store),
        connectivityServiceProvider.overrideWithValue(connectivity),
        localStoreProvider.overrideWithValue(InMemoryLocalStore()),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 29, 12)),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sessionControllerProvider.future);
    container
      ..listen(shoppingListProvider, (_, _) {})
      ..listen(pendingItemsProvider, (_, _) {});
    await container.read(shoppingListProvider.future);
    await pumpEventQueue();
    return container;
  }

  setUp(() {
    userId = _anna.id;
    repository = _LossyRepository();
    foods = FakeFoodRepository(const [
      Food(id: 1, name: 'Milch'),
      Food(id: 2, name: 'Zucchini'),
    ]);
    store = FakePendingShoppingItems();
    connectivity = FakeConnectivityService();
  });

  PendingItems items(ProviderContainer c) =>
      c.read(pendingItemsProvider.notifier);
  List<String> lines(ProviderContainer c) => [
    for (final (:item, problem: _) in c.read(pendingItemsProvider)) item.line,
  ];

  test('online, a line goes straight to Tandoor and is never shown', () async {
    final c = await create();
    final shown = <List<PendingItem>>[];
    c.listen(pendingItemsProvider, (_, next) => shown.add(next));

    expect(await items(c).add('2 Zucchini, groß'), isA<ItemAdded>());

    expect(repository.addedItems.single, (
      foodId: 2,
      amount: 2.0,
      unitId: null,
      note: 'groß',
    ));
    expect(shown.every((items) => items.isEmpty), isTrue);
    expect(store.items, isEmpty);
  });

  test('offline, it is kept, survives a restart and is sent once', () async {
    connectivity.isOnline = false;
    var c = await create();
    expect(await items(c).add('2 Milch'), isA<ItemKept>());
    expect(await items(c).add('Zucchini'), isA<ItemKept>());
    expect(lines(c), ['2 Milch', 'Zucchini']);
    expect(await items(c).hasPending(), isTrue);
    expect(repository.addedItems, isEmpty);

    c.dispose();
    c = await create();
    expect(lines(c), ['2 Milch', 'Zucchini']);

    connectivity.isOnline = true;
    await pumpEventQueue();
    expect(repository.addedItems.map((i) => i.foodId), [1, 2]);
    expect(lines(c), isEmpty);
    expect(store.items, isEmpty);
    expect(await items(c).hasPending(), isFalse);
  });

  test('is not added twice after a lost answer', () async {
    final c = await create();
    repository.lost = 1;

    expect(await items(c).add('2 Milch'), isA<ItemKept>());
    expect(lines(c), ['2 Milch']);
    expect(store.items.single.attempt, isNotNull);

    await items(c).send();
    expect(repository.entries, hasLength(1));
    expect(lines(c), isEmpty);
  });

  test('keeps both when someone else added the same meanwhile', () async {
    connectivity.isOnline = false;
    final c = await create();
    await items(c).add('Milch');
    repository.entries.add(
      ShoppingEntry(
        id: 500,
        food: const ShoppingFood(id: 1, name: 'Milch'),
        amount: 1,
        updatedAt: repository.now,
        createdBy: const UserRef(id: 2, name: 'Ben'),
      ),
    );

    connectivity.isOnline = true;
    await pumpEventQueue();

    expect(repository.entries, hasLength(2));
  });

  test('checked off offline, it is sent, then checked off', () async {
    connectivity.isOnline = false;
    final c = await create();
    await items(c).add('Milch');
    items(c)
        .setChecked(c.read(pendingItemsProvider).single.item.id, checked: true);
    expect(c.read(pendingItemsProvider).single.item.checked, isTrue);

    connectivity.isOnline = true;
    await pumpEventQueue();

    expect(repository.entries.single.checked, isTrue);
    expect(repository.checkCalls, hasLength(1));
    expect(lines(c), isEmpty);
  });

  test('does not try again and again while only reads work', () {
    fakeAsync((async) {
      late ProviderContainer c;
      unawaited(create().then((created) => c = created));
      async.elapse(const Duration(milliseconds: 100));
      repository.editFailure = const OfflineFailure();
      unawaited(items(c).add('Milch'));
      async.elapse(const Duration(seconds: 5));
      expect(lines(c), ['Milch']);
      expect(repository.fetchCalls, lessThan(5));

      repository.editFailure = null;
      async.elapse(const Duration(seconds: 10));
      expect(repository.entries, hasLength(1));
      expect(lines(c), isEmpty);
      c.dispose();
    });
  });

  test('changed or deleted offline, only what is left is sent', () async {
    connectivity.isOnline = false;
    final c = await create();
    await items(c).add('Milch');
    await items(c).add('Zuchini');
    final [milk, zucchini] = c.read(pendingItemsProvider);

    expect(items(c).delete(milk.item.id), isTrue);
    expect(items(c).setLine(zucchini.item.id, '3 Zucchini'), isTrue);
    expect(lines(c), ['3 Zucchini']);
    expect(items(c).delete(milk.item.id), isFalse);

    connectivity.isOnline = true;
    await pumpEventQueue();
    expect(repository.addedItems.single.foodId, 2);
    expect(repository.addedItems.single.amount, 3);
  });

  test('a deleted item comes back in its place', () async {
    connectivity.isOnline = false;
    final c = await create();
    await items(c).add('Milch');
    final item = c.read(pendingItemsProvider).single.item;
    items(c)
      ..delete(item.id)
      ..restore(item);
    expect(lines(c), ['Milch']);
    connectivity.isOnline = true;
    await pumpEventQueue();
    expect(repository.addedItems, hasLength(1));
  });

  test('deleted or changed after a lost answer, its entry goes', () async {
    final c = await create();
    repository.lost = 1;
    await items(c).add('2 Milch');
    connectivity.isOnline = false;
    items(c).setLine(c.read(pendingItemsProvider).single.item.id, 'Zucchini');
    expect(lines(c), ['Zucchini']);

    connectivity.isOnline = true;
    await pumpEventQueue();
    expect(repository.entries.map((e) => e.food.id), [2]);
    expect(store.items, isEmpty);
  });

  test('deleted while it is being sent, its entry goes', () async {
    connectivity.isOnline = false;
    final c = await create();
    await items(c).add('Milch');
    final id = c.read(pendingItemsProvider).single.item.id;
    final gate = Completer<void>();
    repository.addGate = gate.future;
    connectivity.isOnline = true;
    await pumpEventQueue();

    expect(items(c).delete(id), isTrue);
    expect(lines(c), isEmpty);
    gate.complete();
    await pumpEventQueue();

    expect(repository.addedItems, hasLength(1));
    expect(repository.entries, isEmpty);
    expect(store.items, isEmpty);
  });

  test('one the server refuses stays with why; the others go', () async {
    connectivity.isOnline = false;
    final c = await create();
    await items(c).add('Milch');
    await items(c).add('Zucchini, ${'sehr ' * 10}groß');
    await items(c).add('2 Zucchini');

    connectivity.isOnline = true;
    await pumpEventQueue();

    expect(repository.addedItems, hasLength(2));
    final left = c.read(pendingItemsProvider).single;
    expect(left.problem, isA<ItemNoteTooLong>());

    items(c).setLine(left.item.id, 'Zucchini, groß');
    await pumpEventQueue();
    expect(repository.addedItems.last.note, 'groß');
    expect(lines(c), isEmpty);
  });

  test('tries one the server failed on again when asked', () async {
    connectivity.isOnline = false;
    final c = await create();
    await items(c).add('Milch');
    repository.editFailure = const ServerFailure(statusCode: 500);
    connectivity.isOnline = true;
    await pumpEventQueue();
    final left = c.read(pendingItemsProvider).single;
    expect(left.problem, isA<ItemRefused>());

    repository.editFailure = null;
    items(c).setLine(left.item.id, left.item.line);
    await pumpEventQueue();
    expect(repository.addedItems, hasLength(1));
    expect(lines(c), isEmpty);
  });

  test('online, a refused or unreadable line is not kept', () async {
    final c = await create();
    expect(
      await items(c).add('2'),
      isA<ItemNotAdded>().having(
        (r) => r.problem,
        'problem',
        isA<UnparsedItem>(),
      ),
    );
    repository.editFailure = const ServerFailure(statusCode: 500);
    expect(await items(c).add('Milch'), isA<ItemNotAdded>());
    expect(store.items, isEmpty);
    expect(lines(c), isEmpty);
  });

  test("another user's items are not sent", () async {
    connectivity.isOnline = false;
    var c = await create();
    await items(c).add('Milch');
    expect(store.items.single.userId, _anna.id);
    c.dispose();

    userId = 2;
    connectivity.isOnline = true;
    c = await create();

    expect(repository.addedItems, isEmpty);
    expect(store.items, isEmpty);
    expect(lines(c), isEmpty);
  });

  test('a slow answer shows the item meanwhile and adds it once', () {
    fakeAsync((async) {
      late ProviderContainer c;
      unawaited(create().then((created) => c = created));
      async.flushMicrotasks();
      async.elapse(const Duration(milliseconds: 100));
      final gate = Completer<void>();
      repository.addGate = gate.future;
      AddItemResult? result;
      unawaited(items(c).add('Milch').then((r) => result = r));
      async.elapse(const Duration(seconds: 1));
      expect(lines(c), isEmpty);

      async.elapse(pendingItemPatience);
      expect(result, isA<ItemKept>());
      expect(lines(c), ['Milch']);

      gate.complete();
      async.elapse(const Duration(seconds: 1));
      expect(lines(c), isEmpty);
      expect(repository.entries, hasLength(1));
      c.dispose();
    });
  });
}
