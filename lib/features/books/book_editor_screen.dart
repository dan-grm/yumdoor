import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_page.dart';
import '../../app/offline.dart';
import '../../app/platform_providers.dart';
import '../../app/repository_providers.dart';
import '../../core/failures.dart';
import '../../design/design.dart';
import '../../domain/models/recipe_book.dart';
import '../../domain/models/saved_filter.dart';
import '../../domain/models/user_ref.dart';
import '../../l10n/l10n.dart';
import '../../platform/unload_guard/unload_guard.dart';
import '../common/edit_header.dart';
import '../common/failure_view.dart';
import '../common/offline_disabled.dart';
import '../editor/editor_field.dart';
import '../search/search_providers.dart';
import 'book_editor_pages.dart';
import 'book_providers.dart';
import 'book_sheet.dart';

/// What the editor did with the book it was opened for.
enum BookEditOutcome { created, saved, deleted }

/// Opens the [BookEditorScreen]: for a new book, or for [book] (one of the
/// user's own). Completes with what was done, `null` if the user closed it
/// without. Says so in a snackbar.
Future<BookEditOutcome?> showBookEditor(
  BuildContext context, {
  RecipeBook? book,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final outcome = await pushAppPage<(BookEditOutcome, RecipeBook)>(
    context,
    (context) => BookEditorScreen(book: book),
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

/// Creates a book or edits one of the user's own: its name and description,
/// and, each on a page of its own, who it is shared with and the optional
/// saved search that makes it dynamic. An existing book can also be deleted
/// here, after a confirmation. Leaving with unsaved changes asks first.
///
/// Closes with `(outcome, book)`, the book as it was saved or, for a deleted
/// one, as it was. After a delete the caller leaves the book's screen and
/// then reloads the lists, so the screen doesn't flash "not found".
class BookEditorScreen extends ConsumerStatefulWidget {
  const BookEditorScreen({super.key, this.book});

  /// The book to edit; `null` creates one.
  final RecipeBook? book;

  @override
  ConsumerState<BookEditorScreen> createState() => _BookEditorScreenState();
}

class _BookEditorScreenState extends ConsumerState<BookEditorScreen> {
  late final _name = TextEditingController(text: widget.book?.name);
  late final _description = TextEditingController(
    text: widget.book?.description,
  );

  /// The users the book is shared with.
  late var _shared = widget.book?.sharedWith ?? const <UserRef>[];
  late SavedFilter? _savedSearch = widget.book?.savedSearch;

  var _showNameError = false;
  var _busy = false;
  String? _error;

  late final UnloadGuard _unloadGuard;

  @override
  void initState() {
    super.initState();
    _unloadGuard = ref.read(unloadGuardProvider);
  }

  @override
  void dispose() {
    _unloadGuard.active = false;
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  /// Whether there is something to lose.
  bool get _dirty {
    final book = widget.book;
    return _name.text.trim() != (book?.name ?? '') ||
        _description.text.trim() != (book?.description.trim() ?? '') ||
        _savedSearch?.id != book?.savedSearch?.id ||
        !setEquals(
          {for (final user in _shared) user.id},
          {for (final user in book?.sharedWith ?? const <UserRef>[]) user.id},
        );
  }

  void _change(VoidCallback change) {
    if (!mounted) return;
    setState(change);
    _unloadGuard.active = _dirty;
  }

  /// "Abbrechen" and Esc: like back, through the [PopScope].
  void _leave() => unawaited(Navigator.of(context).maybePop());

  void _saveIfOnline() {
    if (!ref.read(isOfflineProvider)) unawaited(_save());
  }

  Future<void> _confirmDiscard() async {
    final navigator = Navigator.of(context);
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) {
        final t = context.tokens;
        final l10n = context.l10n;
        return AlertDialog(
          title: Text(l10n.editorDiscardTitle),
          content: Text(l10n.bookEditorDiscardBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.editorDiscardKeepEditing),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: t.danger),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.editorDiscard),
            ),
          ],
        );
      },
    );
    if ((discard ?? false) && mounted) navigator.pop();
  }

  Future<void> _chooseUsers() => pushAppPage<void>(
    context,
    (_) => BookSharingPage(
      selected: _shared,
      onChanged: (users) => _change(() => _shared = users),
    ),
  );

  Future<void> _chooseSearch() async {
    final choice = await pushAppPage<BookSearchChoice>(
      context,
      (_) => BookSearchPage(
        selected: _savedSearch,
        original: widget.book?.savedSearch,
      ),
    );
    if (choice != null) _change(() => _savedSearch = choice.search);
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
    final sharedWith = _shared;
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
    final editing = widget.book != null;

    return PopScope(
      canPop: !_busy && !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy) unawaited(_confirmDiscard());
      },
      // As in the recipe editor: Ctrl/Cmd+S saves, Esc leaves.
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyS, control: true):
              _saveIfOnline,
          const SingleActivator(LogicalKeyboardKey.keyS, meta: true):
              _saveIfOnline,
          const SingleActivator(LogicalKeyboardKey.escape): _leave,
        },
        child: Focus(
          autofocus: editing,
          skipTraversal: true,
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
                      EditHeader(
                        title: editing
                            ? l10n.bookEditorEditTitle
                            : l10n.bookEditorNewTitle,
                        titleLines: 2,
                        saving: _busy,
                        onCancel: _busy ? null : _leave,
                        onSave: () => unawaited(_save()),
                      ),
                      if (_error case final error?)
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            t.space5,
                            t.space2,
                            t.space5,
                            0,
                          ),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              error,
                              style: t.caption.copyWith(color: t.danger),
                            ),
                          ),
                        ),
                      Expanded(
                        child: ListView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: EdgeInsets.fromLTRB(
                            t.space5,
                            t.space4,
                            t.space5,
                            t.space6 + MediaQuery.paddingOf(context).bottom,
                          ),
                          children: _fields(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _fields(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final editing = widget.book != null;
    return [
      EditorField(
        label: l10n.bookSheetNameLabel,
        controller: _name,
        onChanged: (_) => _change(() => _showNameError = false),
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
        onChanged: (_) => _change(() {}),
        multiline: true,
        enabled: !_busy,
      ),
      SizedBox(height: t.space4),
      _ValueRow(
        label: l10n.bookEditorSharedTitle,
        value: l10n.bookEditorSharedCount(_shared.length),
        onTap: _busy ? null : () => unawaited(_chooseUsers()),
      ),
      Divider(height: t.space1, color: t.line),
      _ValueRow(
        label: l10n.bookEditorDynamicTitle,
        value: _savedSearch?.name ?? l10n.bookEditorDynamicNone,
        onTap: _busy ? null : () => unawaited(_chooseSearch()),
      ),
      if (editing) ...[
        SizedBox(height: t.space5),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OfflineDisabled(
            builder: (context, enabled) => TextButton.icon(
              onPressed: enabled && !_busy ? () => unawaited(_delete()) : null,
              style: TextButton.styleFrom(
                foregroundColor: t.danger,
                minimumSize: Size(0, t.sizeTouch),
                textStyle: t.label,
              ),
              icon: const Icon(Icons.delete_outline_rounded),
              label: Text(l10n.bookDelete),
            ),
          ),
        ),
      ],
    ];
  }
}

/// A setting with its current [value], which opens a page to change it.
class _ValueRow extends StatelessWidget {
  const _ValueRow({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(t.radiusS),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: t.sizeButton),
            child: Row(
              spacing: t.space2,
              children: [
                Text(label, style: t.label.copyWith(color: t.ink)),
                Expanded(
                  child: Text(
                    value,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: t.body.copyWith(color: t.inkMuted),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: t.inkMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
