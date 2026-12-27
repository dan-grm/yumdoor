import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/platform_providers.dart';
import '../../design/components/buttons.dart';
import '../../design/design.dart';
import '../../domain/models/recipe_book.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/layout.dart';
import '../common/loading_indicator.dart';
import '../common/offline_as_of.dart';
import '../common/offline_disabled.dart';
import 'book_card.dart';
import 'book_editor_screen.dart';
import 'book_providers.dart';

/// The recipe books of the user, their own and the ones shared with them
/// (mockup 13-kochbuecher), as the start screen's [BookCard]s in two columns.
///
/// "Neues Buch" opens
/// the book editor. Offline, the books as last loaded, read-only.
class BooksScreen extends ConsumerWidget {
  const BooksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final books = ref.watch(booksProvider);

    Future<void> refresh() async {
      ref.invalidate(booksProvider);
      ref.invalidate(bookCoversProvider);
      ref.invalidate(bookRecipeCountProvider);
      try {
        await ref.read(booksProvider.future);
      } on Object {
        // Shown by the screen.
      }
    }

    final columns = isWideLayout(context) ? 3 : 2;
    final slivers = switch (books) {
      // While reloading, the list stays.
      AsyncValue(:final value?) when value.books.isEmpty => [
        const SliverFillRemaining(hasScrollBody: false, child: _Empty()),
      ],
      AsyncValue(:final value?) => [
        SliverPadding(
          padding: EdgeInsets.only(top: t.space4),
          sliver: SliverList.builder(
            itemCount: (value.books.length / columns).ceil(),
            itemBuilder: (context, row) => _BookRow(
              books: value.books.skip(row * columns).take(columns).toList(),
              columns: columns,
            ),
          ),
        ),
      ],
      AsyncError(:final error) => [
        SliverFillRemaining(
          hasScrollBody: false,
          child: FailureView(
            error: error,
            onRetry: () {
              ref.invalidate(booksProvider);
              ref.invalidate(bookCoversProvider);
              ref.invalidate(bookRecipeCountProvider);
            },
          ),
        ),
      ],
      _ => [
        const SliverFillRemaining(
          hasScrollBody: false,
          child: LoadingIndicator(),
        ),
      ],
    };

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: refresh,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: t.sizeWide),
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      t.space5,
                      t.space3,
                      t.space5,
                      t.space6,
                    ),
                    sliver: SliverMainAxisGroup(
                      slivers: [
                        SliverToBoxAdapter(
                          child: _Header(
                            books: books.value?.books,
                            fromCache: books.value?.cachedAt != null,
                          ),
                        ),
                        // Also while reloading: the list is still the cached
                        // one.
                        if (books.value case RecipeBookList(:final cachedAt?))
                          SliverPadding(
                            padding: EdgeInsets.only(top: t.space2),
                            sliver: SliverToBoxAdapter(
                              child: OfflineAsOf(
                                cachedAt: cachedAt,
                                now: ref.watch(clockProvider)(),
                              ),
                            ),
                          ),
                        ...slivers,
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.books, required this.fromCache});

  final List<RecipeBook>? books;

  /// Whether [books] come from the offline cache, which is read-only.
  final bool fromCache;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final shared = books?.where((book) => !book.own).length ?? 0;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.navBooksTitle,
                  style: t.titleL.copyWith(color: t.ink),
                ),
              ),
              if (books case final books? when books.isNotEmpty)
                Text(
                  shared == 0
                      ? l10n.booksSummary(books.length)
                      : l10n.booksSummaryShared(books.length, shared),
                  style: t.label.copyWith(color: t.inkMuted),
                ),
            ],
          ),
        ),
        SizedBox(width: t.space3),
        OfflineDisabled(
          fromCache: fromCache,
          builder: (context, enabled) => PillButton(
            label: l10n.bookSheetNew,
            icon: Icons.add_rounded,
            compact: true,
            onPressed: enabled
                ? () => unawaited(showBookEditor(context))
                : null,
          ),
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
              l10n.booksEmptyTitle,
              style: t.titleS.copyWith(color: t.ink),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: t.space2),
            Text(
              l10n.booksEmptyHint,
              style: t.body.copyWith(color: t.inkMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// One row of the grid. Rows rather than a grid, so its cards are as tall as
/// their text needs at any text size, and only the rows in view are built.
class _BookRow extends StatelessWidget {
  const _BookRow({required this.books, required this.columns});

  final List<RecipeBook> books;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: EdgeInsets.only(bottom: t.space4),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: t.space3,
          children: [
            for (var i = 0; i < columns; i++)
              Expanded(
                child: i < books.length
                    ? BookCard(key: ValueKey(books[i].id), book: books[i])
                    : const SizedBox.shrink(),
              ),
          ],
        ),
      ),
    );
  }
}
