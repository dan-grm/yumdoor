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

  /// Foods classified one by one since the open ones were listed. They stay in the list,
  /// so nothing moves under the finger and a wrong tap can be corrected.
  final _justDone = <int>{};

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
    _justDone.add(food.id);
    unawaited(
      _save(
        () => ref
            .read(foodDietsProvider.notifier)
            // Tapping the chosen one again takes it away.
            .classify(food, food.diet == diet ? null : diet),
      ),
    );
  }

  /// These leave the list of open ones at once, so what is left to decide
  /// isn't buried below them.
  void _accept(List<Food> foods) {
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
    final shown = [
      for (final food in list.foods)
        if ((_all || food.diet == null || _justDone.contains(food.id)) &&
            text.food(food))
          food,
    ];
    final acceptable = [
      for (final food in shown)
        if (food.diet == null && list.suggestions.containsKey(food.id)) food,
    ];
    return ListView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        t.space5,
        0,
        t.space5,
        t.space6 + MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: 1 + (shown.isEmpty ? 1 : shown.length),
      itemBuilder: (context, index) {
        if (index == 0) return _header(context, list, acceptable);
        if (shown.isEmpty) {
          return Padding(
            padding: EdgeInsets.symmetric(vertical: t.space6),
            child: Text(
              list.foods.isEmpty
                  ? l10n.dietNoFoods
                  : text.isEmpty
                  ? l10n.dietNoneOpen
                  : l10n.dietNoneFound,
              textAlign: TextAlign.center,
              style: t.body.copyWith(color: t.inkMuted),
            ),
          );
        }
        final food = shown[index - 1];
        return _FoodRow(
          key: ValueKey(food.id),
          food: food,
          suggestion: list.suggestions[food.id],
          enabled: list.progress == null,
          onClassify: (diet) => _classify(food, diet),
        );
      },
    );
  }

  Widget _header(
    BuildContext context,
    FoodDietList list,
    List<Food> acceptable,
  ) {
    final t = context.tokens;
    final l10n = context.l10n;
    final progress = list.progress;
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
        if (progress != null || acceptable.isNotEmpty) ...[
          SizedBox(height: t.space3),
          OfflineDisabled(
            builder: (context, enabled) => PillButton(
              label: progress == null
                  ? l10n.dietApply(acceptable.length)
                  : l10n.dietApplying(progress.done, progress.total),
              icon: Icons.done_all_rounded,
              compact: true,
              onPressed: enabled && progress == null
                  ? () => _accept(acceptable)
                  : null,
            ),
          ),
        ],
        SizedBox(height: t.space3),
      ],
    );
  }
}

/// An ingredient, what it likely is, and the choices.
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
            if (food.diet == null)
              Text(switch (suggestion) {
                final diet? => l10n.dietSuggestion(dietName(l10n, diet)),
                null => l10n.dietNoSuggestion,
              }, style: t.caption.copyWith(color: t.inkMuted)),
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
