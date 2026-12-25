import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../design/components/filter_chips.dart';
import '../../domain/models/recipe_query.dart';
import '../../l10n/l10n.dart';
import 'filter_name_chips.dart';
import 'filter_picker_sheet.dart';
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
      FoodFilterChip(
        id: id,
        onRemove: () =>
            onChange(query.copyWith(foodIds: {...query.foodIds}..remove(id))),
      ),
    for (final id in query.keywordIds)
      KeywordFilterChip(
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

/// Lets the user choose the foods or keywords to filter by, starting with those
/// of [query]. The answer puts them into a query, which may have changed in the
/// meantime; `null` if nothing changed.
Future<RecipeQuery Function(RecipeQuery query)?> pickIngredientFilter(
  BuildContext context,
  FilterKind kind,
  RecipeQuery query,
) async {
  final food = kind == FilterKind.food;
  final before = food ? query.foodIds : query.keywordIds;
  final ids = await showFilterPicker(context, kind: kind, selected: before);
  if (setEquals(ids, before)) return null;
  return (RecipeQuery query) =>
      food ? query.copyWith(foodIds: ids) : query.copyWith(keywordIds: ids);
}

/// The filters that are set before the "+" chips, so they show without
/// scrolling the row.
List<Widget> selectedFirst(List<Widget> chips) => [
  ...chips.where((chip) => chip is! AddFilterChip),
  ...chips.whereType<AddFilterChip>(),
];
