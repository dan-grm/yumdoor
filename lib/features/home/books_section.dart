import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design/components/buttons.dart';
import '../../design/design.dart';
import '../../domain/models/recipe_book.dart';
import '../../l10n/l10n.dart';
import '../books/book_editor_sheet.dart';
import '../books/book_providers.dart';
import '../books/book_screen.dart';
import '../common/offline_disabled.dart';
import '../common/recipe_image.dart';
import '../shell/app_shell.dart';
import 'home_section.dart';

/// How many books the start screen shows.
const homeBookCount = 3;

/// "Eure Bücher" on the start screen: the first books in a row of cards that
/// scrolls sideways, each with pictures of its recipes, and "Alle ansehen"
/// for the books tab. Without any book, a line and a button to add one.
///
/// Cards are as tall before their content has loaded as after it. A failure
/// shows here and leaves the rest of the start screen alone.
class BooksSection extends ConsumerWidget {
  const BooksSection({super.key, required this.side});

  /// The space left and right of the section's content; the cards scroll
  /// through it to the edges of the screen.
  final double side;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final Widget body = switch (ref.watch(booksProvider)) {
      // While reloading, the cards stay.
      AsyncValue(:final value?) when value.books.isEmpty => Padding(
        padding: EdgeInsets.symmetric(horizontal: side),
        child: _Empty(fromCache: value.cachedAt != null),
      ),
      AsyncValue(:final value?) => HomeCarousel(
        side: side,
        children: [
          for (final book in value.books.take(homeBookCount))
            _BookCard(key: ValueKey(book.id), book: book),
        ],
      ),
      AsyncError(:final error) => Padding(
        padding: EdgeInsets.symmetric(horizontal: side),
        child: HomeSectionFailure(
          message: l10n.homeBooksFailed,
          error: error,
          onRetry: () => ref.invalidate(booksProvider),
        ),
      ),
      _ => ExcludeSemantics(
        child: HomeCarousel(
          side: side,
          children: [for (var i = 0; i < 2; i++) const _BookCard()],
        ),
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: side),
          child: HomeSectionHeader(
            title: l10n.homeBooks,
            actions: [
              TextButton(
                onPressed: () => context.go(booksPath),
                child: Text(
                  l10n.homeBooksAll,
                  style: t.label.copyWith(color: t.sage),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: t.space2),
        body,
      ],
    );
  }
}

/// A book: up to four pictures of its recipes, its name and how many
/// recipes it has; without a [book], the same in grey while books load.
class _BookCard extends ConsumerWidget {
  const _BookCard({super.key, this.book});

  final RecipeBook? book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final book = this.book;
    final covers = book == null
        ? const <Uri>[]
        : ref.watch(bookCoversProvider(book)).value ?? const <Uri>[];
    // A count that failed or is still loading shows no number, but keeps
    // its line.
    final count = book == null
        ? null
        : ref.watch(bookRecipeCountProvider(book)).value;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(t.radiusL),
      side: BorderSide(color: t.line),
    );
    return MergeSemantics(
      child: Material(
        color: t.surface,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: book == null
              ? null
              : () => unawaited(context.push(bookLocation(book.id))),
          customBorder: shape,
          child: Padding(
            padding: EdgeInsets.all(t.space3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Covers(covers),
                SizedBox(height: t.space3),
                Text(
                  book?.name ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.titleS.copyWith(color: t.ink),
                ),
                Text(
                  count == null ? '' : context.l10n.bookRecipeCount(count),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.caption.copyWith(color: t.inkMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Four pictures in two rows, with neutral boxes for missing ones.
class _Covers extends StatelessWidget {
  const _Covers(this.images);

  final List<Uri> images;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final empty = ColoredBox(color: t.surfaceSunken);
    Widget tile(int index) => Expanded(
      child: ColoredBox(
        color: t.surfaceSunken,
        child: index < images.length
            ? RecipeImage(url: images[index], placeholder: empty)
            : empty,
      ),
    );
    Widget row(int first) => Expanded(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: t.space1,
        children: [tile(first), tile(first + 1)],
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(t.radiusM),
      child: AspectRatio(
        aspectRatio: 16 / 10,
        child: Column(spacing: t.space1, children: [row(0), row(2)]),
      ),
    );
  }
}

/// No books yet: says so, with a button that opens the book editor.
class _Empty extends StatelessWidget {
  const _Empty({required this.fromCache});

  /// Whether that is what the offline cache says, which is read-only.
  final bool fromCache;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.homeBooksEmpty, style: t.body.copyWith(color: t.inkMuted)),
        SizedBox(height: t.space3),
        OfflineDisabled(
          fromCache: fromCache,
          builder: (context, enabled) => PillButton(
            label: l10n.bookSheetNew,
            icon: Icons.add_rounded,
            kind: PillButtonKind.secondary,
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
