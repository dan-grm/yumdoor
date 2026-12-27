import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/offline.dart';
import '../../app/platform_providers.dart';
import '../../app/repository_providers.dart';
import '../../core/failures.dart';
import '../../design/components/buttons.dart';
import '../../design/components/ingredient_row.dart';
import '../../design/components/servings_picker.dart';
import '../../design/design.dart';
import '../../domain/models/calendar_day.dart';
import '../../domain/models/meal_plan.dart';
import '../../domain/models/meal_type.dart';
import '../../domain/models/recipe.dart';
import '../../domain/services/meal_kind.dart';
import '../../domain/services/recipe_shopping.dart';
import '../../domain/services/scaling_service.dart';
import '../../domain/services/week_plan.dart';
import '../../l10n/formatting.dart';
import '../../l10n/l10n.dart';
import '../common/app_sheet.dart';
import '../common/failure_view.dart';
import '../common/offline_disabled.dart';
import '../recipe/ingredient_lines.dart';
import '../recipe/recipe_providers.dart';
import 'meal_type_picker.dart';
import 'planner_providers.dart';
import 'week_labels.dart';

/// How long the planner's snackbars stay: Flutter's default, and twice that
/// for failures, to read why.
const plannerSnackBarDuration = Duration(seconds: 4);
const plannerFailureSnackBarDuration = Duration(seconds: 8);

/// Opens the [PlanSheet] for the recipe [recipeId] and, once a plan is
/// saved, confirms it in a snackbar with a way to the planner. Completes
/// when the sheet is closed, with whether a plan was saved; the planner's
/// weeks reload on their own.
///
/// [servings] is where the servings start, usually what the recipe screen
/// shows, counted in [servingsText] ("Stück") if the recipe has one; [day]
/// presets the day (today if `null`).
Future<bool> showPlanSheet(
  BuildContext context, {
  required int recipeId,
  required String recipeName,
  required int servings,
  String servingsText = '',
  CalendarDay? day,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final router = GoRouter.of(context);
  final clock = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(clockProvider);

  // Confirms through the messenger, which outlives the sheet and the screen
  // that opened it: a sheet that is dragged away while saving still reports
  // how it went.
  var saved = false;
  void confirm(PlanSheetResult result) {
    saved = true;
    if (!messenger.mounted) return;
    final context = messenger.context;
    final l10n = context.l10n;
    final plan = result.plan;
    final day = dayLabel(context, plan.fromDay);
    final failure = result.shoppingFailure;
    messenger.showSnackBar(
      SnackBar(
        content: Text(switch (failure) {
          final failure? => l10n.planSavedShoppingFailed(
            day,
            failureMessage(context, failure),
          ),
          null when result.addedToShopping => l10n.planSavedWithShopping(day),
          null => l10n.planSaved(day),
        }),
        // With an action, a snackbar would stay until it is closed.
        persist: false,
        duration: failure == null
            ? plannerSnackBarDuration
            : plannerFailureSnackBarDuration,
        action: SnackBarAction(
          label: l10n.planSavedOpen,
          onPressed: () => router.go(
            plannerLocation(context, plan.fromDay, CalendarDay.of(clock())),
          ),
        ),
      ),
    );
  }

  void reportFailure(Failure failure) {
    if (!messenger.mounted) return;
    final context = messenger.context;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          context.l10n.planSheetSaveFailed(failureMessage(context, failure)),
        ),
        duration: plannerFailureSnackBarDuration,
      ),
    );
  }

  await showPlannerSheet<void>(
    context,
    (context) => PlanSheet(
      recipeId: recipeId,
      recipeName: recipeName,
      servings: servings,
      servingsText: servingsText,
      day: day,
      onSaved: confirm,
      onFailedAfterClose: reportFailure,
    ),
  );
  return saved;
}

/// Shows a bottom sheet of the planner, built by [builder], styled like the
/// [PlanSheet].
Future<T?> showPlannerSheet<T>(BuildContext context, WidgetBuilder builder) =>
    showAppSheet<T>(context, builder: builder);

/// What the [PlanSheet] saved.
class PlanSheetResult {
  const PlanSheetResult({
    required this.plan,
    this.addedToShopping = false,
    this.shoppingFailure,
  });

  final MealPlan plan;

  /// Whether the missing ingredients were put on the shopping list.
  final bool addedToShopping;

  /// Why they couldn't be, though the user asked for it; the plan is saved
  /// all the same.
  final Failure? shoppingFailure;
}

/// The sheet that plans a recipe (mockup 11-einplanen): a day of a week, a
/// meal type of the space, servings, and whether to put what's missing on
/// the shopping list. Once the plan is saved, it calls [onSaved] and closes.
///
/// The parts (the [PlanDayPicker], the meal types with [MealTypePicker] and
/// the servings) don't depend on creating a plan, so editing one can reuse
/// them.
class PlanSheet extends ConsumerStatefulWidget {
  const PlanSheet({
    super.key,
    required this.recipeId,
    required this.recipeName,
    required this.servings,
    this.servingsText = '',
    this.day,
    required this.onSaved,
    this.onFailedAfterClose,
  });

  final int recipeId;
  final String recipeName;

  /// The servings to start with.
  final int servings;

  /// The recipe's own word for servings ("Stück"), empty if it has none.
  final String servingsText;

  /// The day to start with; today if `null`.
  final CalendarDay? day;

  /// Called once the plan is saved, also if the sheet was closed meanwhile.
  final ValueChanged<PlanSheetResult> onSaved;

  /// Called if saving fails after the sheet was closed, so the failure can
  /// still be reported; while it is open, the sheet shows it.
  final ValueChanged<Failure>? onFailedAfterClose;

  @override
  ConsumerState<PlanSheet> createState() => _PlanSheetState();
}

/// The most servings a plan can have; Tandoor stores less than 10000.
const maxPlanServings = 9999;

class _PlanSheetState extends ConsumerState<PlanSheet> {
  late CalendarDay _day =
      widget.day ?? CalendarDay.of(ref.read(clockProvider)());
  late int _servings = widget.servings.clamp(1, maxPlanServings);

  /// The meal type the user chose here, `null` until they do.
  MealType? _mealType;
  late final String? _lastMealType = ref
      .read(planSheetChoicesProvider)
      .mealTypeName;
  late bool _addToShopping = ref.read(planSheetChoicesProvider).addToShopping;

  /// Ingredients that are usually at home, to buy all the same.
  final _alsoBuy = <int>{};

  bool _saving = false;
  String? _error;

  /// The meal type the user chose here, else the one of [types] to start with.
  MealType? _selectedType(List<MealType> types) =>
      _mealType ?? suggestedMealType(types, _lastMealType);

  /// Saves the plan and, if [shopping] has something to add, puts it on the
  /// shopping list. A failure of the plan keeps the sheet open to retry; a
  /// failure of the shopping list doesn't undo the plan.
  Future<void> _save(MealType mealType, RecipeShopping? shopping) async {
    // Read before the first await: the sheet may be dragged away meanwhile,
    // and the plan is saved and reported all the same.
    final container = ProviderScope.containerOf(context, listen: false);
    final mealPlans = ref.read(mealPlanRepositoryProvider);
    final mealTypes = ref.read(mealTypeRepositoryProvider);
    final recipes = ref.read(recipeRepositoryProvider);
    final shoppingList = ref.read(shoppingRepositoryProvider);
    final onSaved = widget.onSaved;
    final onFailedAfterClose = widget.onFailedAfterClose;
    final day = _day;
    final recipeId = widget.recipeId;
    final servings = _servings.toDouble();
    final shoppingChoice = _addToShopping;
    final addToShopping =
        shoppingChoice && shopping != null && !shopping.isEmpty;
    final alsoBuy = {..._alsoBuy};
    setState(() {
      _saving = true;
      _error = null;
    });

    final MealPlan plan;
    try {
      if (isUnsavedMealType(mealType)) {
        mealType = await mealTypes.create(mealType.name);
        container.invalidate(mealTypesProvider);
        // Trying again uses it.
        if (mounted) setState(() => _mealType = mealType);
      }
      plan = await mealPlans.create(
        NewMealPlan(
          recipeId: recipeId,
          servings: servings,
          day: day,
          mealType: mealType,
        ),
      );
    } on Failure catch (failure) {
      if (!mounted) {
        onFailedAfterClose?.call(failure);
        return;
      }
      setState(() {
        _saving = false;
        _error = context.l10n.planSheetSaveFailed(
          failureMessage(context, failure),
        );
      });
      return;
    }
    container
        .read(planSheetChoicesProvider.notifier)
        .remember(mealTypeName: mealType.name, addToShopping: shoppingChoice);

    var added = false;
    Failure? shoppingFailure;
    if (addToShopping) {
      try {
        // Freshly read: what is usually at home may have changed since the
        // recipe was opened.
        final recipe = await recipes.fetchRecipe(recipeId);
        added = !(await shoppingList.addRecipe(
          recipe,
          servings,
          mealPlanId: plan.id,
          ingredientIds: _toBuy(recipe, alsoBuy),
        )).isEmpty;
      } on Failure catch (failure) {
        shoppingFailure = failure;
      }
    }
    // After the shopping list, so the plans reload as on it.
    container.invalidate(weekPlansProvider);
    onSaved(
      PlanSheetResult(
        plan: plan,
        addedToShopping: added,
        shoppingFailure: shoppingFailure,
      ),
    );
    // Unless it was dragged away meanwhile; it may still be closing then.
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
      Navigator.of(context).pop();
    }
  }

  /// The ingredients of [recipe] that go on the list: those that aren't
  /// usually at home, and the ones [also] chosen.
  static Set<int> _toBuy(Recipe recipe, Set<int> also) => {
    for (final step in recipe.steps)
      for (final ingredient in step.ingredients)
        if (!(ingredient.food?.onHand ?? false) || also.contains(ingredient.id))
          ingredient.id,
  };

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final format = LocaleFormat.of(context);
    final today = CalendarDay.of(ref.watch(clockProvider)());
    final weekStart = startOfWeek(_day, firstWeekdayOf(context));
    final plans = ref.watch(weekPlansProvider(weekStart)).value?.plans;
    final mealTypes = ref.watch(mealTypesProvider);
    final mealType = switch (mealTypes.value) {
      final types? => _selectedType(mealTypeChoices(l10n, types)),
      null => null,
    };
    final recipe = ref.watch(recipeProvider(widget.recipeId));
    final shopping = switch (recipe.value) {
      final recipe? => buildRecipeShopping(
        recipe,
        servings: _servings,
        ingredientIds: _toBuy(recipe, _alsoBuy),
      ),
      null => null,
    };

    return PopScope(
      canPop: !_saving,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          top: false,
          // Nothing changes while saving: the plan is saved as it was.
          child: IgnorePointer(
            ignoring: _saving,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(t.space5, 0, t.space5, t.space4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.planSheetTitle,
                      style: t.titleM.copyWith(color: t.ink),
                    ),
                  ),
                  Text(
                    widget.recipeName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.body.copyWith(color: t.inkMuted),
                  ),
                  SizedBox(height: t.space4),
                  PlanDayPicker(
                    day: _day,
                    today: today,
                    plans: plans ?? const [],
                    onChanged: (day) => setState(() => _day = day),
                  ),
                  SizedBox(height: t.space4),
                  PlanSectionLabel(l10n.planSheetMealType),
                  SizedBox(height: t.space1),
                  MealTypePicker(
                    mealTypes: mealTypes,
                    selected: mealType,
                    onSelected: (type) => setState(() => _mealType = type),
                  ),
                  SizedBox(height: t.space3),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.planSheetServings,
                          style: t.label.copyWith(color: t.ink),
                        ),
                      ),
                      ServingsPicker(
                        servings: _servings,
                        max: maxPlanServings,
                        label: widget.servingsText.trim().isEmpty
                            ? format.integer(_servings)
                            : servingsLabel(
                                context,
                                _servings,
                                widget.servingsText,
                              ),
                        onChanged: (value) => setState(() => _servings = value),
                      ),
                    ],
                  ),
                  SizedBox(height: t.space3),
                  Divider(height: 1, thickness: 1, color: t.line),
                  _ShoppingSwitch(
                    recipe: recipe,
                    shopping: shopping,
                    value: _addToShopping,
                    onChanged: (value) =>
                        setState(() => _addToShopping = value),
                  ),
                  if (recipe.value case final recipe? when _addToShopping)
                    _UsuallyAtHome(
                      recipe: recipe,
                      servings: _servings,
                      selected: _alsoBuy,
                      onToggle: (id) => setState(
                        () => _alsoBuy.contains(id)
                            ? _alsoBuy.remove(id)
                            : _alsoBuy.add(id),
                      ),
                    ),
                  Row(
                    children: [
                      Icon(
                        Icons.people_outline_rounded,
                        size: t.label.fontSize! + t.space1,
                        color: t.inkMuted,
                      ),
                      SizedBox(width: t.space2),
                      Expanded(
                        child: Text(
                          l10n.planSharedWithHousehold,
                          style: t.caption.copyWith(color: t.inkMuted),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: t.space4),
                  if (_error case final error?) ...[
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        error,
                        style: t.caption.copyWith(color: t.danger),
                      ),
                    ),
                    SizedBox(height: t.space2),
                  ],
                  OfflineDisabled(
                    builder: (context, enabled) => PillButton(
                      label: _submitLabel(context, today),
                      onPressed: enabled && !_saving && mealType != null
                          ? () => _save(mealType, shopping)
                          : null,
                    ),
                  ),
                  if (ref.watch(isOfflineProvider)) ...[
                    SizedBox(height: t.space2),
                    Text(
                      l10n.offlineWriteDisabled,
                      style: t.caption.copyWith(color: t.inkMuted),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// "Für heute einplanen", the weekday within the next week, else the
  /// date.
  String _submitLabel(BuildContext context, CalendarDay today) {
    final l10n = context.l10n;
    final format = LocaleFormat.of(context);
    final date = _day.atLocalTime();
    final ahead = _day.differenceInDays(today);
    if (ahead == 0) return l10n.planSheetSubmitToday;
    if (ahead > 0 && ahead < daysInWeek) {
      return l10n.planSheetSubmit(format.weekdayLong(date));
    }
    return l10n.planSheetSubmit(
      l10n.planDayLabel(format.weekdayShort(date), format.dayMonth(date)),
    );
  }
}

/// A section label in the plan sheet: "TAG", "MAHLZEIT".
class PlanSectionLabel extends StatelessWidget {
  const PlanSectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      header: true,
      child: Text(
        text.toUpperCase(),
        style: t.overline.copyWith(color: t.inkMuted),
      ),
    );
  }
}

/// The days of the week that holds [day], one of them chosen, with buttons
/// for the weeks before and after. Going to another week moves [day] by a
/// week. Days with [plans] on them get a dot.
class PlanDayPicker extends StatelessWidget {
  const PlanDayPicker({
    super.key,
    required this.day,
    required this.today,
    required this.plans,
    required this.onChanged,
  });

  final CalendarDay day;
  final CalendarDay today;

  /// Plans on the days shown, to mark the days that have some.
  final List<MealPlan> plans;
  final ValueChanged<CalendarDay> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final start = startOfWeek(day, firstWeekdayOf(context));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            PlanSectionLabel(l10n.planSheetDay),
            SizedBox(width: t.space3),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  weekRangeLabel(context, start, today),
                  textAlign: TextAlign.end,
                  style: t.caption.copyWith(color: t.inkMuted),
                ),
              ),
            ),
            SizedBox(width: t.space2),
            RoundIconButton(
              icon: Icons.chevron_left_rounded,
              label: l10n.planWeekPrevious,
              outlined: true,
              onPressed: () => onChanged(day.addDays(-daysInWeek)),
            ),
            SizedBox(width: t.space1),
            RoundIconButton(
              icon: Icons.chevron_right_rounded,
              label: l10n.planWeekNext,
              outlined: true,
              onPressed: () => onChanged(day.addDays(daysInWeek)),
            ),
          ],
        ),
        SizedBox(height: t.space2),
        Row(
          spacing: t.space1,
          children: [
            for (var i = 0; i < daysInWeek; i++)
              Expanded(
                child: _DayButton(
                  day: start.addDays(i),
                  selected: start.addDays(i) == day,
                  hasPlans: plans.any((plan) => plan.isOn(start.addDays(i))),
                  onTap: () => onChanged(start.addDays(i)),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _DayButton extends StatelessWidget {
  const _DayButton({
    required this.day,
    required this.selected,
    required this.hasPlans,
    required this.onTap,
  });

  final CalendarDay day;
  final bool selected;
  final bool hasPlans;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final format = LocaleFormat.of(context);
    final label = dayLabel(context, day);
    return Semantics(
      button: true,
      selected: selected,
      checked: selected,
      inMutuallyExclusiveGroup: true,
      label: hasPlans ? context.l10n.planSheetDayHasPlans(label) : label,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected ? t.sage : t.bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.radiusM),
          side: selected ? BorderSide.none : BorderSide(color: t.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            // Taller with large text.
            constraints: BoxConstraints(minHeight: t.sizeTouch + t.space4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  format.weekdayShort(day.atLocalTime()),
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: t.caption.copyWith(
                    color: selected ? t.onSage : t.inkMuted,
                  ),
                ),
                Text(
                  format.integer(day.day),
                  style: t.titleS.copyWith(color: selected ? t.onSage : t.ink),
                ),
                SizedBox.square(
                  dimension: t.space1,
                  child: hasPlans
                      ? DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: selected ? t.onSage : t.sage,
                          ),
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The ingredients of [recipe] that are usually at home, to choose the ones to
/// buy all the same; nothing if there are none.
class _UsuallyAtHome extends StatelessWidget {
  const _UsuallyAtHome({
    required this.recipe,
    required this.servings,
    required this.selected,
    required this.onToggle,
  });

  final Recipe recipe;
  final int servings;

  /// The ids of the chosen ingredients.
  final Set<int> selected;
  final ValueChanged<int> onToggle;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final format = LocaleFormat.of(context);
    final scaling = ScalingService(
      recipeServings: recipe.servings,
      servings: servings,
    );
    final ingredients = [
      for (final section in shoppableSections(recipe.steps))
        for (final ingredient in section.ingredients)
          if (ingredient.food?.onHand ?? false) ingredient,
    ];
    if (ingredients.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.l10n.staplesTitle,
          style: t.caption.copyWith(color: t.inkMuted),
        ),
        for (final ingredient in ingredients)
          if (scaling.scale(ingredient) case final line)
            IngredientRow(
              name: line.name,
              note: line.note,
              amount: ingredientAmount(format, line),
              selected: selected.contains(ingredient.id),
              toggleLabel: line.name,
              onToggle: () => onToggle(ingredient.id),
            ),
        SizedBox(height: t.space2),
      ],
    );
  }
}

/// "Fehlendes auf die Einkaufsliste" with how many ingredients are missing.
/// Disabled, and off, while there is nothing to add.
class _ShoppingSwitch extends StatelessWidget {
  const _ShoppingSwitch({
    required this.recipe,
    required this.shopping,
    required this.value,
    required this.onChanged,
  });

  final AsyncValue<Recipe> recipe;

  /// What would go on the list, `null` until the recipe is loaded.
  final RecipeShopping? shopping;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final shopping = this.shopping;
    final total = shopping == null
        ? 0
        : shopping.neededCount + shopping.onHandCount;
    final String? detail = switch (shopping) {
      _ when recipe.hasError && shopping == null =>
        l10n.planSheetIngredientsFailed,
      null => null,
      _ when total == 0 => l10n.planSheetNoIngredients,
      RecipeShopping(isEmpty: true) => l10n.planSheetNothingMissing,
      RecipeShopping(:final neededCount) => l10n.planSheetMissing(
        neededCount,
        total,
      ),
    };
    // With everything usually at home, there is still something to choose.
    final enabled = shopping != null && total > 0;
    return SwitchListTile(
      value: enabled && value,
      onChanged: enabled ? onChanged : null,
      title: Text(
        l10n.planSheetAddMissing,
        style: t.label.copyWith(color: t.ink),
      ),
      subtitle: detail == null
          ? null
          : Text(detail, style: t.caption.copyWith(color: t.inkMuted)),
      contentPadding: EdgeInsets.zero,
      activeThumbColor: t.onSage,
      activeTrackColor: t.sage,
    );
  }
}
