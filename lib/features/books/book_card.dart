import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design/design.dart';
import '../../domain/models/recipe_book.dart';
import '../../l10n/l10n.dart';
import '../common/recipe_image.dart';
import 'book_providers.dart';
import 'book_screen.dart';

/// A book on the start screen and the books tab: up to four pictures of its
/// recipes, its name, how many recipes it has and who it is from, and a mark
/// on a dynamic one; without a [book], the same in grey while books load.
///
/// Its pictures and count are read when it is built, and nothing moves when
/// they arrive.
class BookCard extends ConsumerWidget {
  const BookCard({super.key, this.book});

  final RecipeBook? book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final book = this.book;
    final covers = book == null
        ? const <Uri>[]
        : ref.watch(bookCoversProvider(book)).value ?? const <Uri>[];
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
                Stack(
                  children: [
                    _Covers(covers),
                    if (book?.chosenSearch != null)
                      PositionedDirectional(
                        end: t.space2,
                        top: t.space2,
                        child: const _DynamicMark(),
                      ),
                  ],
                ),
                SizedBox(height: t.space3),
                Text(
                  book?.name ?? '',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.titleS.copyWith(color: t.ink),
                ),
                if (book == null)
                  Text('', style: t.caption)
                else
                  _Details(book: book),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "73 Rezepte • von dir", on as many lines as it needs. Without the number
/// if that can't be loaded.
class _Details extends ConsumerWidget {
  const _Details({required this.book});

  final RecipeBook book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final owner = book.own ? l10n.bookOwn : l10n.bookSharedBy(book.owner.name);
    final count = ref.watch(bookRecipeCountProvider(book));
    final loading = count.isLoading && !count.hasValue;
    final style = t.caption.copyWith(color: t.inkMuted);
    // While the number loads, an invisible one keeps its place.
    final number = count.value ?? (loading ? 10 : null);
    final text = number == null
        ? Text(owner, style: style)
        : Text(
            l10n.bookDetails(l10n.bookRecipeCount(number), owner),
            style: style,
          );
    return Visibility(
      visible: !loading,
      maintainSize: true,
      maintainAnimation: true,
      maintainState: true,
      child: text,
    );
  }
}

/// Marks a dynamic book.
class _DynamicMark extends StatelessWidget {
  const _DynamicMark();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      label: context.l10n.bookDynamicMark,
      excludeSemantics: true,
      child: Container(
        width: t.sizeDot,
        height: t.sizeDot,
        decoration: BoxDecoration(color: t.surface, shape: BoxShape.circle),
        child: Icon(Icons.auto_awesome_rounded, size: t.space4, color: t.sage),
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
