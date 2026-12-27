import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/platform_providers.dart';
import '../../design/components/buttons.dart';
import '../../design/components/recipe_card.dart';
import '../../design/components/search_field.dart';
import '../../design/design.dart';
import '../../domain/models/calendar_day.dart';
import '../../domain/models/recipe_query.dart';
import '../../domain/models/recipe_sort.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/load_more.dart';
import '../common/loading_indicator.dart';
import '../common/offline_disabled.dart';
import '../common/up_scope.dart';
import '../diet/food_diets_screen.dart';
import '../editor/import_screen.dart';
import '../planner/plan_sheet.dart';
import '../planner/week_labels.dart';
import '../recipe/recipe_meta.dart';
import 'history_filters.dart';
import 'ingredient_filters.dart';
import 'match_label.dart';
import 'option_sheet.dart';
import 'saved_filters.dart';
import 'search_handoff.dart';
import 'search_location.dart';
import 'search_providers.dart';
import 'space_filters.dart';

/// Recipe search with food and keyword filter chips (mockup `03-suche`).
///
/// The location is the source of truth: [query] comes from the URL, and every
/// change goes back into it, so a search survives reload and can be shared.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, required this.query, this.pickDay});

  final RecipeQuery query;

  /// Set in picker mode: tapping a result opens the plan sheet for this day
  /// instead of the recipe, and the screen has a way back to the planner.
  final CalendarDay? pickDay;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final _text = TextEditingController(text: widget.query.text);
  Timer? _debounce;

  /// Whether this screen is in front: not behind another tab of the main
  /// navigation, nor below a screen opened from it.
  bool? _inFront;

  /// Whether it has been in front. The tab is built before it is opened
  /// (see [SearchHandoffScope]), but then has only its field.
  var _opened = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The screen stays alive behind other tabs and screens. Typing that is
    // still waiting must not navigate back here; it is searched for once
    // the screen is in front again.
    final inFront = TickerMode.valuesOf(context).enabled;
    if (inFront == _inFront) return;
    final wasInFront = _inFront;
    _inFront = inFront;
    if (inFront) _opened = true;
    // Built behind another tab.
    if (wasInFront == null && !inFront) return;
    _debounce?.cancel();
    if (!inFront) {
      // Browser back can change the tab while a search sheet is open, which
      // would leave it over the other tab; close it like the barrier would.
      final navigator = Navigator.of(context, rootNavigator: true);
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => navigator.popUntil((route) => route is! PopupRoute),
      );
    }
    if (inFront && _text.text.trim() != widget.query.text) {
      _onTextChanged(_text.text);
    }
  }

  @override
  void didUpdateWidget(SearchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Back navigation or a link changed the text; typing that is still
    // ahead of the URL is kept.
    final text = widget.query.text;
    if (text != oldWidget.query.text && text != _text.text.trim()) {
      _debounce?.cancel();
      _text.text = text;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    super.dispose();
  }

  /// Shows [query] with the text as typed, replacing the current location
  /// rather than navigating to a new one.
  void _show(RecipeQuery query) {
    // A filter sheet may answer after the screen has gone.
    if (!mounted) return;
    _debounce?.cancel();
    // Typing still waiting when the user opened a recipe or another tab must
    // not pull them back. While a screen above is still moving (a back
    // swipe), try again later; once hidden, didChangeDependencies cancels
    // the wait and searches on return.
    final path = widget.pickDay == null ? searchPath : pickRecipePath;
    if (GoRouter.of(context).state.uri.path != path) {
      if (_inFront ?? false) {
        _debounce = Timer(searchDebounce, () => _show(query));
      }
      return;
    }
    final location = searchLocation(
      query.copyWith(text: _text.text.trim()),
      pickDay: widget.pickDay,
    );
    if (widget.pickDay != null) {
      // Replaces the picker, keeping the planner below it.
      context.replace(location);
      return;
    }
    Router.neglect(context, () => context.go(location));
  }

  /// Shows [query] with its own text, e.g. a saved search.
  void _replace(RecipeQuery query) {
    _text.text = query.text;
    _show(query);
  }

  void _onTextChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(searchDebounce, () => _show(widget.query));
  }

  Future<void> _addFilter(FilterKind kind) async {
    final add = await pickIngredientFilter(context, kind, widget.query);
    if (add != null && mounted) _show(add(widget.query));
  }

  /// From the picker opened directly, to the planner at the week of [day].
  void _upToPlanner(CalendarDay day) => context.go(
    plannerLocation(context, day, CalendarDay.of(ref.read(clockProvider)())),
  );

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final query = widget.query;

    final field = SearchField(
      controller: _text,
      focusNode: widget.pickDay == null
          ? SearchHandoff.maybeOf(context)?.fieldFocus
          : null,
      label: l10n.searchFieldLabel,
      hint: l10n.searchFieldHint,
      clearLabel: l10n.searchClear,
      onChanged: _onTextChanged,
      onSubmitted: (_) => _show(query),
    );

    final screen = Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(t.space5, t.space3, t.space5, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.pickDay case final day?)
                    Row(
                      children: [
                        RoundIconButton(
                          icon: Icons.chevron_left_rounded,
                          label: l10n.back,
                          onPressed: () => context.canPop()
                              ? context.pop()
                              : _upToPlanner(day),
                        ),
                        SizedBox(width: t.space3),
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              l10n.searchPickTitle(dayLabel(context, day)),
                              style: t.titleL.copyWith(color: t.ink),
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    SearchFlightFade(
                      place: SearchBarPlace.search,
                      child: Row(
                        children: [
                          Expanded(
                            child: Semantics(
                              header: true,
                              child: Text(
                                l10n.searchTitle,
                                style: t.titleL.copyWith(color: t.ink),
                              ),
                            ),
                          ),
                          const AddRecipeButton(),
                        ],
                      ),
                    ),
                  SizedBox(height: t.space3),
                  if (widget.pickDay == null)
                    SearchBarSlot(place: SearchBarPlace.search, child: field)
                  else
                    field,
                ],
              ),
            ),
            Expanded(
              child: !_opened
                  ? const SizedBox.shrink()
                  : SearchFlightFade(
                      place: SearchBarPlace.search,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(height: t.space1),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            padding: EdgeInsets.symmetric(horizontal: t.space5),
                            child: Row(
                              spacing: t.space2,
                              children: [
                                quickFilterChip(
                                  context,
                                  query: query,
                                  onChange: _show,
                                ),
                                ...dietFilterChips(
                                  context,
                                  query: query,
                                  onChange: _show,
                                ),
                                ...selectedFirst([
                                  ...ingredientFilterChips(
                                    context,
                                    query: query,
                                    onAdd: _addFilter,
                                    onChange: _show,
                                  ),
                                  ...historyFilterChips(
                                    context,
                                    query: query,
                                    onChange: _show,
                                  ),
                                  ...spaceFilterChips(
                                    context,
                                    query: query,
                                    onChange: _show,
                                  ),
                                  ...savedFilterChips(
                                    context,
                                    query: query,
                                    onChange: _show,
                                  ),
                                ]),
                              ],
                            ),
                          ),
                          SavedFilterRow(
                            query: query,
                            onChange: _replace,
                            current: () =>
                                query.copyWith(text: _text.text.trim()),
                          ),
                          Expanded(
                            child: _Results(
                              query: query,
                              onChange: _show,
                              pickDay: widget.pickDay,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
    // The picker opened directly (a link, a reload): back leads to the
    // planner.
    return widget.pickDay == null
        ? screen
        : UpScope(onUp: () => _upToPlanner(widget.pickDay!), child: screen);
  }
}

class _Results extends ConsumerWidget {
  const _Results({
    required this.query,
    required this.onChange,
    required this.pickDay,
  });

  final RecipeQuery query;
  final CalendarDay? pickDay;
  final void Function(RecipeQuery query) onChange;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = searchResultsProvider(query);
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
                    Expanded(
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          l10n.searchResultCount(results.totalCount),
                          style: t.label.copyWith(color: t.ink),
                        ),
                      ),
                    ),
                    _SortButton(query: query, onChange: onChange),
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
              Text(
                l10n.searchSortButton(query.effectiveSort.name),
                style: t.caption.copyWith(color: t.inkMuted),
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
