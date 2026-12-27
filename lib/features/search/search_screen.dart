import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/platform_providers.dart';
import '../../design/components/buttons.dart';
import '../../design/components/search_field.dart';
import '../../design/design.dart';
import '../../domain/models/calendar_day.dart';
import '../../domain/models/recipe_query.dart';
import '../../l10n/l10n.dart';
import '../common/up_scope.dart';
import '../editor/import_screen.dart';
import '../planner/week_labels.dart';
import 'history_filters.dart';
import 'ingredient_filters.dart';
import 'saved_filters.dart';
import 'search_handoff.dart';
import 'search_location.dart';
import 'search_providers.dart';
import 'search_results.dart';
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
                            child: SearchResultsView(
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
