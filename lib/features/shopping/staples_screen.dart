import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/failures.dart';
import '../../design/components/buttons.dart';
import '../../design/components/ingredient_row.dart';
import '../../design/components/search_field.dart';
import '../../design/design.dart';
import '../../domain/models/food.dart';
import '../../domain/models/shopping.dart';
import '../../domain/services/shopping_list_groups.dart';
import '../../domain/services/text_match.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/loading_indicator.dart';
import '../common/offline_disabled.dart';
import '../common/up_scope.dart';
import 'shopping_providers.dart';
import 'staples_providers.dart';

/// Where [StaplesScreen] is.
const staplesPath = '/shopping/usually-at-home';

/// How many foods that aren't tagged a search offers.
const _maxOffered = 20;

/// "Normalerweise zuhause": the foods the household usually has at home, by
/// supermarket category, to add, remove and put on the shopping list. Opened
/// from the shopping list.
class StaplesScreen extends ConsumerStatefulWidget {
  const StaplesScreen({super.key});

  @override
  ConsumerState<StaplesScreen> createState() => _StaplesScreenState();
}

class _StaplesScreenState extends ConsumerState<StaplesScreen> {
  final _text = TextEditingController();
  var _infoShown = false;

  /// The basics chosen while there is nothing yet.
  final _basics = <String>{};
  var _addingBasics = false;

  /// The foods being put on the shopping list, so tapping twice adds one.
  final _buying = <int>{};

  /// Names being created, for the same reason.
  final _creating = <String>{};

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _leave() => context.canPop() ? context.pop() : context.go('/shopping');

  void _show(
    ScaffoldMessengerState messenger,
    String Function(BuildContext context) message, {
    VoidCallback? undo,
  }) {
    if (!messenger.mounted) return;
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message(messenger.context)),
          // With an action, a snackbar would stay until it is closed.
          persist: false,
          action: undo == null
              ? null
              : SnackBarAction(
                  label: messenger.context.l10n.shoppingUndo,
                  onPressed: undo,
                ),
        ),
      );
  }

  /// Runs [change] and says why if it fails; returns whether it worked.
  Future<bool> _try(
    ScaffoldMessengerState messenger,
    String name,
    Future<void> Function() change,
  ) async {
    Failure failure;
    try {
      await change();
      return true;
    } on Failure catch (error) {
      failure = error;
    } on Object catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'shopping',
        ),
      );
      failure = ServerFailure(cause: error);
    }
    _show(
      messenger,
      (context) =>
          context.l10n.staplesFailed(name, failureMessage(context, failure)),
    );
    return false;
  }

  Future<void> _tag(Food food) async {
    final messenger = ScaffoldMessenger.of(context);
    final staples = ref.read(staplesProvider.notifier);
    _clearSearch();
    if (await _try(
      messenger,
      food.name,
      () => staples.setTagged(food, tagged: true),
    )) {
      _show(messenger, (context) => context.l10n.staplesAdded);
    }
  }

  Future<void> _create(String name) async {
    if (!_creating.add(name)) return;
    final messenger = ScaffoldMessenger.of(context);
    final staples = ref.read(staplesProvider.notifier);
    final added = await _try(messenger, name, () => staples.addNamed(name));
    _creating.remove(name);
    if (!added) return;
    if (mounted && _text.text.trim() == name) _clearSearch();
    _show(messenger, (context) => context.l10n.staplesAdded);
  }

  void _clearSearch() => setState(_text.clear);

  Future<void> _untag(Food food) async {
    final messenger = ScaffoldMessenger.of(context);
    final container = ProviderScope.containerOf(context, listen: false);
    final staples = ref.read(staplesProvider.notifier);
    if (await _try(
      messenger,
      food.name,
      () => staples.setTagged(food, tagged: false),
    )) {
      _show(
        messenger,
        (context) => context.l10n.staplesRemoved(food.name),
        undo: () => unawaited(
          _try(
            messenger,
            food.name,
            // Read again: the page may be closed by then.
            () => container
                .read(staplesProvider.notifier)
                .setTagged(food, tagged: true),
          ),
        ),
      );
    }
  }

  /// Puts [food] on the shopping list, unless it is on it.
  Future<void> _buy(Food food) async {
    if (!_buying.add(food.id)) return;
    final messenger = ScaffoldMessenger.of(context);
    final list = ref.read(shoppingListProvider.notifier);
    Failure? failure;
    var onList = false;
    try {
      // Someone else may have added it meanwhile.
      await ref.read(shoppingListProvider.future);
      await list.catchUp();
      onList = _onList(ref.read(shoppingListProvider).value).contains(food.id);
      if (!onList) failure = await list.addItem(food.id, 0);
    } on Failure catch (error) {
      failure = error;
    } on Object catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'shopping',
        ),
      );
      failure = ServerFailure(cause: error);
    } finally {
      _buying.remove(food.id);
    }
    _show(
      messenger,
      (context) => switch (failure) {
        final failure? => context.l10n.shoppingAddFailed(
          food.name,
          failureMessage(context, failure),
        ),
        null when onList => context.l10n.staplesOnList(food.name),
        null => context.l10n.shoppingAdded(food.name),
      },
    );
  }

  /// Tags the chosen basics; the ones that failed stay chosen.
  Future<void> _addBasics() async {
    final messenger = ScaffoldMessenger.of(context);
    final staples = ref.read(staplesProvider.notifier);
    setState(() => _addingBasics = true);
    // The list, and with it these, goes on once the first is added.
    for (final name in [..._basics]) {
      if (!await _try(messenger, name, () => staples.addNamed(name))) break;
      _basics.remove(name);
    }
    if (mounted) setState(() => _addingBasics = false);
    if (_basics.isEmpty) {
      _show(messenger, (context) => context.l10n.staplesAdded);
    }
  }

  /// The foods with an open entry on the list.
  static Set<int> _onList(ShoppingListView? list) => {
    for (final entry in list?.entries ?? const <ShoppingEntry>[])
      if (!entry.checked) entry.food.id,
  };

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final foods = ref.watch(staplesProvider);
    return UpScope(
      onUp: () => context.go('/shopping'),
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: t.sizeWide),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      t.space5,
                      t.space3,
                      t.space5,
                      t.space3,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            RoundIconButton(
                              icon: Icons.arrow_back_rounded,
                              label: l10n.back,
                              onPressed: _leave,
                            ),
                            SizedBox(width: t.space3),
                            Expanded(
                              child: Semantics(
                                header: true,
                                child: Text(
                                  l10n.staplesTitle,
                                  style: t.titleM.copyWith(color: t.ink),
                                ),
                              ),
                            ),
                            SizedBox(width: t.space2),
                            InfoButton(
                              label: l10n.staplesInfoLabel,
                              shown: _infoShown,
                              onPressed: () =>
                                  setState(() => _infoShown = !_infoShown),
                            ),
                          ],
                        ),
                        if (_infoShown) ...[
                          SizedBox(height: t.space2),
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              l10n.staplesInfo,
                              style: t.body.copyWith(color: t.inkMuted),
                            ),
                          ),
                        ],
                        SizedBox(height: t.space3),
                        SearchField(
                          controller: _text,
                          label: l10n.staplesSearch,
                          hint: l10n.staplesSearch,
                          clearLabel: l10n.searchClear,
                          onChanged: (_) => setState(() {}),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: switch (foods) {
                      AsyncValue(:final value?) => _list(context, value),
                      AsyncError(:final error, isLoading: false) => FailureView(
                        error: error,
                        onRetry: () => ref.invalidate(staplesProvider),
                      ),
                      _ => const LoadingIndicator(),
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _list(BuildContext context, List<Food> foods) {
    final t = context.tokens;
    final l10n = context.l10n;
    final text = TextMatcher(_text.text);
    final typed = _text.text.trim();
    final tagged = <Food>[];
    final others = <Food>[];
    for (final food in foods) {
      if (!text.food(food)) continue;
      (food.onHand ? tagged : others).add(food);
    }
    _sort(tagged);
    _sort(others);
    // Names that start with the text first, as Tandoor's search has them.
    final start = foldText(typed);
    bool starts(Food food) => foldText(food.name).startsWith(start);
    final offered = text.isEmpty
        ? const <Food>[]
        : [
            ...others.where(starts),
            ...others.where((food) => !starts(food)),
          ].take(_maxOffered);
    final known = foods.any(
      (food) =>
          food.name.toLowerCase() == typed.toLowerCase() ||
          food.pluralName?.toLowerCase() == typed.toLowerCase(),
    );
    final empty = text.isEmpty && (tagged.isEmpty || _addingBasics);

    final categories = <int?, List<Food>>{};
    for (final food in tagged) {
      (categories[food.category?.id] ??= []).add(food);
    }
    final sorted = [
      for (final group in categories.values) ?group.first.category,
    ]..sort(compareCategories);
    final onList = _onList(ref.watch(shoppingListProvider).value);

    Widget row(Food food) => _StapleRow(
      key: ValueKey(food.id),
      food: food,
      onList: onList.contains(food.id),
      onBuy: () => unawaited(_buy(food)),
      onRemove: () => unawaited(_untag(food)),
    );

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        t.space5,
        0,
        t.space5,
        t.space6 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        if (empty)
          _basicsToChoose(context)
        else ...[
          for (final category in sorted) ...[
            _Heading(category.name),
            for (final food in categories[category.id]!) row(food),
          ],
          if (categories[null] case final rest?) ...[
            _Heading(l10n.shoppingUncategorized),
            for (final food in rest) row(food),
          ],
          if (offered.isNotEmpty || (typed.isNotEmpty && !known)) ...[
            _Heading(l10n.staplesAddHeading),
            for (final food in offered)
              _OfferRow(
                key: ValueKey(food.id),
                text: food.name,
                label: l10n.staplesAdd(food.name),
                onTap: () => unawaited(_tag(food)),
              ),
            if (!known)
              _OfferRow(
                text: l10n.staplesCreate(typed),
                label: l10n.staplesCreate(typed),
                onTap: () => unawaited(_create(typed)),
              ),
          ],
        ],
      ],
    );
  }

  static void _sort(List<Food> foods) => foods.sort((a, b) {
    final byName = foldText(a.name).compareTo(foldText(b.name));
    return byName != 0 ? byName : a.id.compareTo(b.id);
  });

  Widget _basicsToChoose(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: t.space2),
        Text(l10n.staplesEmpty, style: t.body.copyWith(color: t.ink)),
        SizedBox(height: t.space2),
        for (final name in l10n.staplesBasics.split(', '))
          IngredientRow(
            name: name,
            selected: _basics.contains(name),
            toggleLabel: name,
            onToggle: _addingBasics
                ? () {}
                : () => setState(
                    () => _basics.contains(name)
                        ? _basics.remove(name)
                        : _basics.add(name),
                  ),
          ),
        SizedBox(height: t.space3),
        OfflineDisabled(
          builder: (context, enabled) => PillButton(
            label: l10n.staplesAddSelected(_basics.length),
            busyLabel: _addingBasics ? l10n.shoppingSheetAdding : null,
            onPressed: enabled && _basics.isNotEmpty ? _addBasics : null,
          ),
        ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: EdgeInsets.only(top: t.space4, bottom: t.space1),
      child: Semantics(
        header: true,
        child: Text(
          text.toUpperCase(),
          style: t.overline.copyWith(color: t.inkMuted),
        ),
      ),
    );
  }
}

/// A tagged food with its buttons.
class _StapleRow extends StatelessWidget {
  const _StapleRow({
    super.key,
    required this.food,
    required this.onList,
    required this.onBuy,
    required this.onRemove,
  });

  final Food food;

  /// Whether it is on the shopping list; tapping the cart then says so.
  final bool onList;
  final VoidCallback onBuy;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final touch = BoxConstraints(minWidth: t.sizeTouch, minHeight: t.sizeTouch);
    return Row(
      children: [
        Expanded(
          child: Text(food.name, style: t.bodyL.copyWith(color: t.ink)),
        ),
        OfflineDisabled(
          builder: (context, enabled) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: onList
                    ? l10n.staplesOnList(food.name)
                    : l10n.staplesBuy(food.name),
                icon: Icon(
                  onList
                      ? Icons.shopping_cart_rounded
                      : Icons.add_shopping_cart_rounded,
                ),
                color: onList ? t.sage : t.inkMuted,
                constraints: touch,
                onPressed: enabled ? onBuy : null,
              ),
              IconButton(
                tooltip: l10n.staplesRemove(food.name),
                icon: const Icon(Icons.close_rounded),
                color: t.inkMuted,
                constraints: touch,
                onPressed: enabled ? onRemove : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A search result to add with a tap.
class _OfferRow extends StatelessWidget {
  const _OfferRow({
    super.key,
    required this.text,
    required this.label,
    required this.onTap,
  });

  final String text;

  /// For screen readers.
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return OfflineDisabled(
      builder: (context, enabled) => Semantics(
        button: true,
        enabled: enabled,
        label: label,
        onTap: enabled ? onTap : null,
        excludeSemantics: true,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(t.radiusM),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: t.sizeTouch),
            child: Row(
              children: [
                Expanded(
                  child: Text(text, style: t.bodyL.copyWith(color: t.ink)),
                ),
                Icon(Icons.add_rounded, color: t.sage),
                SizedBox(width: t.space3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
