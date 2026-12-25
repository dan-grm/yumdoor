import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/repository_providers.dart';
import '../../core/failures.dart';
import '../../design/components/recipe_card.dart';
import '../../design/components/search_field.dart';
import '../../design/design.dart';
import '../../domain/models/recipe_book.dart';
import '../../domain/models/recipe_query.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/load_more.dart';
import '../common/loading_indicator.dart';
import '../planner/plan_sheet.dart';
import '../recipe/recipe_meta.dart';
import '../search/search_providers.dart';
import 'book_providers.dart';

/// Share of the screen height the sheet takes.
const _heightFactor = 0.85;

/// Lets the user find recipes and add them to [book], several in a row.
/// Completes when it is closed.
Future<void> showBookAddSheet(BuildContext context, RecipeBook book) =>
    showPlannerSheet<void>(context, (context) => _BookAddSheet(book: book));

class _BookAddSheet extends ConsumerStatefulWidget {
  const _BookAddSheet({required this.book});

  final RecipeBook book;

  @override
  ConsumerState<_BookAddSheet> createState() => _BookAddSheetState();
}

class _BookAddSheetState extends ConsumerState<_BookAddSheet> {
  final _text = TextEditingController();
  Timer? _debounce;
  var _query = const RecipeQuery();

  /// Recipes added here, and those being added right now.
  final _added = <int>{};
  final _busy = <int>{};
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _search() {
    _debounce?.cancel();
    if (!mounted) return;
    setState(() => _query = RecipeQuery(text: _text.text.trim()));
  }

  Future<void> _add(int recipeId) async {
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() {
      _busy.add(recipeId);
      _error = null;
    });
    try {
      await ref.read(bookRepositoryProvider).add(widget.book.id, recipeId);
      bookContentsChanged(container);
      if (mounted) setState(() => _added.add(recipeId));
    } on Failure catch (failure) {
      if (mounted) {
        setState(
          () => _error = context.l10n.bookChangeFailed(
            failureMessage(context, failure),
          ),
        );
      }
    }
    if (mounted) setState(() => _busy.remove(recipeId));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final provider = searchResultsProvider(_query);
    // Until they are known, adding one of them again does no harm
    // (docs/TANDOOR_API.md#recipe-books).
    final contained = {
      ...?ref.watch(bookEntryIdsProvider(widget.book.id)).value,
      ..._added,
    };

    Widget trailing(int id) => SizedBox.square(
      dimension: t.sizeTouch,
      child: Center(
        child: _busy.contains(id)
            ? SizedBox.square(
                dimension: t.space5,
                child: const CircularProgressIndicator(),
              )
            : contained.contains(id)
            ? Icon(
                Icons.check_circle_rounded,
                color: t.sage,
                semanticLabel: l10n.bookAddContained,
              )
            : Icon(Icons.add_rounded, color: t.inkMuted),
      ),
    );

    final results = switch (ref.watch(provider)) {
      AsyncData(:final value) when value.items.isEmpty => Center(
        child: Text(
          value.fromCache ? l10n.searchOfflineEmpty : l10n.searchEmpty,
          textAlign: TextAlign.center,
          style: t.body.copyWith(color: t.inkMuted),
        ),
      ),
      AsyncData(:final value) => ListView.builder(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.only(bottom: t.space4),
        itemCount: value.items.length + (value.hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == value.items.length) {
            return LoadMore(
              key: ValueKey(index),
              failed: value.loadMoreError != null,
              onLoadMore: () => ref.read(provider.notifier).loadMore(),
            );
          }
          final recipe = value.items[index].recipe;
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
              onTap: contained.contains(recipe.id) || _busy.contains(recipe.id)
                  ? null
                  : () => unawaited(_add(recipe.id)),
              trailing: trailing(recipe.id),
            ),
          );
        },
      ),
      AsyncError(:final error) => SingleChildScrollView(
        child: FailureView(
          error: error,
          onRetry: () => ref.invalidate(provider),
        ),
      ),
      _ => const LoadingIndicator(),
    };

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: _heightFactor,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: t.space5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.bookAddRecipe,
                  style: t.titleM.copyWith(color: t.ink),
                ),
              ),
              Text(
                widget.book.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.body.copyWith(color: t.inkMuted),
              ),
              SizedBox(height: t.space3),
              SearchField(
                controller: _text,
                label: l10n.searchFieldLabel,
                hint: l10n.bookAddHint,
                clearLabel: l10n.searchClear,
                onChanged: (_) {
                  _debounce?.cancel();
                  _debounce = Timer(searchDebounce, _search);
                },
                onSubmitted: (_) => _search(),
              ),
              if (_error case final error?) ...[
                SizedBox(height: t.space2),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    error,
                    style: t.caption.copyWith(color: t.danger),
                  ),
                ),
              ],
              SizedBox(height: t.space3),
              Expanded(child: results),
            ],
          ),
        ),
      ),
    );
  }
}
