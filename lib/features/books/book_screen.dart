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
import '../../design/design.dart';
import '../../domain/models/recipe_book.dart';
import '../../domain/models/recipe_summary.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/markdown_text.dart';
import '../common/offline_as_of.dart';
import '../common/offline_disabled.dart';
import '../common/up_scope.dart';
import '../recipe/recipe_meta.dart';
import '../shell/app_shell.dart';
import '../search/search_providers.dart';
import 'book_editor_sheet.dart';
import 'book_providers.dart';

/// Where the book [id] is shown.
String bookLocation(int id) => '/books/$id';

/// One recipe book with its recipes: the ones added to it in the order they
/// were added, then, for a dynamic book, what its saved search finds. Cards
/// are the same as in search results; a tap opens the recipe.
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
              book: book!,
              booksCachedAt: value.cachedAt,
            ),
            AsyncError(:final error) => _Frame(
              child: FailureView(
                error: error,
                onRetry: () => ref.invalidate(booksProvider),
              ),
            ),
            _ => const _Frame(
              child: Center(child: CircularProgressIndicator()),
            ),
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
      ..invalidate(recipeBooksProvider);
  }
}

class _Recipes extends ConsumerWidget {
  const _Recipes({required this.book, required this.booksCachedAt});

  final RecipeBook book;

  /// When the list of books [book] comes from was read, if it is shown from
  /// the offline cache.
  final DateTime? booksCachedAt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final provider = bookRecipesProvider(book);
    final recipes = ref.watch(provider);
    // The book or its recipes come from the offline cache: read-only, with
    // when the oldest part was loaded.
    final cachedAt = switch ((recipes.value?.cachedAt, booksCachedAt)) {
      (final a?, final b?) => a.isBefore(b) ? a : b,
      (final a, final b) => a ?? b,
    };
    final fromCache = cachedAt != null;
    // Offline, only stored recipes open; until they are known, all do. After
    // a mere timeout the server may answer, so all of them try.
    final stored = ref.watch(isOfflineProvider)
        ? ref.watch(storedRecipeIdsProvider).value
        : null;

    Future<void> refresh() async {
      ref.invalidate(provider);
      ref.invalidate(bookRecipeCountProvider(book));
      ref.invalidate(storedRecipeIdsProvider);
      try {
        await ref.read(provider.future);
      } on Object {
        // Shown by the screen.
      }
    }

    final state = recipes.value;
    final items = state?.items ?? const [];
    final footer = state != null && state.hasMore ? 1 : 0;
    return RefreshIndicator(
      onRefresh: refresh,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: t.sizeWide),
          child: CustomScrollView(
            // So a short list or an empty book can still be refreshed.
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  t.space5,
                  t.space3,
                  t.space5,
                  t.space2,
                ),
                sliver: SliverList.list(
                  children: [
                    Row(
                      children: [
                        const _BackButton(),
                        const Spacer(),
                        // Only the owner can edit a book
                        // (docs/TANDOOR_API.md#recipe-books).
                        if (book.own)
                          _EditButton(book: book, fromCache: fromCache),
                      ],
                    ),
                    SizedBox(height: t.space3),
                    _Header(book: book),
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
                  ],
                ),
              ),
              switch (recipes) {
                AsyncValue(value: final state?) when state.items.isEmpty =>
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: _Empty(),
                  ),
                AsyncValue(value: final state?) => SliverPadding(
                  padding: EdgeInsets.fromLTRB(t.space5, 0, t.space5, t.space6),
                  sliver: SliverList.builder(
                    itemCount: items.length + footer,
                    itemBuilder: (context, index) {
                      if (index == items.length) {
                        return _LoadMore(
                          // A new trigger for every page, so each loads the
                          // next one once.
                          key: ValueKey(items.length),
                          state: state,
                          onLoadMore: () =>
                              ref.read(provider.notifier).loadMore(),
                        );
                      }
                      final recipe = items[index];
                      final notStored =
                          stored != null && !stored.contains(recipe.id);
                      return Padding(
                        padding: EdgeInsets.only(bottom: t.space2),
                        child: RecipeCard(
                          title: recipe.name,
                          image: recipe.image,
                          meta: notStored
                              ? Text(context.l10n.bookRecipeNotStored)
                              : RecipeMetaLine(
                                  time: recipe.workingTime + recipe.waitingTime,
                                  rating: recipe.rating,
                                  lastCooked: recipe.lastCooked,
                                ),
                          onTap: notStored
                              ? () => _sayNotStored(context)
                              : () => unawaited(
                                  context.push('/recipe/${recipe.id}'),
                                ),
                          trailing: _RecipeMenu(
                            book: book,
                            recipe: recipe,
                            isEntry: state.entryIds.contains(recipe.id),
                            fromCache: fromCache,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                AsyncError(:final error) => SliverFillRemaining(
                  hasScrollBody: false,
                  child: FailureView(
                    error: error,
                    onRetry: () => ref.invalidate(provider),
                  ),
                ),
                _ => const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                ),
              },
            ],
          ),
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

/// Name, description, who it is from and, for a dynamic book, its saved
/// search.
class _Header extends ConsumerWidget {
  const _Header({required this.book});

  final RecipeBook book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final count = ref.watch(bookRecipeCountProvider(book)).value;
    final from = book.own
        ? [
            l10n.bookOwn,
            if (book.sharedWith.isNotEmpty)
              l10n.bookSharedWith(
                book.sharedWith.map((user) => user.name).join(', '),
              ),
          ].join(' · ')
        : l10n.bookSharedBy(book.owner.name);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(book.name, style: t.titleL.copyWith(color: t.ink)),
        ),
        if (book.description.trim().isNotEmpty) ...[
          SizedBox(height: t.space2),
          MarkdownText(book.description, style: t.body.copyWith(color: t.ink)),
        ],
        SizedBox(height: t.space2),
        Text(from, style: t.label.copyWith(color: t.inkMuted)),
        if (book.savedSearch case final search?)
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: t.space4, color: t.sage),
              SizedBox(width: t.space1),
              Expanded(
                child: Text(
                  l10n.bookDynamicSearch(search.name),
                  style: t.label.copyWith(color: t.inkMuted),
                ),
              ),
            ],
          ),
        if (count != null)
          Text(
            l10n.bookRecipeCount(count),
            style: t.label.copyWith(color: t.ink),
          ),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return Center(
      child: Padding(
        padding: EdgeInsets.all(t.space5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.menu_book_outlined, size: t.space8, color: t.inkMuted),
            SizedBox(height: t.space3),
            Text(
              l10n.bookEmptyTitle,
              style: t.titleS.copyWith(color: t.ink),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: t.space2),
            Text(
              l10n.bookEmptyHint,
              style: t.body.copyWith(color: t.inkMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// The end of the loaded recipes: loads the next page as soon as it is
/// built, or offers to retry when that failed.
class _LoadMore extends StatefulWidget {
  const _LoadMore({super.key, required this.state, required this.onLoadMore});

  final BookRecipesState state;
  final VoidCallback onLoadMore;

  @override
  State<_LoadMore> createState() => _LoadMoreState();
}

class _LoadMoreState extends State<_LoadMore> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onLoadMore();
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: t.space4),
      child: widget.state.loadMoreError == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Text(
                  l10n.searchLoadMoreFailed,
                  textAlign: TextAlign.center,
                  style: t.body.copyWith(color: t.ink),
                ),
                SizedBox(height: t.space2),
                PillButton(
                  label: l10n.retry,
                  onPressed: widget.onLoadMore,
                  kind: PillButtonKind.secondary,
                  compact: true,
                ),
              ],
            ),
    );
  }
}

/// How long the snackbar with the undo stays, and how long an error does.
const bookSnackBarDuration = Duration(seconds: 4);
const bookFailureSnackBarDuration = Duration(seconds: 8);

enum _RecipeAction { remove }

/// The menu of a recipe in a book: remove it, with undo. Disabled, with the
/// reason as the only entry, where the user can't: the recipe is only in the
/// book through its saved search, or the book is shared with them (only the
/// owner removes recipes, docs/TANDOOR_API.md#recipe-books).
class _RecipeMenu extends ConsumerWidget {
  const _RecipeMenu({
    required this.book,
    required this.recipe,
    required this.isEntry,
    required this.fromCache,
  });

  final RecipeBook book;
  final RecipeSummary recipe;
  final bool isEntry;

  /// Whether the book is shown from the offline cache, which is read-only.
  final bool fromCache;

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(bookRepositoryProvider);
    final container = ProviderScope.containerOf(context, listen: false);
    void reload() => container
      ..invalidate(bookRecipesProvider)
      ..invalidate(bookCoversProvider)
      ..invalidate(bookRecipeCountProvider);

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
      await repository.remove(book.id, recipe.id);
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
            await repository.add(book.id, recipe.id);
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
    final reason = !book.own
        ? l10n.bookRemoveOwnerOnly(book.owner.name)
        : !isEntry
        ? l10n.bookRemoveDynamicOnly
        : null;
    return OfflineDisabled(
      fromCache: fromCache,
      builder: (context, enabled) => PopupMenuButton<_RecipeAction>(
        enabled: enabled,
        tooltip: l10n.bookRecipeMenu(recipe.name),
        icon: const Icon(Icons.more_vert_rounded),
        iconColor: t.inkMuted,
        color: t.surface,
        onSelected: (_) => unawaited(_remove(context, ref)),
        itemBuilder: (context) => [
          if (reason != null)
            PopupMenuItem<_RecipeAction>(
              enabled: false,
              child: Text(reason, style: t.body.copyWith(color: t.inkMuted)),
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
