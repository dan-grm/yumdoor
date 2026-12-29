// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pending_items.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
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

@ProviderFor(PendingItems)
final pendingItemsProvider = PendingItemsProvider._();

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
final class PendingItemsProvider
    extends $NotifierProvider<PendingItems, List<PendingItem>> {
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
  PendingItemsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pendingItemsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pendingItemsHash();

  @$internal
  @override
  PendingItems create() => PendingItems();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<PendingItem> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<PendingItem>>(value),
    );
  }
}

String _$pendingItemsHash() => r'3dfc4a86758ed829453946b1ddcf907b96d6b66f';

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

abstract class _$PendingItems extends $Notifier<List<PendingItem>> {
  List<PendingItem> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<PendingItem>, List<PendingItem>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<PendingItem>, List<PendingItem>>,
              List<PendingItem>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
