import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/failures.dart';
import '../../design/components/buttons.dart';
import '../../design/components/filter_chips.dart';
import '../../design/components/search_field.dart';
import '../../design/design.dart';
import '../../domain/models/diet.dart';
import '../../domain/models/food.dart';
import '../../domain/services/text_match.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/loading_indicator.dart';
import '../common/offline_disabled.dart';
import '../common/up_scope.dart';
import 'diet_name.dart';
import 'food_diets_providers.dart';

/// Where [FoodDietsScreen] is, below the settings.
const foodDietsPath = '/settings/diet';

/// Classifies the ingredients of the space's recipes as vegan, vegetarian or
/// neither, for the search. Opened from the settings and from a search that
/// left out unclear recipes.
class FoodDietsScreen extends ConsumerStatefulWidget {
  const FoodDietsScreen({super.key});

  @override
  ConsumerState<FoodDietsScreen> createState() => _FoodDietsScreenState();
}

class _FoodDietsScreenState extends ConsumerState<FoodDietsScreen> {
  final _text = TextEditingController();
  var _all = false;

  /// Foods classified one by one since the list was opened, with what they
  /// were before. They stay where they are, so nothing moves under the finger
  /// and a wrong tap can be corrected.
  final _justDone = <int, Diet?>{};

  /// The group whose suggestions are being accepted.
  Diet? _accepting;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _showAll(bool all) => setState(() {
    _all = all;
    _justDone.clear();
  });

  Future<void> _save(Future<void> Function() save) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = context.l10n.dietFailed;
    try {
      await save();
    } on Failure {
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _classify(Food food, Diet diet) {
    _justDone.putIfAbsent(food.id, () => food.diet);
    unawaited(
      _save(
        () => ref
            .read(foodDietsProvider.notifier)
            // Tapping the chosen one again takes it away.
            .classify(food, food.diet == diet ? null : diet),
      ),
    );
  }

  /// Accepts what is suggested for [foods], all of them as [diet]. They leave
  /// the list of open ones at once.
  void _accept(Diet diet, List<Food> foods) {
    setState(() => _accepting = diet);
    unawaited(
      _save(
        () => ref.read(foodDietsProvider.notifier).acceptSuggestions(foods),
      ),
    );
  }

  void _leave() => context.canPop() ? context.pop() : context.go('/settings');

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final foods = ref.watch(foodDietsProvider);
    return UpScope(
      onUp: () => context.go('/settings'),
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: t.sizeWide),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      t.space5,
                      t.space3,
                      t.space5,
                      t.space2,
                    ),
                    child: Row(
                      children: [
                        RoundIconButton(
                          icon: Icons.arrow_back_rounded,
                          label: l10n.back,
                          onPressed: _leave,
                        ),
                        SizedBox(width: t.space3),
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              l10n.dietTitle,
                              style: t.titleL.copyWith(color: t.ink),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: switch (foods) {
                      AsyncValue(:final value?) => _list(context, value),
                      // Tandoor answers 403 for an invalid token too, but then
                      // the app logs out.
                      AsyncError(
                        error: UnauthorizedFailure(),
                        isLoading: false,
                      ) =>
                        Padding(
                          padding: EdgeInsets.all(t.space5),
                          child: Text(
                            l10n.dietGuest,
                            style: t.body.copyWith(color: t.ink),
                          ),
                        ),
                      AsyncError(:final error, isLoading: false) => FailureView(
                        error: error,
                        onRetry: () => ref.invalidate(foodDietsProvider),
                      ),
                      _ => const LoadingIndicator(),
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _list(BuildContext context, FoodDietList list) {
    final t = context.tokens;
    final l10n = context.l10n;
    final text = TextMatcher(_text.text);
    // The open ones by suggestion, all by what they are; `null` is the group
    // without either.
    final groups = <Diet?, List<Food>>{
      if (_all) null: [],
      for (final diet in Diet.values) diet: [],
      if (!_all) null: [],
    };
    for (final food in list.foods) {
      final done = _justDone.containsKey(food.id);
      if (!_all && food.diet != null && !done) continue;
      if (!text.food(food)) continue;
      final group = _all
          ? (done ? _justDone[food.id] : food.diet)
          : list.suggestions[food.id];
      groups[group]!.add(food);
    }
    groups.removeWhere((_, foods) => foods.isEmpty);
    final side = EdgeInsets.symmetric(horizontal: t.space5);
    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: side,
          sliver: SliverToBoxAdapter(child: _header(context, list)),
        ),
        if (groups.isEmpty)
          SliverPadding(
            padding: side.copyWith(top: t.space6, bottom: t.space6),
            sliver: SliverToBoxAdapter(
              child: Text(
                list.foods.isEmpty
                    ? l10n.dietNoFoods
                    : text.isEmpty
                    ? l10n.dietNoneOpen
                    : l10n.dietNoneFound,
                textAlign: TextAlign.center,
                style: t.body.copyWith(color: t.inkMuted),
              ),
            ),
          ),
        for (final MapEntry(key: diet, value: foods) in groups.entries)
          SliverMainAxisGroup(
            key: ValueKey((_all, diet)),
            slivers: [
              PinnedHeaderSliver(child: _groupHeader(list, diet, foods)),
              SliverPadding(
                padding: side.copyWith(bottom: t.space5),
                sliver: SliverList.builder(
                  itemCount: foods.length,
                  itemBuilder: (context, index) {
                    final food = foods[index];
                    return _FoodRow(
                      key: ValueKey(food.id),
                      food: food,
                      // The heading says it for the open ones.
                      suggestion: _all && food.diet == null
                          ? list.suggestions[food.id]
                          : null,
                      enabled: list.progress == null,
                      onClassify: (diet) => _classify(food, diet),
                    );
                  },
                ),
              ),
            ],
          ),
        SliverPadding(
          padding: EdgeInsets.only(
            bottom: t.space6 + MediaQuery.paddingOf(context).bottom,
          ),
        ),
      ],
    );
  }

  /// What the [foods] below are or likely are, and the button to accept that.
  Widget _groupHeader(FoodDietList list, Diet? diet, List<Food> foods) {
    final t = context.tokens;
    final l10n = context.l10n;
    final name = switch (diet) {
      null => _all ? l10n.dietShowOpen : l10n.dietNoSuggestion,
      Diet.neither => l10n.dietGroupNeither,
      final diet => dietName(l10n, diet),
    };
    final acceptable = [
      if (!_all && diet != null)
        for (final food in foods)
          if (food.diet == null) food,
    ];
    final progress = _accepting == diet ? list.progress : null;
    return ColoredBox(
      color: t.bg,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: t.space5, vertical: t.space2),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: t.space3,
          runSpacing: t.space2,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.dietGroup(name, foods.length),
                style: t.titleS.copyWith(color: t.ink),
              ),
            ),
            if (diet != null && acceptable.isNotEmpty)
              OfflineDisabled(
                builder: (context, enabled) => PillButton(
                  label: progress == null
                      ? l10n.dietApplyGroup
                      : l10n.dietApplying(progress.done, progress.total),
                  icon: Icons.done_all_rounded,
                  compact: true,
                  onPressed: enabled && list.progress == null
                      ? () => _accept(diet, acceptable)
                      : null,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context, FoodDietList list) {
    final t = context.tokens;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.dietBody, style: t.body.copyWith(color: t.inkMuted)),
        SizedBox(height: t.space4),
        Semantics(
          liveRegion: true,
          child: Text(
            l10n.dietOpenCount(list.open.length),
            style: t.titleS.copyWith(color: t.ink),
          ),
        ),
        SizedBox(height: t.space3),
        SearchField(
          controller: _text,
          label: l10n.dietSearchLabel,
          hint: l10n.dietSearchHint,
          clearLabel: l10n.searchClear,
          onChanged: (_) => setState(() {}),
        ),
        SizedBox(height: t.space2),
        Wrap(
          spacing: t.space2,
          children: [
            ChoiceFilterChip(
              label: l10n.dietShowOpen,
              selected: !_all,
              onSelected: () => _showAll(false),
            ),
            ChoiceFilterChip(
              label: l10n.dietShowAll,
              selected: _all,
              onSelected: () => _showAll(true),
            ),
          ],
        ),
        SizedBox(height: t.space3),
      ],
    );
  }
}

/// An ingredient, what it likely is if [suggestion] is given, and the choices.
class _FoodRow extends StatelessWidget {
  const _FoodRow({
    super.key,
    required this.food,
    required this.suggestion,
    required this.enabled,
    required this.onClassify,
  });

  final Food food;
  final Diet? suggestion;

  /// Not while all suggestions are being accepted.
  final bool enabled;
  final void Function(Diet diet) onClassify;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: t.space2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(food.name, style: t.label.copyWith(color: t.ink)),
            if (suggestion case final diet?)
              Text(
                l10n.dietSuggestion(
                  diet == Diet.neither
                      ? l10n.dietGroupNeither
                      : dietName(l10n, diet),
                ),
                style: t.caption.copyWith(color: t.inkMuted),
              ),
            OfflineDisabled(
              builder: (context, online) => Wrap(
                spacing: t.space2,
                children: [
                  for (final diet in Diet.values)
                    ChoiceFilterChip(
                      label: dietName(l10n, diet),
                      selected: food.diet == diet,
                      onSelected: online && enabled
                          ? () => onClassify(diet)
                          : null,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
