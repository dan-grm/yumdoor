import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/repository_providers.dart';
import '../../core/failures.dart';
import '../../design/components/buttons.dart';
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

/// Lets the user find recipes, add them to [book] and take them out again,
/// several in a row.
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

  /// Whether the recipes changed here are in the book now, and those being
  /// changed right now.
  final _changed = <int, bool>{};
  final _busy = <int>{};

  /// What happened last, or why a recipe can't be removed.
  _Notice? _notice;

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

  /// Puts the recipe [recipeId] into the book or takes it out, the recipe
  /// itself stays. Afterwards [notice] is shown.
  Future<void> _change(
    int recipeId, {
    required bool add,
    _Notice? notice,
  }) async {
    if (_busy.contains(recipeId)) return;
    final container = ProviderScope.containerOf(context, listen: false);
    final repository = ref.read(bookRepositoryProvider);
    setState(() {
      _busy.add(recipeId);
      _notice = null;
    });
    try {
      if (add) {
        await repository.add(widget.book, recipeId);
      } else {
        await repository.remove(widget.book, recipeId);
      }
      bookContentsChanged(container);
      if (mounted) {
        setState(() {
          _changed[recipeId] = add;
          _notice = notice;
        });
      }
    } on Failure catch (failure) {
      if (mounted) {
        setState(
          () => _notice = _Notice(
            context.l10n.bookChangeFailed(failureMessage(context, failure)),
            isError: true,
          ),
        );
      }
    }
    if (mounted) setState(() => _busy.remove(recipeId));
  }

  void _tapped(int recipeId, _Membership membership, {required bool found}) {
    final l10n = context.l10n;
    final book = widget.book;
    switch (membership) {
      case _Membership.none:
        unawaited(_change(recipeId, add: true));
      case _Membership.found:
        setState(() => _notice = _Notice(l10n.bookRemoveDynamicOnly));
      case _Membership.addedByOwner:
        setState(
          () => _notice = _Notice(l10n.bookRemoveAddedByOwner(book.owner.name)),
        );
      case _Membership.added:
        unawaited(
          _change(
            recipeId,
            add: false,
            notice: _Notice(
              found
                  ? l10n.bookRemovedStillFound(book.name)
                  : l10n.bookRemovedFrom(book.name),
              undo: () => unawaited(_change(recipeId, add: true)),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final book = widget.book;
    final provider = searchResultsProvider(_query);
    // Until they are known, adding one of them again does no harm
    // (docs/TANDOOR_API.md#recipe-books).
    final added = ref.watch(bookEntryIdsProvider(book.id)).value ?? const {};
    final found = book.isDynamic
        ? ref.watch(bookFoundIdsProvider(book.id)).value ?? const <int>{}
        : const <int>{};
    _Membership membershipOf(int id) {
      if (!book.own && added.contains(id)) return _Membership.addedByOwner;
      // An open book finds what was added to it.
      if (_changed[id] ??
          (added.contains(id) || (book.isOpen && found.contains(id)))) {
        return _Membership.added;
      }
      return !book.isOpen && found.contains(id)
          ? _Membership.found
          : _Membership.none;
    }

    Widget trailing(int id) => SizedBox.square(
      dimension: t.sizeTouch,
      child: Center(
        child: _busy.contains(id)
            ? SizedBox.square(
                dimension: t.space5,
                child: const CircularProgressIndicator(),
              )
            : switch (membershipOf(id)) {
                _Membership.added || _Membership.addedByOwner => Icon(
                  Icons.check_circle_rounded,
                  color: t.sage,
                ),
                // As on the cards of dynamic books.
                _Membership.found => Icon(
                  Icons.auto_awesome_rounded,
                  color: t.sage,
                  semanticLabel: l10n.bookAddDynamic,
                ),
                _Membership.none => Icon(Icons.add_rounded, color: t.inkMuted),
              },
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
            child: MergeSemantics(
              child: Semantics(
                toggled: membershipOf(recipe.id) != _Membership.none,
                child: RecipeCard(
                  title: recipe.name,
                  image: recipe.image,
                  meta: RecipeMetaLine(
                    time: recipe.workingTime + recipe.waitingTime,
                    rating: recipe.rating,
                    lastCooked: recipe.lastCooked,
                  ),
                  onTap: _busy.contains(recipe.id)
                      ? null
                      : () => _tapped(
                          recipe.id,
                          membershipOf(recipe.id),
                          found: !book.isOpen && found.contains(recipe.id),
                        ),
                  trailing: trailing(recipe.id),
                ),
              ),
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
              SizedBox(height: t.space3),
              Expanded(child: results),
              if (_notice case final notice?) _NoticeBar(notice),
            ],
          ),
        ),
      ),
    );
  }
}

/// How a recipe is in the book: put there, put there by someone else who owns
/// the book, only because its saved search finds it, or not at all.
enum _Membership { added, addedByOwner, found, none }

class _Notice {
  const _Notice(this.text, {this.isError = false, this.undo});

  final String text;
  final bool isError;
  final VoidCallback? undo;
}

/// A [_Notice] below the list. A snack bar would be behind the sheet.
class _NoticeBar extends StatelessWidget {
  const _NoticeBar(this.notice);

  final _Notice notice;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: t.sizeButton),
        child: Row(
          spacing: t.space3,
          children: [
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  notice.text,
                  style: t.body.copyWith(
                    color: notice.isError ? t.danger : t.ink,
                  ),
                ),
              ),
            ),
            if (notice.undo case final undo?)
              PillButton(
                label: context.l10n.bookUndo,
                kind: PillButtonKind.secondary,
                compact: true,
                onPressed: undo,
              ),
          ],
        ),
      ),
    );
  }
}
