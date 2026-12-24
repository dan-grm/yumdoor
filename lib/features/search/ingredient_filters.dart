import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/components/filter_chips.dart';
import '../../domain/models/recipe_query.dart';
import '../../l10n/l10n.dart';
import 'filter_picker_sheet.dart';
import 'match_label.dart';
import 'search_providers.dart';

/// The chips for the foods and keywords of [query], each removable, and those
/// that add one, for which [onAdd] should call [pickIngredientFilter].
List<Widget> ingredientFilterChips(
  BuildContext context, {
  required RecipeQuery query,
  required void Function(FilterKind kind) onAdd,
  required void Function(RecipeQuery query) onChange,
}) {
  final l10n = context.l10n;
  return [
    for (final id in query.foodIds)
      _FoodChip(
        id: id,
        onRemove: () =>
            onChange(query.copyWith(foodIds: {...query.foodIds}..remove(id))),
      ),
    for (final id in query.keywordIds)
      _KeywordChip(
        id: id,
        onRemove: () => onChange(
          query.copyWith(keywordIds: {...query.keywordIds}..remove(id)),
        ),
      ),
    AddFilterChip(
      label: l10n.searchAddFood,
      tooltip: l10n.pickerFoodTitle,
      onPressed: () => onAdd(FilterKind.food),
    ),
    AddFilterChip(
      label: l10n.searchAddKeyword,
      tooltip: l10n.pickerKeywordTitle,
      onPressed: () => onAdd(FilterKind.keyword),
    ),
  ];
}

/// Asks for a food or keyword that isn't in [query] yet. The answer adds it
/// to a query, which may have changed in the meantime; `null` if closed.
Future<RecipeQuery Function(RecipeQuery query)?> pickIngredientFilter(
  BuildContext context,
  FilterKind kind,
  RecipeQuery query,
) async {
  final food = kind == FilterKind.food;
  final id = await showFilterPicker(
    context,
    kind: kind,
    exclude: food ? query.foodIds : query.keywordIds,
  );
  if (id == null) return null;
  return (RecipeQuery query) => food
      ? query.copyWith(foodIds: {...query.foodIds, id})
      : query.copyWith(keywordIds: {...query.keywordIds, id});
}

/// The filters that are set before the "+" chips, so they show without
/// scrolling the row.
List<Widget> selectedFirst(List<Widget> chips) => [
  ...chips.where((chip) => chip is! AddFilterChip),
  ...chips.whereType<AddFilterChip>(),
];

class _FoodChip extends ConsumerWidget {
  const _FoodChip({required this.id, required this.onRemove});

  final int id;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final label = switch (ref.watch(foodProvider(id))) {
      AsyncData(:final value) => foodFilterLabel(context, value),
      AsyncError() => l10n.searchFilterUnknown,
      _ => l10n.searchFilterLoading,
    };
    return SelectedFilterChip(
      label: label,
      removeLabel: l10n.searchRemoveFilter(label),
      onRemove: onRemove,
    );
  }
}

class _KeywordChip extends ConsumerWidget {
  const _KeywordChip({required this.id, required this.onRemove});

  final int id;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final label = switch (ref.watch(keywordProvider(id))) {
      AsyncData(:final value) => value.name,
      AsyncError() => l10n.searchFilterUnknown,
      _ => l10n.searchFilterLoading,
    };
    return SelectedFilterChip(
      label: label,
      removeLabel: l10n.searchRemoveFilter(label),
      onRemove: onRemove,
    );
  }
}
