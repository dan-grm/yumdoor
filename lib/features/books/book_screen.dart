import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design/components/buttons.dart';
import '../../design/components/recipe_card.dart';
import '../../design/design.dart';
import '../../domain/models/recipe_book.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/markdown_text.dart';
import '../common/up_scope.dart';
import '../recipe/recipe_meta.dart';
import '../shell/app_shell.dart';
import 'book_providers.dart';

/// Where the book [id] is shown.
String bookLocation(int id) => '/books/$id';

/// One recipe book with its recipes: the ones added to it in the order they
/// were added, then, for a dynamic book, what its saved search finds. Cards
/// are the same as in search results; a tap opens the recipe.
class BookScreen extends ConsumerWidget {
  const BookScreen({super.key, required this.bookId});

  final int bookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final books = ref.watch(booksProvider);
    final book = books.value?.where((b) => b.id == bookId).firstOrNull;
    return UpScope(
      onUp: () => context.go(booksPath),
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: switch (books) {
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
            AsyncValue(value: _?) => _Recipes(book: book!),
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

class _Recipes extends ConsumerWidget {
  const _Recipes({required this.book});

  final RecipeBook book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final provider = bookRecipesProvider(book);
    final recipes = ref.watch(provider);

    Future<void> refresh() async {
      ref.invalidate(provider);
      ref.invalidate(bookRecipeCountProvider(book));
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
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: _BackButton(),
                    ),
                    SizedBox(height: t.space3),
                    _Header(book: book),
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
                      return Padding(
                        padding: EdgeInsets.only(bottom: t.space2),
                        child: RecipeCard(
                          title: recipe.name,
                          image: recipe.image,
                          meta: RecipeMetaLine(
                            time: recipe.workingTime + recipe.waitingTime,
                            rating: recipe.rating,
                            lastCooked: recipe.lastCooked,
                          ),
                          onTap: () =>
                              unawaited(context.push('/recipe/${recipe.id}')),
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
