import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design/design.dart';
import '../../domain/models/recipe_book.dart';
import '../../l10n/l10n.dart';
import '../books/book_providers.dart';
import '../books/book_screen.dart';

/// "In Büchern" on the recipe screen: the books the recipe was added to; a
/// tap opens one. Draws nothing for a recipe in no book, and while the books
/// load or if they can't be loaded: the recipe is complete without them.
///
/// It ends with [spacing], which goes with it.
class RecipeBooksSection extends ConsumerWidget {
  const RecipeBooksSection({
    super.key,
    required this.recipeId,
    required this.spacing,
  });

  final int recipeId;
  final double spacing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final books = ref.watch(booksOfRecipeProvider(recipeId)).value?.books;
    if (books == null || books.isEmpty) return const SizedBox.shrink();
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(t.radiusM),
      side: BorderSide(color: t.line),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            context.l10n.recipeBooksTitle,
            style: t.titleM.copyWith(color: t.ink),
          ),
        ),
        SizedBox(height: t.space2),
        Material(
          color: t.surface,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final (index, book) in books.indexed) ...[
                if (index > 0) Divider(height: 1, thickness: 1, color: t.line),
                _BookRow(book),
              ],
            ],
          ),
        ),
        SizedBox(height: spacing),
      ],
    );
  }
}

class _BookRow extends StatelessWidget {
  const _BookRow(this.book);

  final RecipeBook book;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final owner = book.owner.name.trim();
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => unawaited(context.push(bookLocation(book.id))),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: t.sizeTouch),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: t.space3,
                vertical: t.space2,
              ),
              child: Row(
                children: [
                  Icon(Icons.menu_book_outlined, size: t.space5, color: t.sage),
                  SizedBox(width: t.space3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          book.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: t.label.copyWith(color: t.ink),
                        ),
                        if (!book.own && owner.isNotEmpty)
                          Text(
                            context.l10n.recipeBooksOwner(owner),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.caption.copyWith(color: t.inkMuted),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(width: t.space2),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: t.space5,
                    color: t.inkMuted,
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
