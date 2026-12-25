import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/offline.dart';
import '../../app/repository_providers.dart';
import '../../core/failures.dart';
import '../../design/components/buttons.dart';
import '../../design/design.dart';
import '../../domain/models/recipe_book.dart';
import '../../domain/models/saved_filter.dart';
import '../../domain/models/user_ref.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/loading_indicator.dart';
import '../common/user_avatar.dart';
import '../editor/editor_field.dart';
import '../planner/plan_sheet.dart';
import '../search/search_providers.dart';
import 'book_providers.dart';
import 'book_sheet.dart';

/// What the editor did with the book it was opened for.
enum BookEditOutcome { created, saved, deleted }

/// Opens the [BookEditorSheet]: for a new book, or for [book] (one of the
/// user's own). Completes with what was done, `null` if the user closed it
/// without. Says so in a snackbar.
Future<BookEditOutcome?> showBookEditor(
  BuildContext context, {
  RecipeBook? book,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final outcome = await showPlannerSheet<(BookEditOutcome, RecipeBook)>(
    context,
    (context) => BookEditorSheet(book: book),
  );
  if (outcome == null) return null;
  final (what, result) = outcome;
  if (messenger.mounted) {
    final l10n = messenger.context.l10n;
    messenger.showSnackBar(
      SnackBar(
        content: Text(switch (what) {
          BookEditOutcome.created => l10n.bookEditorCreated(result.name),
          BookEditOutcome.saved => l10n.bookEditorSaved(result.name),
          BookEditOutcome.deleted => l10n.bookDeleted(result.name),
        }),
      ),
    );
  }
  return what;
}

/// Creates a book or edits one of the user's own. The name comes first; the
/// description, who the book is shared with and the optional saved search
/// that makes it dynamic are below. An existing book can also be deleted
/// here, after a confirmation.
///
/// Closes with `(outcome, book)`, the book as it was saved or, for a deleted
/// one, as it was. After a delete the caller leaves the book's screen and
/// then reloads the lists, so the screen doesn't flash "not found".
class BookEditorSheet extends ConsumerStatefulWidget {
  const BookEditorSheet({super.key, this.book});

  /// The book to edit; `null` creates one.
  final RecipeBook? book;

  @override
  ConsumerState<BookEditorSheet> createState() => _BookEditorSheetState();
}

class _BookEditorSheetState extends ConsumerState<BookEditorSheet> {
  late final _name = TextEditingController(text: widget.book?.name);
  late final _description = TextEditingController(
    text: widget.book?.description,
  );

  /// The users the book is shared with, by id.
  late final Set<int> _shared = {
    for (final user in widget.book?.sharedWith ?? const <UserRef>[]) user.id,
  };
  late SavedFilter? _savedSearch = widget.book?.savedSearch;

  /// The other users of the space, `null` until loaded.
  List<UserRef>? _users;
  Object? _usersError;

  var _showNameError = false;
  var _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_loadUsers());
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() => _usersError = null);
    try {
      final repository = ref.read(userRepositoryProvider);
      final users = await repository.users();
      final me = await repository.currentUserId();
      if (mounted) {
        setState(() => _users = users.where((user) => user.id != me).toList());
      }
    } on Failure catch (failure) {
      if (mounted) setState(() => _usersError = failure);
    }
  }

  /// The people the book can be shared with: the space's other users, and
  /// those it is shared with already, even if they are not listed any more.
  List<UserRef> _candidates() {
    final users = _users ?? const <UserRef>[];
    final known = {for (final user in users) user.id};
    return [
      ...users,
      for (final user in widget.book?.sharedWith ?? const <UserRef>[])
        if (!known.contains(user.id)) user,
    ];
  }

  List<SavedFilter> _searches() {
    final all = ref.read(savedFiltersProvider).value ?? const <SavedFilter>[];
    final current = widget.book?.savedSearch;
    return [
      ...all,
      if (current != null && !all.any((f) => f.id == current.id)) current,
    ];
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _showNameError = true);
      return;
    }
    if (_busy) return;
    final repository = ref.read(bookRepositoryProvider);
    final container = ProviderScope.containerOf(context, listen: false);
    final navigator = Navigator.of(context);
    final existing = widget.book;
    final sharedWith = [
      for (final user in _candidates())
        if (_shared.contains(user.id)) user,
    ];
    final savedSearch = _savedSearch;
    setState(() {
      _busy = true;
      _error = null;
    });
    final RecipeBook saved;
    try {
      saved = existing == null
          ? await repository.create(
              name: name,
              description: _description.text.trim(),
              sharedWith: sharedWith,
              savedSearch: savedSearch,
            )
          : await repository.update(
              existing.copyWith(
                name: name,
                description: _description.text.trim(),
                sharedWith: sharedWith,
                savedSearch: savedSearch,
              ),
            );
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = context.l10n.bookEditorFailed(
          failureMessage(context, failure),
        );
      });
      return;
    }
    container
      ..invalidate(booksProvider)
      ..invalidate(recipeBooksProvider);
    bookContentsChanged(container);
    if (!mounted) return;
    navigator.pop((
      existing == null ? BookEditOutcome.created : BookEditOutcome.saved,
      saved,
    ));
  }

  Future<void> _delete() async {
    final book = widget.book;
    if (book == null || _busy) return;
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final t = context.tokens;
        return AlertDialog(
          title: Text(l10n.bookDeleteTitle),
          content: Text(l10n.bookDeleteBody(book.name)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.bookDeleteKeep),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: t.danger),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.bookDeleteConfirm),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    final repository = ref.read(bookRepositoryProvider);
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await repository.delete(book.id);
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = l10n.bookDeleteFailed(failureMessage(context, failure));
      });
      return;
    }
    if (!mounted) return;
    navigator.pop((BookEditOutcome.deleted, book));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final offline = ref.watch(isOfflineProvider);
    final editing = widget.book != null;
    final canWrite = !offline && !_busy;
    final searches = _searches();
    final savedFilters = ref.watch(savedFiltersProvider);

    return PopScope(
      canPop: !_busy,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(t.space5, 0, t.space5, t.space4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    editing
                        ? l10n.bookEditorEditTitle
                        : l10n.bookEditorNewTitle,
                    style: t.titleM.copyWith(color: t.ink),
                  ),
                ),
                SizedBox(height: t.space3),
                EditorField(
                  label: l10n.bookSheetNameLabel,
                  controller: _name,
                  onChanged: (_) => setState(() => _showNameError = false),
                  error: _showNameError && _name.text.trim().isEmpty
                      ? l10n.bookEditorNameRequired
                      : null,
                  maxLength: maxBookNameLength,
                  autofocus: !editing,
                  enabled: !_busy,
                ),
                SizedBox(height: t.space3),
                EditorField(
                  label: l10n.bookEditorDescriptionLabel,
                  controller: _description,
                  onChanged: (_) {},
                  multiline: true,
                  enabled: !_busy,
                ),
                SizedBox(height: t.space4),
                _Heading(l10n.bookEditorSharedTitle),
                Text(
                  l10n.bookEditorSharedHelp,
                  style: t.caption.copyWith(color: t.inkMuted),
                ),
                if (_usersError case final error?)
                  FailureView(error: error, onRetry: _loadUsers)
                else if (_users == null)
                  Padding(
                    padding: EdgeInsets.all(t.space3),
                    child: const LoadingIndicator(),
                  )
                else if (_candidates().isEmpty)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: t.space2),
                    child: Text(
                      l10n.bookEditorSharedEmpty,
                      style: t.body.copyWith(color: t.inkMuted),
                    ),
                  )
                else
                  for (final user in _candidates())
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      activeColor: t.sage,
                      value: _shared.contains(user.id),
                      onChanged: _busy
                          ? null
                          : (value) => setState(
                              () => (value ?? false)
                                  ? _shared.add(user.id)
                                  : _shared.remove(user.id),
                            ),
                      title: Row(
                        spacing: t.space3,
                        children: [
                          UserAvatar(
                            userId: user.id,
                            name: user.name.isEmpty ? user.username : user.name,
                            size: t.space6,
                          ),
                          Expanded(
                            child: Text(
                              user.name.isEmpty ? user.username : user.name,
                              style: t.label.copyWith(color: t.ink),
                            ),
                          ),
                        ],
                      ),
                    ),
                SizedBox(height: t.space4),
                _Heading(l10n.bookEditorDynamicTitle),
                Text(
                  l10n.bookEditorDynamicHelp,
                  style: t.caption.copyWith(color: t.inkMuted),
                ),
                if (savedFilters.hasError && savedFilters.value == null)
                  FailureView(
                    error: savedFilters.error!,
                    onRetry: () => ref.invalidate(savedFiltersProvider),
                  )
                else if (savedFilters.value == null)
                  Padding(
                    padding: EdgeInsets.all(t.space3),
                    child: const LoadingIndicator(),
                  )
                else ...[
                  _SearchChoice(
                    label: l10n.bookEditorNoSearch,
                    selected: _savedSearch == null,
                    onTap: _busy
                        ? null
                        : () => setState(() => _savedSearch = null),
                  ),
                  for (final search in searches)
                    _SearchChoice(
                      label: search.name,
                      selected: _savedSearch?.id == search.id,
                      onTap: _busy
                          ? null
                          : () => setState(() => _savedSearch = search),
                    ),
                  if (searches.isEmpty)
                    Padding(
                      padding: EdgeInsets.only(top: t.space2),
                      child: Text(
                        l10n.bookEditorNoSearches,
                        style: t.caption.copyWith(color: t.inkMuted),
                      ),
                    ),
                ],
                SizedBox(height: t.space4),
                PillButton(
                  label: editing ? l10n.bookEditorSave : l10n.bookEditorCreate,
                  onPressed: canWrite ? () => unawaited(_save()) : null,
                ),
                if (editing)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: canWrite ? () => unawaited(_delete()) : null,
                      style: TextButton.styleFrom(
                        foregroundColor: t.danger,
                        minimumSize: Size(0, t.sizeTouch),
                        textStyle: t.label,
                      ),
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: Text(l10n.bookDelete),
                    ),
                  ),
                if (offline) ...[
                  SizedBox(height: t.space2),
                  Text(
                    l10n.offlineWriteDisabled,
                    style: t.caption.copyWith(color: t.inkMuted),
                  ),
                ],
                if (_error case final error?) ...[
                  SizedBox(height: t.space2),
                  Text(error, style: t.caption.copyWith(color: t.danger)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      header: true,
      child: Text(text, style: t.titleS.copyWith(color: t.ink)),
    );
  }
}

/// One choice of the saved search: a radio-style row.
class _SearchChoice extends StatelessWidget {
  const _SearchChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        enabled: onTap != null,
        onTap: onTap,
        leading: Icon(
          selected
              ? Icons.radio_button_checked_rounded
              : Icons.radio_button_unchecked_rounded,
          color: selected ? t.sage : t.inkMuted,
        ),
        title: Text(label, style: t.label.copyWith(color: t.ink)),
      ),
    );
  }
}
