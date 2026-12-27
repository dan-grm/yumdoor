import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/repository_providers.dart';
import '../../core/failures.dart';
import '../../design/components/buttons.dart';
import '../../design/components/filter_chips.dart';
import '../../design/design.dart';
import '../../domain/models/recipe_query.dart';
import '../../domain/models/saved_filter.dart';
import '../../l10n/l10n.dart';
import '../common/app_sheet.dart';
import '../common/failure_view.dart';
import '../common/loading_indicator.dart';
import '../common/offline_disabled.dart';
import 'saved_filter_form.dart';
import 'search_providers.dart';

/// Whether [filter] is the search [query] shows.
/// One that finds every recipe in the default order never shows as applied:
/// it is the plain search, and tapping it shows that.
bool isSavedFilterApplied(SavedFilter filter, RecipeQuery query) =>
    switch (filter.query) {
      const RecipeQuery() => false,
      final saved? => saved == query.copyWith(text: query.text.trim()),
      null => query.savedFilter == filter.id,
    };

/// The saved searches as chips above the results, the applied one first:
/// tapping one applies it, replacing the current search, and tapping it
/// again clears the search. Then "Suche speichern" for the current search
/// and "Verwalten" to rename and delete them. Nothing while there is nothing
/// to show.
class SavedFilterRow extends ConsumerWidget {
  const SavedFilterRow({
    super.key,
    required this.query,
    required this.onChange,
    this.current,
  });

  final RecipeQuery query;
  final void Function(RecipeQuery query) onChange;

  /// The search as it is now, with text typed since [query]; saving saves
  /// that. [query] if `null`.
  final RecipeQuery Function()? current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final all = ref.watch(savedFiltersProvider).value ?? const [];
    // The one applied first, so it shows without scrolling the row.
    final filters = [
      ...all.where((f) => isSavedFilterApplied(f, query)),
      ...all.where((f) => !isSavedFilterApplied(f, query)),
    ];
    // A saved search the chips can't show can't be saved inside another,
    // nor one that is saved already, nor what Tandoor can't search for.
    final canSave =
        !query.isEmpty &&
        query.storable == query.copyWith(text: query.text.trim()) &&
        !all.any((f) => isSavedFilterApplied(f, query));
    // Unlike "Schnell", a diet reads like a search worth keeping.
    final note = query.diet == null
        ? null
        : Padding(
            padding: EdgeInsets.symmetric(
              horizontal: t.space5,
              vertical: t.space1,
            ),
            child: Text(
              l10n.searchDietNotSaved,
              style: t.caption.copyWith(color: t.inkMuted),
            ),
          );
    if (filters.isEmpty && !canSave) return note ?? const SizedBox.shrink();
    final row = Padding(
      padding: EdgeInsets.only(top: t.space1),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: t.space5),
        child: Row(
          spacing: t.space2,
          children: [
            for (final filter in filters)
              ChoiceFilterChip(
                label: filter.name,
                selected: isSavedFilterApplied(filter, query),
                onSelected: () => onChange(switch (filter.query) {
                  _ when !isSavedFilterApplied(filter, query) => filter.search,
                  // Only the saved search goes; what was added to it stays,
                  // text typed moments ago too.
                  null => (current?.call() ?? query).copyWith(
                    savedFilter: null,
                  ),
                  _ => const RecipeQuery(),
                }),
              ),
            if (canSave)
              OfflineDisabled(
                builder: (context, enabled) => AddFilterChip(
                  label: l10n.searchSavedSave,
                  tooltip: l10n.searchSavedSave,
                  onPressed: enabled ? () => _save(context, ref) : null,
                ),
              ),
            if (filters.isNotEmpty)
              _TextAction(
                label: l10n.searchSavedManage,
                icon: Icons.tune_rounded,
                onPressed: () =>
                    showSavedFilterManager(context, current?.call() ?? query),
              ),
          ],
        ),
      ),
    );
    if (note == null) return row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [row, note],
    );
  }

  Future<void> _save(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    // The providers outlive this row, which may be gone when the request
    // returns.
    final container = ProviderScope.containerOf(context, listen: false);
    final query = current?.call() ?? this.query;
    // The text was cleared since; nothing left to save.
    if (query.isEmpty) return;
    final name = await _askName(
      context,
      title: l10n.searchSavedSave,
      hint: l10n.searchSavedSaveHint,
      taken: {
        for (final f
            in container.read(savedFiltersProvider).value ??
                const <SavedFilter>[])
          f.name,
      },
    );
    if (name == null || !context.mounted) return;
    try {
      final saved = await container
          .read(savedFilterRepositoryProvider)
          .create(name, query);
      container.invalidate(savedFiltersProvider);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.searchSavedSaved(saved.name))),
      );
    } on Failure catch (failure) {
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(savedFilterFailure(context, failure))),
      );
    }
  }
}

/// The chip of an applied saved search that the other chips can't show
/// ([SavedFilter.query] is `null`), removable like the others.
List<Widget> savedFilterChips(
  BuildContext context, {
  required RecipeQuery query,
  required void Function(RecipeQuery query) onChange,
}) => [
  if (query.savedFilter case final id?)
    _AppliedSavedFilterChip(
      id: id,
      onRemove: () => onChange(query.copyWith(savedFilter: null)),
    ),
];

class _AppliedSavedFilterChip extends ConsumerWidget {
  const _AppliedSavedFilterChip({required this.id, required this.onRemove});

  final int id;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final label = switch (ref.watch(savedFiltersProvider)) {
      AsyncData(:final value) => switch (value
          .where((f) => f.id == id)
          .firstOrNull) {
        final filter? => l10n.searchSavedFilter(filter.name),
        null => l10n.searchFilterUnknown,
      },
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

/// A small text button in the chip row, like the sort button.
class _TextAction extends StatelessWidget {
  const _TextAction({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: label,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(t.radiusM),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: t.sizeTouch),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: t.space2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: t.space1,
              children: [
                Icon(
                  icon,
                  size: t.label.fontSize! + t.space1,
                  color: t.inkMuted,
                ),
                Text(label, style: t.caption.copyWith(color: t.inkMuted)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Lists the saved searches; the user's own can be renamed and deleted
/// there. New ones start with what of [query], the current search, can be
/// saved.
Future<void> showSavedFilterManager(BuildContext context, RecipeQuery query) =>
    showAppSheet<void>(
      context,
      builder: (context) => _SavedFilterManager(query: query),
    );

class _SavedFilterManager extends ConsumerWidget {
  const _SavedFilterManager({required this.query});

  final RecipeQuery query;

  Future<void> _add(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final saved = await showNewSavedFilter(context, initial: query);
    if (saved == null || !context.mounted) return;
    final message = context.l10n.searchSavedSaved(saved.name);
    // To the search page, which now has its chip.
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(t.space5, 0, t.space5, t.space4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.searchSavedManageTitle,
                style: t.titleS.copyWith(color: t.ink),
              ),
            ),
            SizedBox(height: t.space1),
            Text(
              l10n.searchSavedManageHint,
              style: t.caption.copyWith(color: t.inkMuted),
            ),
            SizedBox(height: t.space2),
            ...switch (ref.watch(savedFiltersProvider)) {
              AsyncData(:final value) when value.isEmpty => [
                Padding(
                  padding: EdgeInsets.symmetric(vertical: t.space4),
                  child: Text(
                    l10n.searchSavedNone,
                    textAlign: TextAlign.center,
                    style: t.body.copyWith(color: t.inkMuted),
                  ),
                ),
              ],
              AsyncData(:final value) => [
                for (final filter in value) _ManagedFilter(filter: filter),
              ],
              AsyncError(:final error) => [
                FailureView(
                  error: error,
                  onRetry: () => ref.invalidate(savedFiltersProvider),
                ),
              ],
              _ => [
                Padding(
                  padding: EdgeInsets.all(t.space5),
                  child: const LoadingIndicator(),
                ),
              ],
            },
            SizedBox(height: t.space3),
            OfflineDisabled(
              builder: (context, enabled) => PillButton(
                label: l10n.searchSavedNew,
                icon: Icons.add_rounded,
                kind: PillButtonKind.secondary,
                onPressed: enabled ? () => unawaited(_add(context)) : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ManagedFilter extends ConsumerWidget {
  const _ManagedFilter({required this.filter});

  final SavedFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: t.sizeTouch),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(filter.name, style: t.body.copyWith(color: t.ink)),
                if (!filter.own)
                  Text(
                    l10n.searchSavedShared,
                    style: t.caption.copyWith(color: t.inkMuted),
                  ),
              ],
            ),
          ),
          if (filter.own) ...[
            OfflineDisabled(
              builder: (context, enabled) => IconButton(
                icon: const Icon(Icons.edit_outlined),
                color: t.ink,
                tooltip: l10n.searchSavedRenameLabel(filter.name),
                onPressed: enabled ? () => _rename(context, ref) : null,
              ),
            ),
            OfflineDisabled(
              builder: (context, enabled) => IconButton(
                icon: const Icon(Icons.delete_outline_rounded),
                color: t.danger,
                tooltip: l10n.searchSavedDeleteLabel(filter.name),
                onPressed: enabled ? () => _delete(context, ref) : null,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _rename(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final name = await _askName(
      context,
      title: l10n.searchSavedRenameTitle,
      initial: filter.name,
      taken: {
        for (final f
            in ref.read(savedFiltersProvider).value ?? const <SavedFilter>[])
          if (f.id != filter.id) f.name,
      },
    );
    if (name == null || name == filter.name || !context.mounted) return;
    final repository = ref.read(savedFilterRepositoryProvider);
    await _change(context, () => repository.rename(filter.id, name));
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final t = context.tokens;
        final l10n = context.l10n;
        return AlertDialog(
          title: Text(l10n.searchSavedDeleteTitle(filter.name)),
          content: Text(l10n.searchSavedDeleteText),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: t.danger),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.searchSavedDelete),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !context.mounted) return;
    final repository = ref.read(savedFilterRepositoryProvider);
    await _change(context, () => repository.delete(filter.id));
  }

  /// Runs [change], then reloads the list; a failure is shown as a message.
  Future<void> _change(
    BuildContext context,
    Future<void> Function() change,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    // The sheet may be closed when the request returns.
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      await change();
    } on Failure catch (failure) {
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(savedFilterFailure(context, failure))),
      );
      return;
    }
    container.invalidate(savedFiltersProvider);
  }
}

/// Asks for the name of a saved search; `null` if the dialog was closed.
/// The names in [taken] are refused: Tandoor allows each name once.
Future<String?> _askName(
  BuildContext context, {
  required String title,
  String? hint,
  String initial = '',
  Set<String> taken = const {},
}) => showDialog<String>(
  context: context,
  builder: (context) =>
      _NameDialog(title: title, hint: hint, initial: initial, taken: taken),
);

class _NameDialog extends StatefulWidget {
  const _NameDialog({
    required this.title,
    this.hint,
    required this.initial,
    required this.taken,
  });

  final String title;
  final String? hint;
  final String initial;
  final Set<String> taken;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _name = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    final l10n = context.l10n;
    final error = name.isEmpty
        ? l10n.searchSavedNameEmpty
        : widget.taken.contains(name)
        ? l10n.searchSavedNameTaken
        : null;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final hint = widget.hint;
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hint != null) ...[
            Text(hint, style: t.body.copyWith(color: t.inkMuted)),
            SizedBox(height: t.space3),
          ],
          TextField(
            controller: _name,
            autofocus: true,
            maxLength: savedFilterNameLength,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: l10n.searchSavedName,
              errorText: _error,
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        TextButton(onPressed: _submit, child: Text(l10n.searchSavedConfirm)),
      ],
    );
  }
}
