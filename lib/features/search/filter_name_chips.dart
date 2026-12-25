import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/components/filter_chips.dart';
import '../../l10n/l10n.dart';
import 'match_label.dart';
import 'search_providers.dart';

/// The chip of the food [id] as a filter, which removes it.
class FoodFilterChip extends ConsumerWidget {
  const FoodFilterChip({super.key, required this.id, required this.onRemove});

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

/// The chip of the keyword [id] as a filter, which removes it.
class KeywordFilterChip extends ConsumerWidget {
  const KeywordFilterChip({
    super.key,
    required this.id,
    required this.onRemove,
  });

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
