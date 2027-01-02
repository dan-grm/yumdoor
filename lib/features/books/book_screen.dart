import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/offline.dart';
import '../../app/platform_providers.dart';
import '../../app/repository_providers.dart';
import '../../core/failures.dart';
import '../../design/components/buttons.dart';
import '../../design/components/recipe_card.dart';
import '../../design/components/search_field.dart';
import '../../design/design.dart';
import '../../domain/models/recipe_book.dart';
import '../../domain/models/recipe_query.dart';
import '../../domain/models/recipe_summary.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/load_more.dart';
import '../common/loading_indicator.dart';
import '../common/offline_as_of.dart';
import '../common/offline_disabled.dart';
import '../common/up_scope.dart';
import '../recipe/recipe_meta.dart';
import '../shell/app_shell.dart';
import '../search/history_filters.dart';
import '../search/ingredient_filters.dart';
import '../search/match_label.dart';
import '../search/search_providers.dart';
import 'book_add_sheet.dart';
import 'book_editor_screen.dart';
import 'book_providers.dart';

/// Where the book [id] is shown.
String bookLocation(int id) => '/books/$id';

/// One recipe book with its recipes: the ones added to it in the order they
/// were added, then, for a dynamic book, what its saved search finds. Cards
/// are the same as in search results; a tap opens the recipe.
///
/// The field and the chips below the name search in the book like the search
/// does everywhere; "+" adds recipes to it.
///
/// Offline, the book as last loaded, read-only; recipes that aren't stored
/// for offline use say so instead of opening.
class BookScreen extends ConsumerWidget {
  const BookScreen({super.key, required this.bookId});

  final int bookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final books = ref.watch(booksProvider);
    final book = books.value?.books.where((b) => b.id == bookId).firstOrNull;
    return UpScope(
      onUp: () => context.go(booksPath),
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: switch (books) {
            // Not in the books as last loaded: it may be new.
            AsyncValue(:final value?)
                when book == null && value.cachedAt != null =>
              _Frame(
                child: FailureView(
                  error: const OfflineFailure(),
                  onRetry: () => ref.invalidate(booksProvider),
                ),
              ),
            AsyncValue(value: _?) when book == null => _Frame(
              child: Center(
                child: Text(
                  l10n.bookNotFound,
                  style: context.tokens.body.copyWith(
                    color: context.tokens.inkMuted,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            AsyncValue(:final value?) => _Recipes(
              key: ValueKey(bookId),
              book: book!,
              booksCachedAt: value.cachedAt,
            ),
            AsyncError(:final error) => _Frame(
              child: FailureView(
                error: error,
                onRetry: () => ref.invalidate(booksProvider),
              ),
            ),
            _ => const _Frame(child: LoadingIndicator()),
          },
        ),
      ),
    );
  }
}

/// The back button above [child], which fills the rest of the screen.
class _Frame extends StatelessWidget {
  const _Frame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: t.sizeWide),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(t.space5, t.space3, t.space5, 0),
              child: const Align(
                alignment: Alignment.centerLeft,
                child: _BackButton(),
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) => RoundIconButton(
    icon: Icons.arrow_back_rounded,
    label: context.l10n.back,
    onPressed: () => context.canPop() ? context.pop() : context.go(booksPath),
  );
}

class _EditButton extends StatelessWidget {
  const _EditButton({required this.book, required this.fromCache});

  final RecipeBook book;
  final bool fromCache;

  @override
  Widget build(BuildContext context) => OfflineDisabled(
    fromCache: fromCache,
    builder: (context, enabled) => RoundIconButton(
      icon: Icons.edit_outlined,
      label: context.l10n.bookEdit,
      onPressed: enabled ? () => unawaited(_edit(context)) : null,
    ),
  );

  Future<void> _edit(BuildContext context) async {
    final router = GoRouter.of(context);
    final container = ProviderScope.containerOf(context, listen: false);
    final outcome = await showBookEditor(context, book: book);
    if (outcome != BookEditOutcome.deleted) return;
    // Leave first: the screen of a deleted book can't load it any more.
    router.go(booksPath);
    container
      ..invalidate(booksProvider)
      ..invalidate(booksOfRecipeProvider)
      ..invalidate(recipeBooksProvider);
  }
}

class _Recipes extends ConsumerStatefulWidget {
  const _Recipes({super.key, required this.book, required this.booksCachedAt});

  final RecipeBook book;

  /// When the list of books [book] comes from was read, if it is shown from
  /// the offline cache.
  final DateTime? booksCachedAt;

  @override
  ConsumerState<_Recipes> createState() => _RecipesState();
}

class _RecipesState extends ConsumerState<_Recipes> {
  final _text = TextEditingController();
  Timer? _debounce;

  /// The search in the book, without the book itself; empty shows all.
  var _query = const RecipeQuery();

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    super.dispose();
  }

  /// Searches for [query] with the text as typed.
  void _show(RecipeQuery query) {
    if (!mounted) return;
    _debounce?.cancel();
    setState(() => _query = query.copyWith(text: _text.text.trim()));
  }

  void _reset() {
    _text.clear();
    _show(const RecipeQuery());
  }

  Future<void> _addFilter(FilterKind kind) async {
    final add = await pickIngredientFilter(context, kind, _query);
    if (add != null && mounted) _show(add(_query));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final book = widget.book;
    final provider = bookRecipesProvider(book);
    final recipes = ref.watch(provider);
    final search = _query.isEmpty
        ? null
        : searchResultsProvider(_query.copyWith(bookIds: {book.id}));
    // The book or its recipes come from the offline cache: read-only, with
    // when the oldest part was loaded.
    final cachedAt = switch ((recipes.value?.cachedAt, widget.booksCachedAt)) {
      (final a?, final b?) => a.isBefore(b) ? a : b,
      (final a, final b) => a ?? b,
    };
    final fromCache = cachedAt != null;
    final count = ref.watch(bookRecipeCountProvider(book)).value;

    Future<void> refresh() async {
      ref.invalidate(provider);
      ref.invalidate(bookRecipeCountProvider(book));
      ref.invalidate(storedRecipeIdsProvider);
      if (search != null) {
        ref.invalidate(search);
        ref.invalidate(bookEntryIdsProvider(book.id));
      }
      try {
        await ref.read(provider.future);
        if (search != null) await ref.read(search.future);
      } on Object {
        // Shown by the screen.
      }
    }

    return RefreshIndicator(
      onRefresh: refresh,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: t.sizeWide),
          child: CustomScrollView(
            // So a short list or an empty book can still be refreshed.
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(t.space5, t.space3, t.space5, 0),
                sliver: SliverList.list(
                  children: [
                    Row(
                      spacing: t.space2,
                      children: [
                        const _BackButton(),
                        const Spacer(),
                        // Only the owner changes a book, and its recipes
                        // unless it is open
                        // (docs/TANDOOR_API.md#open-books).
                        if (book.canAdd)
                          OfflineDisabled(
                            fromCache: fromCache,
                            builder: (context, enabled) => RoundIconButton(
                              icon: Icons.add_rounded,
                              label: l10n.bookAddRecipe,
                              onPressed: enabled
                                  ? () => unawaited(
                                      showBookAddSheet(context, book),
                                    )
                                  : null,
                            ),
                          ),
                        if (book.own)
                          _EditButton(book: book, fromCache: fromCache),
                      ],
                    ),
                    SizedBox(height: t.space3),
                    Semantics(
                      header: true,
                      child: Text(
                        book.name,
                        style: t.titleL.copyWith(color: t.ink),
                      ),
                    ),
                    if (count != null)
                      Text(
                        l10n.bookRecipeCount(count),
                        style: t.label.copyWith(color: t.inkMuted),
                      ),
                    // Also while reloading: what is shown is still the
                    // cached book.
                    if (cachedAt != null) ...[
                      SizedBox(height: t.space2),
                      OfflineAsOf(
                        cachedAt: cachedAt,
                        now: ref.watch(clockProvider)(),
                      ),
                    ],
                    SizedBox(height: t.space3),
                    SearchField(
                      // Keeps its focus when a line above comes or goes.
                      key: const ValueKey('search'),
                      controller: _text,
                      label: l10n.bookSearchLabel,
                      hint: l10n.bookSearchHint,
                      clearLabel: l10n.searchClear,
                      onChanged: (_) {
                        _debounce?.cancel();
                        _debounce = Timer(searchDebounce, () => _show(_query));
                      },
                      onSubmitted: (_) => _show(_query),
                    ),
                    SizedBox(height: t.space1),
                  ],
                ),
              ),
              SliverToBoxAdapter(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: t.space5),
                  child: Row(
                    spacing: t.space2,
                    children: [
                      quickFilterChip(context, query: _query, onChange: _show),
                      ...selectedFirst([
                        ...ingredientFilterChips(
                          context,
                          query: _query,
                          onAdd: _addFilter,
                          onChange: _show,
                        ),
                        ratingFilterChip(
                          context,
                          query: _query,
                          onChange: _show,
                        ),
                      ]),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(child: SizedBox(height: t.space2)),
              if (search == null)
                ..._all(recipes, provider, fromCache)
              else
                ..._found(search, fromCache),
            ],
          ),
        ),
      ),
    );
  }

  /// All recipes of the book.
  List<Widget> _all(
    AsyncValue<BookRecipesState> recipes,
    BookRecipesProvider provider,
    bool fromCache,
  ) => [
    switch (recipes) {
      AsyncValue(value: final state?) when state.items.isEmpty =>
        SliverFillRemaining(
          hasScrollBody: false,
          child: _Empty(book: widget.book, fromCache: fromCache),
        ),
      AsyncValue(value: final state?) => _cards(
        count: state.items.length,
        more: state.hasMore
            ? LoadMore(
                key: ValueKey(state.items.length),
                failed: state.loadMoreError != null,
                onLoadMore: () => ref.read(provider.notifier).loadMore(),
              )
            : null,
        card: (index) => _Card(
          book: widget.book,
          recipe: state.items[index],
          isEntry: state.entryIds.contains(state.items[index].id),
          fromCache: fromCache,
        ),
      ),
      AsyncError(:final error) => _failure(
        error,
        () => ref.invalidate(provider),
      ),
      _ => _loading,
    },
  ];

  /// The recipes of the book that match the search, with their number and a
  /// way back to all.
  List<Widget> _found(SearchResultsProvider provider, bool fromCache) {
    final t = context.tokens;
    final l10n = context.l10n;
    final results = ref.watch(provider);
    // Also while the same search runs again, so the list stays where it is.
    final found = results.value;
    if (found != null && found.items.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: _Empty(
            book: widget.book,
            fromCache: fromCache,
            onReset: _reset,
            onRemoveQuick: _query.quick
                ? () => _show(_query.copyWith(quick: false))
                : null,
            // The offline cache can't be searched by book.
            offline: found.fromCache,
          ),
        ),
      ];
    }
    // What was added can be removed by the owner, and what others added to an
    // open book by everyone; all of a plain book was added.
    final entries = widget.book.canAdd && widget.book.isDynamic
        ? ref.watch(bookEntryIdsProvider(widget.book.id))
        : null;
    final foods = [
      for (final id in _query.foodIds) ?ref.watch(foodProvider(id)).value,
    ];
    return [
      SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: t.space5),
        sliver: SliverToBoxAdapter(
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    found == null ? '' : l10n.bookSearchCount(found.totalCount),
                    style: t.label.copyWith(color: t.ink),
                  ),
                ),
              ),
              TextButton(
                onPressed: _reset,
                style: TextButton.styleFrom(
                  foregroundColor: t.sage,
                  textStyle: t.label,
                ),
                child: Text(l10n.bookSearchReset),
              ),
            ],
          ),
        ),
      ),
      if (found != null)
        _cards(
          count: found.items.length,
          more: found.hasMore
              ? LoadMore(
                  key: ValueKey(found.items.length),
                  failed: found.loadMoreError != null,
                  onLoadMore: () => ref.read(provider.notifier).loadMore(),
                )
              : null,
          card: (index) {
            final match = found.items[index];
            return _Card(
              book: widget.book,
              recipe: match.recipe,
              match: matchLabel(l10n, match, foods),
              isEntry: entries == null
                  ? true
                  : entries.value?.contains(match.recipe.id),
              onRetryEntry:
                  entries != null && entries.hasError && !entries.isLoading
                  ? () => ref.invalidate(bookEntryIdsProvider(widget.book.id))
                  : null,
              fromCache: fromCache,
            );
          },
        )
      else if (results.hasError && !results.isLoading)
        _failure(results.error!, () => ref.invalidate(provider))
      else
        _loading,
    ];
  }

  Widget _cards({
    required int count,
    required Widget? more,
    required Widget Function(int index) card,
  }) {
    final t = context.tokens;
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(t.space5, 0, t.space5, t.space6),
      sliver: SliverList.builder(
        itemCount: count + (more == null ? 0 : 1),
        itemBuilder: (context, index) => index == count
            ? more
            : Padding(
                padding: EdgeInsets.only(bottom: t.space2),
                child: card(index),
              ),
      ),
    );
  }

  Widget _failure(Object error, VoidCallback onRetry) => SliverFillRemaining(
    hasScrollBody: false,
    child: FailureView(error: error, onRetry: onRetry),
  );

  static const _loading = SliverFillRemaining(
    hasScrollBody: false,
    child: LoadingIndicator(),
  );
}

/// A recipe of the book, with the menu to remove it.
class _Card extends ConsumerWidget {
  const _Card({
    required this.book,
    required this.recipe,
    required this.isEntry,
    required this.fromCache,
    this.onRetryEntry,
    this.match,
  });

  final RecipeBook book;
  final RecipeSummary recipe;

  /// See [_RecipeMenu.isEntry].
  final bool? isEntry;
  final VoidCallback? onRetryEntry;
  final bool fromCache;

  /// Why the recipe matches the search in the book.
  final String? match;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Offline, only stored recipes open; until they are known, all do. After
    // a mere timeout the server may answer, so all of them try.
    final stored = ref.watch(isOfflineProvider)
        ? ref.watch(storedRecipeIdsProvider).value
        : null;
    final notStored = stored != null && !stored.contains(recipe.id);
    return RecipeCard(
      title: recipe.name,
      image: recipe.image,
      match: match,
      meta: notStored
          ? Text(context.l10n.bookRecipeNotStored)
          : RecipeMetaLine(
              time: recipe.workingTime + recipe.waitingTime,
              rating: recipe.rating,
              lastCooked: recipe.lastCooked,
            ),
      onTap: notStored
          ? () => _sayNotStored(context)
          : () => unawaited(context.push('/recipe/${recipe.id}')),
      trailing: _RecipeMenu(
        book: book,
        recipe: recipe,
        isEntry: isEntry,
        onRetryEntry: onRetryEntry,
        fromCache: fromCache,
      ),
    );
  }
}

/// A book without recipes or, with [onReset], without any that match the
/// search.
class _Empty extends StatelessWidget {
  const _Empty({
    required this.book,
    required this.fromCache,
    this.onReset,
    this.onRemoveQuick,
    this.offline = false,
  });

  final RecipeBook book;
  final bool fromCache;
  final VoidCallback? onReset;

  /// Set when only quick recipes were searched: takes that filter away.
  final VoidCallback? onRemoveQuick;

  /// Whether nothing matches because the server can't be reached.
  final bool offline;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final onReset = this.onReset;
    return Center(
      child: Padding(
        padding: EdgeInsets.all(t.space5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              onReset == null
                  ? Icons.menu_book_outlined
                  : Icons.search_off_rounded,
              size: t.space8,
              color: t.inkMuted,
            ),
            SizedBox(height: t.space3),
            Text(
              onReset == null
                  ? l10n.bookEmptyTitle
                  : offline
                  ? l10n.searchOfflineEmpty
                  : onRemoveQuick != null
                  ? l10n.searchQuickEmpty
                  : l10n.bookSearchEmpty,
              style: t.titleS.copyWith(color: t.ink),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: t.space2),
            Text(
              onReset == null
                  ? l10n.bookEmptyHint
                  : offline
                  ? l10n.searchOfflineBookNote
                  : onRemoveQuick != null
                  ? l10n.searchQuickEmptyHint
                  : l10n.searchEmptyHint,
              style: t.body.copyWith(color: t.inkMuted),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: t.space4),
            if (onRemoveQuick case final onRemoveQuick?) ...[
              PillButton(
                label: l10n.searchQuickRemove,
                onPressed: onRemoveQuick,
                compact: true,
              ),
              SizedBox(height: t.space2),
            ] else if (onReset != null) ...[
              PillButton(
                label: l10n.bookSearchReset,
                onPressed: onReset,
                compact: true,
              ),
              SizedBox(height: t.space2),
            ],
            if (book.canAdd)
              OfflineDisabled(
                fromCache: fromCache,
                builder: (context, enabled) => PillButton(
                  label: l10n.bookAddRecipe,
                  onPressed: enabled
                      ? () => unawaited(showBookAddSheet(context, book))
                      : null,
                  kind: PillButtonKind.secondary,
                  compact: true,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Says that a recipe of a book shown offline isn't stored, so it can't be
/// opened.
void _sayNotStored(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(context.l10n.bookRecipeNotStoredHint),
        persist: false,
        duration: bookFailureSnackBarDuration,
      ),
    );
}

/// How long the snackbar with the undo stays, and how long an error does.
const bookSnackBarDuration = Duration(seconds: 4);
const bookFailureSnackBarDuration = Duration(seconds: 8);

enum _RecipeAction { remove, retry }

/// The menu of a recipe in a book: remove it, with undo. Disabled, with the
/// reason as the only entry, where the user can't: the recipe is only in the
/// book through its saved search, or the book is someone else's and not open,
/// or the owner added the recipe before it was
/// (docs/TANDOOR_API.md#open-books).
class _RecipeMenu extends ConsumerWidget {
  const _RecipeMenu({
    required this.book,
    required this.recipe,
    required this.isEntry,
    required this.fromCache,
    this.onRetryEntry,
  });

  final RecipeBook book;
  final RecipeSummary recipe;

  /// Whether the recipe was added to the book; `null` while that isn't known.
  final bool? isEntry;

  /// Finds out [isEntry] again; set when that failed.
  final VoidCallback? onRetryEntry;

  /// Whether the book is shown from the offline cache, which is read-only.
  final bool fromCache;

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(bookRepositoryProvider);
    final container = ProviderScope.containerOf(context, listen: false);
    void reload() => bookContentsChanged(container);

    void say(String Function(BuildContext) text, {SnackBarAction? action}) {
      if (!messenger.mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(text(messenger.context)),
            persist: false,
            duration: action == null
                ? bookFailureSnackBarDuration
                : bookSnackBarDuration,
            action: action,
          ),
        );
    }

    String failed(BuildContext context, Failure failure) =>
        context.l10n.bookChangeFailed(failureMessage(context, failure));

    try {
      await repository.remove(book, recipe.id);
    } on Failure catch (failure) {
      say((context) => failed(context, failure));
      return;
    }
    reload();
    say(
      (context) => context.l10n.bookRecipeRemoved(recipe.name),
      action: SnackBarAction(
        label: messenger.context.l10n.bookUndo,
        onPressed: () async {
          try {
            await repository.add(book, recipe.id);
          } on Failure catch (failure) {
            say((context) => failed(context, failure));
            return;
          }
          reload();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final reason = !book.canAdd
        ? l10n.bookRemoveOwnerOnly(book.owner.name)
        : !book.own && isEntry == true
        ? l10n.bookRemoveAddedByOwner(book.owner.name)
        : !book.isOpen && isEntry == false
        ? l10n.bookRemoveDynamicOnly
        : null;
    return OfflineDisabled(
      fromCache: fromCache,
      builder: (context, enabled) => PopupMenuButton<_RecipeAction>(
        enabled:
            enabled &&
            (!book.canAdd || isEntry != null || onRetryEntry != null),
        tooltip: l10n.bookRecipeMenu(recipe.name),
        icon: const Icon(Icons.more_vert_rounded),
        iconColor: t.inkMuted,
        color: t.surface,
        onSelected: (action) => switch (action) {
          _RecipeAction.remove => unawaited(_remove(context, ref)),
          _RecipeAction.retry => onRetryEntry?.call(),
        },
        itemBuilder: (context) => [
          if (reason != null)
            PopupMenuItem<_RecipeAction>(
              enabled: false,
              child: Text(reason, style: t.body.copyWith(color: t.inkMuted)),
            )
          else if (isEntry == null)
            PopupMenuItem<_RecipeAction>(
              value: _RecipeAction.retry,
              child: Text(l10n.retry, style: t.body.copyWith(color: t.ink)),
            )
          else
            PopupMenuItem<_RecipeAction>(
              enabled: enabled,
              value: _RecipeAction.remove,
              child: Text(
                enabled ? l10n.bookRemoveRecipe : l10n.offlineWriteDisabled,
                style: t.body.copyWith(color: enabled ? t.danger : t.inkMuted),
              ),
            ),
        ],
      ),
    );
  }
}
