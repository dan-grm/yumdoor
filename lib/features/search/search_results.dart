import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design/components/buttons.dart';
import '../../design/components/recipe_card.dart';
import '../../design/design.dart';
import '../../domain/models/calendar_day.dart';
import '../../domain/models/recipe_query.dart';
import '../../domain/models/recipe_sort.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/load_more.dart';
import '../common/loading_indicator.dart';
import '../common/offline_disabled.dart';
import '../diet/food_diets_screen.dart';
import '../planner/plan_sheet.dart';
import '../recipe/recipe_meta.dart';
import 'match_label.dart';
import 'option_sheet.dart';
import 'search_providers.dart';

/// The recipes a search finds: how many, in which order, and the list,
/// loaded page by page.
class SearchResultsView extends ConsumerWidget {
  const SearchResultsView({
    super.key,
    required this.query,
    required this.onChange,
    this.pickDay,
    this.forBook = false,
  });

  final RecipeQuery query;

  /// The day tapping a result plans it for; opens the recipe if `null`.
  final CalendarDay? pickDay;

  /// Whether to find what a dynamic book with this search holds.
  final bool forBook;
  final void Function(RecipeQuery query) onChange;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = searchResultsProvider(query, forBook: forBook);
    return switch (ref.watch(provider)) {
      AsyncData(:final value) when value.items.isEmpty => _Empty(
        filtered: !query.isEmpty,
        fromCache: value.fromCache,
        unclearCount: value.unclearCount,
        query: query,
        onChange: onChange,
      ),
      AsyncData(:final value) => _ResultList(
        query: query,
        results: value,
        onLoadMore: () => ref.read(provider.notifier).loadMore(),
        onChange: onChange,
        pickDay: pickDay,
      ),
      AsyncError(:final error) => FailureView(
        error: error,
        onRetry: () => ref.invalidate(provider),
      ),
      _ => const LoadingIndicator(),
    };
  }
}

class _ResultList extends ConsumerWidget {
  const _ResultList({
    required this.query,
    required this.results,
    required this.onLoadMore,
    required this.onChange,
    required this.pickDay,
  });

  final CalendarDay? pickDay;
  final RecipeQuery query;
  final RecipeResults results;
  final VoidCallback onLoadMore;
  final void Function(RecipeQuery query) onChange;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final items = results.items;
    // Overviews carry no ingredients, so the pill echoes the food filters
    // rather than the matching ingredient and its amount.
    final foods = [
      for (final id in query.foodIds) ?ref.watch(foodProvider(id)).value,
    ];
    final footer = results.hasMore ? 1 : 0;

    return ListView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(t.space5, t.space2, t.space5, t.space6),
      itemCount: 1 + items.length + footer,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: EdgeInsets.only(bottom: t.space1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (results.fromCache) ...[
                        Text(
                          l10n.searchOfflineResults,
                          style: t.caption.copyWith(color: t.inkMuted),
                        ),
                        SizedBox(height: t.space1),
                        if ((query.minTimesCooked ?? 0) > 1) ...[
                          Text(
                            l10n.searchOfflineTimesNote,
                            style: t.caption.copyWith(color: t.inkMuted),
                          ),
                          SizedBox(height: t.space1),
                        ],
                        if (query.effectiveSort == RecipeSort.mostCooked) ...[
                          Text(
                            l10n.searchOfflineMostCookedNote,
                            style: t.caption.copyWith(color: t.inkMuted),
                          ),
                          SizedBox(height: t.space1),
                        ],
                        if (query.maxMissingFoods != null) ...[
                          Text(
                            l10n.searchOfflineCookableNote,
                            style: t.caption.copyWith(color: t.inkMuted),
                          ),
                          SizedBox(height: t.space1),
                        ],
                        if (query.diet != null) ...[
                          Text(
                            l10n.searchDietOffline,
                            style: t.caption.copyWith(color: t.inkMuted),
                          ),
                          SizedBox(height: t.space1),
                        ],
                      ],
                    ],
                  ),
                ),
                if (results.unclearCount > 0)
                  _DietHint(
                    count: results.unclearCount,
                    offline: results.fromCache,
                  ),
                Row(
                  children: [
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        l10n.searchResultCount(results.totalCount),
                        style: t.label.copyWith(color: t.ink),
                      ),
                    ),
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: _SortButton(query: query, onChange: onChange),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }
        if (index > items.length) {
          return LoadMore(
            key: ValueKey(items.length),
            failed: results.loadMoreError != null,
            onLoadMore: onLoadMore,
          );
        }
        final match = items[index - 1];
        final recipe = match.recipe;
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
            match: matchLabel(l10n, match, foods),
            onTap: switch (pickDay) {
              final day? =>
                () =>
                    showPlanSheet(
                      context,
                      recipeId: recipe.id,
                      recipeName: recipe.name,
                      servings: recipe.servings,
                      servingsText: recipe.servingsText,
                      day: day,
                    ).then((saved) {
                      // Planned: on to the planner, where the meal now is.
                      if (saved && context.mounted && context.canPop()) {
                        context.pop();
                      }
                    }),
              null => () => context.push('/recipe/${recipe.id}'),
            },
          ),
        );
      },
    );
  }
}

/// "Sortiert: passend": opens a sheet of the orders (mockup `03-suche`).
/// Relevance is only offered with search text; without, it is by name.
class _SortButton extends StatelessWidget {
  const _SortButton({required this.query, required this.onChange});

  final RecipeQuery query;
  final void Function(RecipeQuery query) onChange;

  Future<void> _pick(BuildContext context) async {
    final l10n = context.l10n;
    final current = query.effectiveSort;
    final sort = await showOptionSheet<RecipeSort>(
      context,
      title: l10n.searchSortTitle,
      hint: l10n.searchSortHint,
      selected: current,
      tall: true,
      options: [
        for (final sort in RecipeSort.values)
          if (sort != RecipeSort.relevance || query.text.trim().isNotEmpty)
            (l10n.searchSortOption(sort.name), sort),
      ],
    );
    // Kept even when it is the default now, so it stays when the text changes.
    if (sort != null && sort != query.sort) {
      onChange(query.copyWith(sort: sort));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return InkWell(
      onTap: () => _pick(context),
      borderRadius: BorderRadius.circular(t.radiusM),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: t.sizeTouch),
        child: Padding(
          padding: EdgeInsets.only(left: t.space3, right: t.space1),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  l10n.searchSortButton(query.effectiveSort.name),
                  style: t.caption.copyWith(color: t.inkMuted),
                ),
              ),
              Icon(
                Icons.expand_more_rounded,
                size: t.label.fontSize! + t.space1,
                color: t.inkMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// How many recipes a search for a diet left out, and a way to classify
/// their ingredients.
class _DietHint extends StatelessWidget {
  const _DietHint({required this.count, required this.offline});

  final int count;

  /// Whether only the offline cache was searched; classifying needs the
  /// server.
  final bool offline;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: t.space2),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: t.surfaceSunken,
          borderRadius: BorderRadius.circular(t.radiusM),
        ),
        child: Padding(
          padding: EdgeInsets.all(t.space3),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    l10n.searchDietUnclear(count),
                    style: t.caption.copyWith(color: t.inkMuted),
                  ),
                ),
              ),
              SizedBox(width: t.space3),
              OfflineDisabled(
                fromCache: offline,
                builder: (context, enabled) => PillButton(
                  label: l10n.searchDietClassify,
                  kind: PillButtonKind.secondary,
                  compact: true,
                  onPressed: enabled
                      ? () => unawaited(context.push(foodDietsPath))
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({
    required this.unclearCount,
    required this.filtered,
    required this.fromCache,
    required this.query,
    required this.onChange,
  });

  /// Whether text or filters narrowed the search.
  final bool filtered;

  /// Whether only the offline cache was searched.
  final bool fromCache;

  /// [RecipeResults.unclearCount].
  final int unclearCount;

  /// For the notes on filters the offline cache can't apply like the
  /// server.
  final RecipeQuery query;
  final void Function(RecipeQuery query) onChange;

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
            Icon(
              Icons.search_off_rounded,
              size: t.sizeButton,
              color: t.inkMuted,
            ),
            SizedBox(height: t.space3),
            Text(
              fromCache
                  ? l10n.searchOfflineEmpty
                  : query.quick
                  ? l10n.searchQuickEmpty
                  : filtered
                  ? l10n.searchEmpty
                  : l10n.searchEmptyServer,
              textAlign: TextAlign.center,
              style: t.titleS.copyWith(color: t.ink),
            ),
            if (fromCache) ...[
              SizedBox(height: t.space2),
              for (final note in [
                if (query.savedFilter != null)
                  l10n.searchOfflineSavedNote
                else if (query.bookIds.isNotEmpty)
                  l10n.searchOfflineBookNote
                else
                  l10n.searchOfflineResults,
                if (query.maxMissingFoods != null)
                  l10n.searchOfflineCookableNote,
              ])
                Padding(
                  padding: EdgeInsets.only(bottom: t.space1),
                  child: Text(
                    note,
                    textAlign: TextAlign.center,
                    style: t.body.copyWith(color: t.inkMuted),
                  ),
                ),
            ] else if (filtered) ...[
              SizedBox(height: t.space2),
              Text(
                query.quick
                    ? l10n.searchQuickEmptyHint
                    : query.diet != null
                    ? l10n.searchDietEmptyHint
                    : l10n.searchEmptyHint,
                textAlign: TextAlign.center,
                style: t.body.copyWith(color: t.inkMuted),
              ),
            ],
            if (unclearCount > 0) ...[
              SizedBox(height: t.space3),
              _DietHint(count: unclearCount, offline: fromCache),
            ],
            if (query.quick) ...[
              SizedBox(height: t.space4),
              PillButton(
                label: l10n.searchQuickRemove,
                onPressed: () => onChange(query.copyWith(quick: false)),
                compact: true,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
