import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/repository_providers.dart';
import '../../core/failures.dart';
import '../../design/components/filter_chips.dart';
import '../../design/design.dart';
import '../../domain/models/meal_type.dart';
import '../../domain/services/meal_kind.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/loading_indicator.dart';
import '../common/offline_disabled.dart';
import '../editor/editor_field.dart';
import 'planner_providers.dart';

/// The meal types to choose from, given [types], the space's: see
/// [mealTypeOptions].
List<MealType> mealTypeChoices(AppLocalizations l10n, List<MealType> types) =>
    mealTypeOptions(
      types,
      nameOf: (kind) => switch (kind) {
        MealKind.breakfast => l10n.mealBreakfast,
        MealKind.lunch => l10n.mealLunch,
        MealKind.dinner => l10n.mealDinner,
        MealKind.snack => l10n.mealSnack,
      },
    );

/// The meal types as chips, one of them [selected], and "Neu", which adds one
/// and selects it. While they load, a spinner; if that fails, the reason and a
/// retry button.
///
/// The one selected may be one the server doesn't have yet
/// ([isUnsavedMealType]).
class MealTypePicker extends ConsumerWidget {
  const MealTypePicker({
    super.key,
    required this.mealTypes,
    required this.selected,
    required this.onSelected,
  });

  /// The meal types of the space.
  final AsyncValue<List<MealType>> mealTypes;
  final MealType? selected;
  final ValueChanged<MealType> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final loaded = mealTypes.value;
    // Not while trying again after a failure.
    if (loaded != null && !mealTypes.hasError) {
      final selected = this.selected;
      final types = mealTypeChoices(l10n, [
        ...loaded,
        // Just added, and the list is loading again.
        if (selected != null &&
            !isUnsavedMealType(selected) &&
            !loaded.any((type) => type.id == selected.id))
          selected,
      ]);
      return Wrap(
        spacing: t.space2,
        children: [
          for (final type in types)
            ChoiceFilterChip(
              label: type.name,
              selected: type.id == selected?.id,
              onSelected: () => onSelected(type),
            ),
          OfflineDisabled(
            builder: (context, enabled) => AddFilterChip(
              label: l10n.mealTypeNew,
              tooltip: l10n.mealTypeNewTooltip,
              onPressed: enabled
                  ? () async {
                      final created = await showDialog<MealType>(
                        context: context,
                        builder: (context) => _NewMealTypeDialog(
                          taken: [for (final type in types) type.name],
                        ),
                      );
                      if (created != null && context.mounted) {
                        onSelected(created);
                      }
                    }
                  : null,
            ),
          ),
        ],
      );
    }
    return switch (mealTypes) {
      AsyncValue(:final error?, isLoading: false) => Row(
        children: [
          Expanded(
            child: Text(
              failureMessage(context, error),
              style: t.caption.copyWith(color: t.danger),
            ),
          ),
          TextButton(
            onPressed: () => ref.invalidate(mealTypesProvider),
            child: Text(l10n.retry),
          ),
        ],
      ),
      _ => SizedBox(height: t.sizeTouch, child: const LoadingIndicator()),
    };
  }
}

/// Adds a meal type to the space and closes with it. Names in [taken] are
/// refused, ignoring case.
class _NewMealTypeDialog extends ConsumerStatefulWidget {
  const _NewMealTypeDialog({required this.taken});

  final List<String> taken;

  @override
  ConsumerState<_NewMealTypeDialog> createState() => _NewMealTypeDialogState();
}

class _NewMealTypeDialogState extends ConsumerState<_NewMealTypeDialog> {
  final _name = TextEditingController();
  var _creating = false;

  /// Why it wasn't added.
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_creating) return;
    final l10n = context.l10n;
    final name = _name.text.trim();
    final lower = name.toLowerCase();
    final error = name.isEmpty
        ? l10n.mealTypeNewEmpty
        : widget.taken.any((taken) => taken.trim().toLowerCase() == lower)
        ? l10n.mealTypeNewExists
        : null;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    // Also reloads the list if the dialog is closed meanwhile.
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() {
      _creating = true;
      _error = null;
    });
    try {
      final type = await ref.read(mealTypeRepositoryProvider).create(name);
      container.invalidate(mealTypesProvider);
      if (mounted) Navigator.of(context).pop(type);
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _creating = false;
        _error = l10n.planSheetMealTypeCreateFailed(
          failureMessage(context, failure),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopScope(
      canPop: !_creating,
      child: AlertDialog(
        // Room for the field above the keyboard, also in landscape.
        scrollable: true,
        title: Text(l10n.mealTypeNewTitle),
        content: EditorField(
          label: l10n.mealTypeNewName,
          hint: l10n.planSheetMealTypeHint,
          controller: _name,
          maxLength: maxMealTypeNameLength,
          enabled: !_creating,
          autofocus: true,
          error: _error,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onSubmitted: (_) => _create(),
        ),
        actions: [
          TextButton(
            onPressed: _creating ? null : () => Navigator.of(context).pop(),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          TextButton(
            onPressed: _creating ? null : _create,
            child: Text(l10n.mealTypeNewAdd),
          ),
        ],
      ),
    );
  }
}
