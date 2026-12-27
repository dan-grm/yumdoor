import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/repository_providers.dart';
import '../../core/failures.dart';
import '../../design/components/buttons.dart';
import '../../design/components/ingredient_row.dart';
import '../../design/design.dart';
import '../../domain/models/ingredient.dart';
import '../../domain/models/recipe.dart';
import '../../domain/services/ingredient_sections.dart';
import '../../domain/services/recipe_shopping.dart';
import '../../domain/services/scaling_service.dart';
import '../../l10n/formatting.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/loading_indicator.dart';
import '../common/offline_disabled.dart';
import '../planner/plan_sheet.dart';
import 'ingredient_lines.dart';

/// Opens the [ShoppingSheet] for [servings] of the recipe [recipeId].
///
/// [onAdded] is called with how many ingredients were put on the shopping
/// list, [onFailedAfterClose] if adding failed after the sheet was dragged
/// away; both may come after this screen is gone.
Future<void> showShoppingSheet(
  BuildContext context, {
  required int recipeId,
  required int servings,
  required ValueChanged<int> onAdded,
  required ValueChanged<Failure> onFailedAfterClose,
}) => showPlannerSheet<void>(
  context,
  (context) => ShoppingSheet(
    recipeId: recipeId,
    servings: servings,
    onAdded: onAdded,
    onFailedAfterClose: onFailedAfterClose,
  ),
);

/// Chooses which ingredients of a recipe go on the shopping list, with their
/// amounts for [servings]. All are chosen at first except what is on hand;
/// nothing is added before "Hinzufügen". A failure keeps the sheet and the
/// choice, to try again.
class ShoppingSheet extends ConsumerStatefulWidget {
  const ShoppingSheet({
    super.key,
    required this.recipeId,
    required this.servings,
    required this.onAdded,
    required this.onFailedAfterClose,
  });

  final int recipeId;
  final int servings;
  final ValueChanged<int> onAdded;
  final ValueChanged<Failure> onFailedAfterClose;

  @override
  ConsumerState<ShoppingSheet> createState() => _ShoppingSheetState();
}

class _ShoppingSheetState extends ConsumerState<ShoppingSheet> {
  Recipe? _recipe;
  Object? _loadError;

  List<IngredientSection> _sections = const [];

  /// The ids of the ingredients to add.
  final _selected = <int>{};

  /// Makes adding again after a failure a retry.
  final _attempt = Object();

  /// The sheet's own route.
  ModalRoute<Object?>? _route;

  var _adding = false;
  String? _error;

  Iterable<Ingredient> get _ingredients => _sections
      .expand((section) => section.ingredients)
      .where((ingredient) => !ingredient.isHeader);

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  /// Reads the recipe again: what is on hand may have changed since it was
  /// opened.
  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final recipe = await ref
          .read(recipeRepositoryProvider)
          .fetchRecipe(widget.recipeId);
      if (!mounted) return;
      setState(() {
        _recipe = recipe;
        _sections = shoppableSections(recipe.steps);
        _selected
          ..clear()
          ..addAll([
            for (final ingredient in _ingredients)
              if (!ingredient.food!.onHand) ingredient.id,
          ]);
      });
    } on Failure catch (failure) {
      if (mounted) setState(() => _loadError = failure);
    } on Object catch (error, stack) {
      final failure = _reported(error, stack);
      if (mounted) setState(() => _loadError = failure);
    }
  }

  /// A bug rather than the server; reported, and said like a server error.
  static Failure _reported(Object error, StackTrace stack) {
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stack, library: 'shopping'),
    );
    return ServerFailure(cause: error);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
  }

  /// Closes this sheet, and nothing that may be open above it.
  void _close() {
    final route = _route!;
    final navigator = route.navigator!;
    route.isCurrent ? navigator.pop() : navigator.removeRoute(route);
  }

  Future<void> _add(Recipe recipe) async {
    final onAdded = widget.onAdded;
    final onFailedAfterClose = widget.onFailedAfterClose;
    setState(() {
      _adding = true;
      _error = null;
    });
    Failure? failure;
    var count = 0;
    try {
      final added = await ref
          .read(shoppingRepositoryProvider)
          .addRecipe(
            recipe,
            widget.servings.toDouble(),
            ingredientIds: {..._selected},
            attempt: _attempt,
          );
      count = added.neededCount;
    } on Failure catch (error) {
      failure = error;
    } on Object catch (error, stack) {
      failure = _reported(error, stack);
    }
    // Not if it was dragged away meanwhile; it may still be closing then.
    final open = mounted && (_route?.isActive ?? false);
    if (failure == null) {
      if (open) _close();
      onAdded(count);
    } else if (!open) {
      onFailedAfterClose(failure);
    } else {
      setState(() {
        _adding = false;
        _error = context.l10n.recipeShopFailed(
          failureMessage(context, failure!),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final recipe = _recipe;
    final loadError = _loadError;
    final all = [for (final ingredient in _ingredients) ingredient.id];

    final Widget body;
    if (loadError != null) {
      body = FailureView(error: loadError, onRetry: _load);
    } else if (recipe == null) {
      body = Padding(
        padding: EdgeInsets.all(t.space6),
        child: const LoadingIndicator(),
      );
    } else if (all.isEmpty) {
      body = Padding(
        padding: EdgeInsets.fromLTRB(t.space5, t.space3, t.space5, t.space5),
        child: Text(
          l10n.recipeShopNoIngredients,
          style: t.body.copyWith(color: t.inkMuted),
        ),
      );
    } else {
      final any = _selected.isNotEmpty;
      body = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: t.space5),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  l10n.shoppingSheetServings(
                    servingsLabel(
                      context,
                      widget.servings,
                      recipe.servingsText,
                    ),
                  ),
                  style: t.body.copyWith(color: t.inkMuted),
                ),
                TextButton(
                  onPressed: _adding
                      ? null
                      : () => setState(
                          () => any ? _selected.clear() : _selected.addAll(all),
                        ),
                  child: Text(
                    any
                        ? l10n.shoppingSheetSelectNone
                        : l10n.shoppingSheetSelectAll,
                    style: t.label.copyWith(color: t.sage),
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: t.space5),
              child: _list(context, recipe),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              t.space5,
              t.space3,
              t.space5,
              t.space4,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error case final error?) ...[
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      error,
                      style: t.caption.copyWith(color: t.danger),
                    ),
                  ),
                  SizedBox(height: t.space2),
                ],
                OfflineDisabled(
                  builder: (context, enabled) => PillButton(
                    label: l10n.shoppingSheetAdd(
                      all.where(_selected.contains).length,
                    ),
                    busyLabel: _adding ? l10n.shoppingSheetAdding : null,
                    onPressed: enabled && _selected.isNotEmpty
                        ? () => _add(recipe)
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return PopScope(
      canPop: !_adding,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: t.space5),
              child: Semantics(
                header: true,
                child: Text(
                  l10n.shoppingSheetTitle,
                  style: t.titleM.copyWith(color: t.ink),
                ),
              ),
            ),
            Flexible(child: body),
          ],
        ),
      ),
    );
  }

  Widget _list(BuildContext context, Recipe recipe) {
    final format = LocaleFormat.of(context);
    final scaling = ScalingService(
      recipeServings: recipe.servings,
      servings: widget.servings,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (:heading, :ingredients) in _sections) ...[
          if (heading.isNotEmpty) IngredientGroupTitle(heading),
          for (final ingredient in ingredients)
            if (scaling.scale(ingredient) case final line)
              if (line.isHeader)
                IngredientHeaderLine(line.name)
              else
                IngredientRow(
                  name: line.name,
                  note: [
                    line.note,
                    if (ingredient.food!.onHand) context.l10n.shoppingOnHand,
                  ].where((part) => part.isNotEmpty).join(' · '),
                  amount: ingredientAmount(format, line),
                  selected: _selected.contains(ingredient.id),
                  toggleLabel: line.name,
                  // The choice stays as it is sent while adding.
                  onToggle: _adding
                      ? () {}
                      : () => setState(
                          () => _selected.contains(ingredient.id)
                              ? _selected.remove(ingredient.id)
                              : _selected.add(ingredient.id),
                        ),
                ),
        ],
      ],
    );
  }
}
