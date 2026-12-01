import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/platform_providers.dart';
import '../../design/components/buttons.dart';
import '../../design/design.dart';
import '../../domain/models/recipe_book.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/layout.dart';
import '../common/offline_as_of.dart';
import '../common/offline_disabled.dart';
import 'book_editor_sheet.dart';
import 'book_providers.dart';
import 'book_screen.dart';

/// The recipe books of the user, their own and the ones shared with them
/// (mockup 13-kochbuecher): a tile per book with its recipe count, name and
/// who it is from, and a mark on shared and dynamic books.
///
/// The count of a tile is read when the tile is built. "Neues Buch" opens
/// the book editor. Offline, the books as last loaded, read-only.
class BooksScreen extends ConsumerWidget {
  const BooksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final books = ref.watch(booksProvider);

    Future<void> refresh() async {
      ref.invalidate(booksProvider);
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
              ref.invalidate(bookRecipeCountProvider);
            },
          ),
        ),
      ],
      _ => [
        const SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: CircularProgressIndicator()),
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

/// One row of the grid. Rows rather than a grid, so a tile is as tall as
/// its text needs at any text size, and only the rows in view are built.
class _BookRow extends StatelessWidget {
  const _BookRow({required this.books, required this.columns});

  final List<RecipeBook> books;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: EdgeInsets.only(bottom: t.space4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < columns; i++) ...[
            if (i > 0) SizedBox(width: t.space3),
            Expanded(
              child: i < books.length
                  ? _BookTile(key: ValueKey(books[i].id), book: books[i])
                  : const SizedBox.shrink(),
            ),
          ],
        ],
      ),
    );
  }
}

class _BookTile extends ConsumerWidget {
  const _BookTile({super.key, required this.book});

  final RecipeBook book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    // Books are told apart by the color of the cover, which follows the id.
    final (cover, onCover) = switch (book.id % 3) {
      0 => (t.sageSoft, t.sage),
      1 => (t.butter, t.onButter),
      _ => (t.surfaceSunken, t.inkMuted),
    };
    // A count that failed or is still loading shows no number.
    final count = ref.watch(bookRecipeCountProvider(book)).value;
    final inset = t.space2;
    return InkWell(
      onTap: () => unawaited(context.push(bookLocation(book.id))),
      borderRadius: BorderRadius.circular(t.radiusL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 10 / 7,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: cover,
                borderRadius: BorderRadius.circular(t.radiusL),
              ),
              child: Stack(
                children: [
                  Center(
                    child: Icon(
                      Icons.menu_book_outlined,
                      size: t.space8,
                      color: onCover,
                    ),
                  ),
                  if (count != null)
                    Positioned(
                      left: inset,
                      bottom: inset,
                      child: Semantics(
                        label: l10n.bookRecipeCount(count),
                        excludeSemantics: true,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: t.surface,
                            borderRadius: BorderRadius.circular(t.radiusFull),
                          ),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: t.space2,
                              vertical: t.space1,
                            ),
                            child: Text(
                              '$count',
                              style: t.caption.copyWith(color: t.ink),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (book.isDynamic)
                    Positioned(
                      left: inset,
                      top: inset,
                      child: _Mark(
                        icon: Icons.auto_awesome_rounded,
                        label: l10n.bookDynamicMark,
                      ),
                    ),
                  if (!book.own)
                    Positioned(
                      right: inset,
                      top: inset,
                      child: _Mark(
                        icon: Icons.group_outlined,
                        label: l10n.bookSharedMark,
                      ),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(height: t.space2),
          Text(
            book.name,
            style: t.titleS.copyWith(color: t.ink),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            book.own ? l10n.bookOwn : l10n.bookSharedBy(book.owner.name),
            style: t.label.copyWith(color: t.inkMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// A round mark on a cover: shared with the user, or a dynamic book.
class _Mark extends StatelessWidget {
  const _Mark({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Container(
        width: t.sizeDot,
        height: t.sizeDot,
        decoration: BoxDecoration(color: t.surface, shape: BoxShape.circle),
        child: Icon(icon, size: t.space4, color: t.sage),
      ),
    );
  }
}
