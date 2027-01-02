import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/offline.dart';
import '../../app/repository_providers.dart';
import '../../core/failures.dart';
import '../../design/components/buttons.dart';
import '../../design/design.dart';
import '../../domain/models/recipe_book.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/loading_indicator.dart';
import '../editor/editor_field.dart';
import '../planner/plan_sheet.dart';
import 'book_providers.dart';

/// The longest name Tandoor stores for a book.
const maxBookNameLength = 128;

/// Opens the [BookSheet] for the recipe [recipeId]. Completes when it is
/// closed.
Future<void> showBookSheet(
  BuildContext context, {
  required int recipeId,
  required String recipeName,
}) {
  final messenger = ScaffoldMessenger.of(context);
  return showPlannerSheet<void>(
    context,
    (context) => BookSheet(
      recipeId: recipeId,
      recipeName: recipeName,
      onCreated: (book) {
        if (!messenger.mounted) return;
        messenger.showSnackBar(
          SnackBar(
            content: Text(messenger.context.l10n.bookSheetCreated(book.name)),
          ),
        );
      },
    ),
  );
}

/// The books of the user with a check for those that hold the recipe;
/// toggling a check adds or removes the recipe right away. "Neues Buch"
/// creates a book and adds the recipe to it in one step.
///
/// Only the owner of a book changes its recipes, unless it is open
/// (docs/TANDOOR_API.md#open-books); the other books of others are disabled
/// and say why.
class BookSheet extends ConsumerStatefulWidget {
  const BookSheet({
    super.key,
    required this.recipeId,
    required this.recipeName,
    this.onCreated,
  });

  final int recipeId;
  final String recipeName;

  /// Called with the book once it is created and holds the recipe.
  final ValueChanged<RecipeBook>? onCreated;

  @override
  ConsumerState<BookSheet> createState() => _BookSheetState();
}

class _BookSheetState extends ConsumerState<BookSheet> {
  /// The ids of the books that hold the recipe; `null` until loaded.
  Set<int>? _containing;

  /// Whether [_containing] comes from the offline cache.
  var _stale = false;
  Object? _loadError;

  /// Books being changed right now.
  final _busy = <int>{};
  String? _error;

  var _creating = false;
  var _saving = false;
  final _name = TextEditingController();

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final books = await ref
          .read(bookRepositoryProvider)
          .booksContaining(widget.recipeId);
      if (!mounted) return;
      setState(() {
        _containing = {for (final book in books.books) book.id};
        _stale = books.cachedAt != null;
      });
    } on Failure catch (failure) {
      if (mounted) setState(() => _loadError = failure);
    }
  }

  void _failed(Failure failure) {
    if (!mounted) return;
    setState(
      () => _error = context.l10n.bookChangeFailed(
        failureMessage(context, failure),
      ),
    );
  }

  Future<void> _toggle(RecipeBook book, bool add) async {
    final repository = ref.read(bookRepositoryProvider);
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() {
      _busy.add(book.id);
      _error = null;
    });
    try {
      if (add) {
        await repository.add(book, widget.recipeId);
      } else {
        await repository.remove(book, widget.recipeId);
      }
      bookContentsChanged(container);
      if (mounted) {
        setState(
          () => add ? _containing?.add(book.id) : _containing?.remove(book.id),
        );
      }
    } on UnauthorizedFailure catch (failure) {
      // Added by the owner before the book was open.
      if (add || book.own) {
        _failed(failure);
      } else if (mounted) {
        setState(
          () => _error = context.l10n.bookRemoveAddedByOwner(book.owner.name),
        );
      }
    } on Failure catch (failure) {
      _failed(failure);
    }
    if (mounted) setState(() => _busy.remove(book.id));
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    if (name.isEmpty || _saving) return;
    final repository = ref.read(bookRepositoryProvider);
    final container = ProviderScope.containerOf(context, listen: false);
    final navigator = Navigator.of(context);
    final onCreated = widget.onCreated;
    setState(() {
      _saving = true;
      _error = null;
    });
    RecipeBook? book;
    try {
      book = await repository.create(name: name);
      await repository.add(book, widget.recipeId);
    } on Failure catch (failure) {
      // A book created but without the recipe still shows up in the list;
      // the user can tick it.
      if (book != null) container.invalidate(booksProvider);
      if (!mounted) return;
      _failed(failure);
      if (book != null) {
        _name.clear();
        _creating = false;
        unawaited(_load());
      }
      setState(() => _saving = false);
      return;
    }
    container.invalidate(booksProvider);
    bookContentsChanged(container);
    onCreated?.call(book);
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final loaded = ref.watch(booksProvider);
    // Books from the offline cache are read-only, also after a timeout.
    final offline =
        ref.watch(isOfflineProvider) ||
        loaded.value?.cachedAt != null ||
        _stale;
    final books = loaded.whenData((list) => list.books);
    final containing = _containing;

    final Widget list;
    if (_loadError case final error?) {
      list = FailureView(error: error, onRetry: _load);
    } else if (books.hasError && books.value == null) {
      list = FailureView(
        error: books.error!,
        onRetry: () => ref.invalidate(booksProvider),
      );
    } else if (containing == null || books.value == null) {
      list = Padding(
        padding: EdgeInsets.all(t.space5),
        child: const LoadingIndicator(),
      );
    } else if (books.value!.isEmpty) {
      list = Padding(
        padding: EdgeInsets.symmetric(vertical: t.space3),
        child: Text(
          l10n.bookSheetEmpty,
          style: t.body.copyWith(color: t.inkMuted),
        ),
      );
    } else {
      list = Column(
        children: [
          for (final book in books.value!)
            _BookTile(
              book: book,
              checked: containing.contains(book.id),
              busy: _busy.contains(book.id),
              offline: offline,
              onChanged: (value) => unawaited(_toggle(book, value)),
            ),
        ],
      );
    }

    return PopScope(
      canPop: !_saving,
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
                    l10n.bookSheetTitle,
                    style: t.titleM.copyWith(color: t.ink),
                  ),
                ),
                Text(
                  widget.recipeName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.body.copyWith(color: t.inkMuted),
                ),
                SizedBox(height: t.space2),
                list,
                Divider(height: 1, thickness: 1, color: t.line),
                if (!_creating)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.add_rounded, color: t.sage),
                    title: Text(
                      l10n.bookSheetNew,
                      style: t.label.copyWith(color: t.ink),
                    ),
                    enabled: !offline,
                    onTap: offline
                        ? null
                        : () => setState(() => _creating = true),
                  )
                else ...[
                  SizedBox(height: t.space3),
                  EditorField(
                    label: l10n.bookSheetNameLabel,
                    controller: _name,
                    onChanged: (_) => setState(() {}),
                    maxLength: maxBookNameLength,
                    autofocus: true,
                    enabled: !_saving,
                  ),
                  SizedBox(height: t.space3),
                  PillButton(
                    label: l10n.bookSheetCreate,
                    onPressed: offline || _saving || _name.text.trim().isEmpty
                        ? null
                        : () => unawaited(_create()),
                  ),
                ],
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

class _BookTile extends StatelessWidget {
  const _BookTile({
    required this.book,
    required this.checked,
    required this.busy,
    required this.offline,
    required this.onChanged,
  });

  final RecipeBook book;
  final bool checked;
  final bool busy;
  final bool offline;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final enabled = !offline && !busy && book.canAdd;
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      activeColor: t.sage,
      value: checked,
      onChanged: enabled ? (value) => onChanged(value ?? false) : null,
      title: Text(
        book.name,
        style: t.label.copyWith(color: book.canAdd ? t.ink : t.inkMuted),
      ),
      subtitle: !book.own
          ? Text(
              book.canAdd
                  ? l10n.recipeBooksOwner(book.owner.name)
                  : l10n.bookSheetOwnerOnly(book.owner.name),
              style: t.caption.copyWith(color: t.inkMuted),
            )
          : null,
      secondary: busy
          ? SizedBox.square(
              dimension: t.space5,
              child: const CircularProgressIndicator(strokeWidth: 2),
            )
          : null,
    );
  }
}
