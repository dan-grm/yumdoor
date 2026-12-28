import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/offline.dart';
import '../../app/platform_providers.dart';
import '../../design/components/buttons.dart';
import '../../design/components/search_field.dart';
import '../../design/design.dart';
import '../../domain/models/calendar_day.dart';
import '../../domain/models/meal_plan.dart';
import '../../domain/models/recipe_query.dart';
import '../../domain/services/recipe_shopping.dart';
import '../../domain/services/week_plan.dart';
import '../../l10n/formatting.dart';
import '../../l10n/l10n.dart';
import '../books/book_providers.dart';
import '../common/failure_view.dart';
import '../common/loading_indicator.dart';
import '../common/offline_as_of.dart';
import '../common/offline_disabled.dart';
import '../common/recipe_image.dart';
import '../common/user_avatar.dart';
import '../cooking/cooking_screen.dart';
import '../editor/import_screen.dart';
import '../planner/planner_providers.dart';
import '../planner/week_labels.dart';
import '../recipe/ingredient_lines.dart';
import '../recipe/recipe_screen.dart';
import '../recommendations/recommendation_providers.dart';
import '../recommendations/season_providers.dart';
import '../recommendations/seasonal_providers.dart';
import '../search/search_handoff.dart';
import '../search/search_location.dart';
import '../settings/settings_providers.dart';
import '../settings/settings_screen.dart';
import '../shell/app_shell.dart';
import 'activity_section.dart';
import 'books_section.dart';
import 'home_providers.dart';
import 'recommendation_section.dart';
import 'seasonal_section.dart';

/// The start screen (mockup 02-start, order as decided in #223): a greeting,
/// today's date, a search bar that opens the search tab, what is planned for
/// today, recipe books, suggestions and what is in season. The next meal ([todaysMeals]) is shown large, with
/// buttons that open its recipe and cooking mode for the planned servings;
/// the day's other meals are listed below it.
///
/// Today's plans come from the week the planner shows, so offline they come
/// from the same cache, with the time they were loaded.
///
/// The tab stays open in the background, so the screen follows the clock
/// (greeting, day, next meal) once a minute, and counts what is missing
/// again each time it is shown: the shopping list may have changed what is
/// on hand.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late final Timer _clockTimer;

  /// Whether the tab was shown at the last change of dependencies.
  bool? _shown;

  /// Whether the activity section has been shown. It then stays, also while
  /// suggestions load for the first time after a start offline.
  var _activityShown = false;

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Hidden tabs have their tickers off (TabStack).
    final shown = TickerMode.valuesOf(context).enabled;
    if (shown && _shown == false) {
      // Not while building.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        // Plans may have changed on another device, on-hand foods on the
        // shopping list.
        ref
          ..invalidate(weekPlansProvider)
          ..invalidate(plannedRecipeProvider)
          ..invalidate(othersActivityProvider)
          ..invalidate(userPicturesProvider)
          ..invalidate(currentAccountProvider)
          ..invalidate(booksProvider)
          ..invalidate(bookCoversProvider)
          ..invalidate(bookRecipeCountProvider);
      });
    }
    _shown = shown;
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final now = ref.watch(clockProvider)();
    final today = CalendarDay.of(now);
    final week = startOfWeek(today, firstWeekdayOf(context));
    final plans = ref.watch(weekPlansProvider(week));

    Future<void> refresh() async {
      // Foods and keywords created since may be in season.
      ref.read(seasonResolverProvider).forget();
      ref
        ..invalidate(seasonMonthProvider)
        ..invalidate(weekPlansProvider(week))
        ..invalidate(plannedRecipeProvider)
        ..invalidate(recommendationsProvider(today))
        ..invalidate(seasonalRecipesProvider(today))
        ..invalidate(othersActivityProvider)
        ..invalidate(userPicturesProvider)
        ..invalidate(currentAccountProvider)
        ..invalidate(booksProvider)
        ..invalidate(bookCoversProvider)
        ..invalidate(bookRecipeCountProvider);
      try {
        await Future.wait([
          ref.read(weekPlansProvider(week).future),
          ref.read(othersActivityProvider.future),
          ref.read(booksProvider.future),
        ]);
      } on Object {
        // The screen shows the failure.
      }
    }

    final List<Widget> content = switch (plans) {
      AsyncData(:final value) => [
        if (value.cachedAt case final cachedAt?) ...[
          OfflineAsOf(cachedAt: cachedAt, now: now),
          SizedBox(height: t.space3),
        ],
        ..._today(todaysMeals(value.plans, now), today),
      ],
      AsyncError(:final error) => [
        FailureView(
          error: error,
          onRetry: () => ref.invalidate(weekPlansProvider(week)),
        ),
      ],
      _ => [
        Padding(
          padding: EdgeInsets.all(t.space6),
          child: const LoadingIndicator(),
        ),
      ],
    };

    // All load at once, but each shows only once what is above it has its
    // final height, so nothing on the screen moves.
    bool settled(AsyncValue<Object?> value) => value.hasValue || value.hasError;
    final showBooks = settled(plans);
    final showSuggestions = settled(ref.watch(booksProvider)) && showBooks;
    ref.watch(othersActivityProvider);
    final offline = ref.watch(isOfflineProvider);
    final showSeasonal =
        !offline &&
        settled(ref.watch(recommendationsProvider(today))) &&
        showSuggestions;
    final showActivity = _activityShown |= offline
        ? showSuggestions
        : settled(ref.watch(seasonalRecipesProvider(today))) && showSeasonal;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: refresh,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // On wide layouts, a column in the middle.
              final side = max(
                t.space5,
                (constraints.maxWidth - t.sizeWide) / 2,
              );
              Widget inset(Widget child) => Padding(
                padding: EdgeInsets.symmetric(horizontal: side),
                child: child,
              );
              return ListView(
                padding: EdgeInsets.only(top: t.space3, bottom: t.space6),
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SearchFlightFade(
                        place: SearchBarPlace.home,
                        child: inset(_Header(now: now)),
                      ),
                      SizedBox(height: t.space4),
                      inset(
                        SearchBarSlot(
                          place: SearchBarPlace.home,
                          child: SearchBarButton(
                            label: context.l10n.searchFieldLabel,
                            hint: context.l10n.homeSearch,
                            onPressed: _openSearch,
                          ),
                        ),
                      ),
                      SearchFlightFade(
                        place: SearchBarPlace.home,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(height: t.space5),
                            ...content.map(inset),
                            if (showBooks) ...[
                              SizedBox(height: t.space5),
                              BooksSection(side: side),
                            ],
                            if (showSuggestions) ...[
                              SizedBox(height: t.space5),
                              RecommendationSection(today: today, side: side),
                            ],
                            if (showSeasonal)
                              SeasonalSection(
                                today: today,
                                side: side,
                                space: t.space5,
                              ),
                            if (showActivity) ...[
                              SizedBox(height: t.space6),
                              inset(ActivitySection(now: now)),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// Opens the search tab as the user left it, with the keyboard, the bar
  /// moving there.
  void _openSearch() {
    SearchHandoff.maybeOf(context)?.toSearch();
    if (StatefulNavigationShell.maybeOf(context) case final shell?) {
      shell.goBranch(searchBranch);
    } else {
      context.go(searchPath);
    }
  }

  List<Widget> _today(TodaysMeals? meals, CalendarDay today) {
    final t = context.tokens;
    if (meals == null) return [_NothingPlanned(today: today)];
    return [
      _NextMealCard(plan: meals.next),
      if (meals.others.isNotEmpty) ...[
        SizedBox(height: t.space5),
        Semantics(
          header: true,
          child: Text(
            context.l10n.homeAlsoToday,
            style: t.titleS.copyWith(color: t.ink),
          ),
        ),
        for (final plan in meals.others) ...[
          SizedBox(height: t.space2),
          _OtherMeal(plan: plan),
        ],
      ],
    ];
  }
}

/// The greeting for the time of day, today's date, the button to add a recipe
/// and the profile button that opens the settings.
class _Header extends StatelessWidget {
  const _Header({required this.now});

  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final format = LocaleFormat.of(context);
    final greeting = switch (now.hour) {
      >= 5 && < 11 => l10n.homeGreetingMorning,
      >= 11 && < 18 => l10n.homeGreetingDay,
      _ => l10n.homeGreetingEvening,
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(greeting, style: t.titleL.copyWith(color: t.ink)),
              ),
              Text(
                l10n.homeDate(
                  format.weekdayLong(now),
                  format.dayMonthLong(now),
                ),
                style: t.body.copyWith(color: t.inkMuted),
              ),
            ],
          ),
        ),
        SizedBox(width: t.space3),
        const AddRecipeButton(),
        SizedBox(width: t.space2),
        const _SettingsButton(),
      ],
    );
  }
}

/// The user's picture, leading to the settings.
class _SettingsButton extends ConsumerWidget {
  const _SettingsButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final account = ref.watch(currentAccountProvider).value;
    return Tooltip(
      message: context.l10n.settingsTitle,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: context.l10n.settingsTitle,
        child: InkResponse(
          radius: t.sizeTouch / 2,
          onTap: () => unawaited(context.push(settingsPath)),
          // As much space as the button next to it takes.
          child: SizedBox.square(
            dimension: kMinInteractiveDimension,
            child: Center(
              child: UserAvatar(
                userId: account?.id,
                name: account?.name ?? '',
                size: t.sizeTouch,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A card on the start screen: `surface` with a `line` border.
class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(t.radiusL),
        border: Border.all(color: t.line),
      ),
      child: Padding(padding: EdgeInsets.all(t.space5), child: child),
    );
  }
}

/// The recipe's image, or a placeholder for a plan without one.
class _PlanImage extends StatelessWidget {
  const _PlanImage({required this.plan, required this.size});

  final MealPlan plan;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final recipe = plan.recipe;
    return ClipRRect(
      borderRadius: BorderRadius.circular(t.radiusM),
      child: SizedBox.square(
        dimension: size,
        child: ColoredBox(
          color: t.sageSoft,
          child: RecipeImage(
            url: recipe?.image,
            placeholder: Center(
              child: Icon(
                recipe == null
                    ? Icons.edit_note_rounded
                    : Icons.soup_kitchen_outlined,
                size: size / 2,
                color: t.sage,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Today's next meal: "Heute · Abendessen", the planned servings, the
/// recipe with its time and what is missing, and buttons to view and cook
/// it for the planned servings. A plan without a recipe shows its title.
class _NextMealCard extends ConsumerWidget {
  const _NextMealCard({required this.plan});

  final MealPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final recipe = plan.recipe;
    final servings = plan.wholeServings;

    final String? missing;
    final bool hasSteps;
    if (recipe == null) {
      missing = null;
      hasSteps = false;
    } else {
      final loaded = ref.watch(plannedRecipeProvider(recipe.id));
      final full = loaded.value;
      // While it loads, cooking mode can load it itself; if it can't be
      // loaded, cooking mode couldn't either.
      hasSteps = switch (loaded) {
        AsyncValue(value: final full?) => full.steps.isNotEmpty,
        AsyncError() => false,
        _ => true,
      };
      missing = switch (full) {
        null => null,
        final full => switch (buildRecipeShopping(
          full,
          servings: plan.servings,
        )) {
          RecipeShopping(neededCount: 0, onHandCount: 0) => null,
          RecipeShopping(neededCount: 0) => l10n.homeAllAtHome,
          final shopping => l10n.homeMissing(shopping.neededCount),
        },
      };
    }
    final minutes = switch (recipe) {
      final recipe? => (recipe.workingTime + recipe.waitingTime).inMinutes,
      null => 0,
    };
    final meta = [
      if (minutes > 0) l10n.recipeMinutes(minutes),
      ?missing,
    ].join(' · ');

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: t.space3,
            runSpacing: t.space2,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: t.butter,
                  borderRadius: BorderRadius.circular(t.radiusFull),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: t.space3,
                    vertical: t.space1,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: t.label.fontSize,
                        color: t.onButter,
                      ),
                      SizedBox(width: t.space1),
                      Flexible(
                        child: Text(
                          l10n.homeToday(plan.mealType.name),
                          style: t.label.copyWith(color: t.onButter),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Text(
                servingsLabel(context, servings, recipe?.servingsText ?? ''),
                style: t.caption.copyWith(color: t.inkMuted),
              ),
            ],
          ),
          SizedBox(height: t.space4),
          Row(
            children: [
              _PlanImage(plan: plan, size: t.sizeTouch + t.space3),
              SizedBox(width: t.space4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(plan.label, style: t.titleM.copyWith(color: t.ink)),
                    if (meta.isNotEmpty)
                      Text(meta, style: t.caption.copyWith(color: t.inkMuted)),
                  ],
                ),
              ),
            ],
          ),
          if (recipe != null) ...[
            SizedBox(height: t.space4),
            Row(
              children: [
                Expanded(
                  child: PillButton(
                    label: l10n.homeViewRecipe,
                    kind: PillButtonKind.secondary,
                    compact: true,
                    onPressed: () => context.push(
                      recipeLocation(recipe.id, servings: servings),
                    ),
                  ),
                ),
                SizedBox(width: t.space3),
                Expanded(
                  child: PillButton(
                    label: l10n.homeStartCooking,
                    icon: Icons.play_arrow_rounded,
                    compact: true,
                    onPressed: hasSteps
                        ? () =>
                              context.push(cookingLocation(recipe.id, servings))
                        : null,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Another meal of today, in a row that opens its recipe for the planned
/// servings.
class _OtherMeal extends StatelessWidget {
  const _OtherMeal({required this.plan});

  final MealPlan plan;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final recipe = plan.recipe;
    return Material(
      color: t.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(t.radiusM),
        side: BorderSide(color: t.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: recipe == null
            ? null
            : () => context.push(
                recipeLocation(recipe.id, servings: plan.wholeServings),
              ),
        child: Padding(
          padding: EdgeInsets.all(t.space2),
          child: Row(
            children: [
              _PlanImage(plan: plan, size: t.sizeTouch),
              SizedBox(width: t.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.planMealLine(
                        plan.mealType.name,
                        LocaleFormat.of(context).integer(plan.wholeServings),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.caption.copyWith(color: t.inkMuted),
                    ),
                    Text(
                      plan.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.label.copyWith(color: t.ink),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Nothing planned for today: a short line and a button that opens the
/// planner's recipe picker for [today].
class _NothingPlanned extends StatelessWidget {
  const _NothingPlanned({required this.today});

  final CalendarDay today;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.homeNothingPlanned, style: t.body.copyWith(color: t.ink)),
          SizedBox(height: t.space4),
          OfflineDisabled(
            builder: (context, enabled) => PillButton(
              label: l10n.planAddRecipe,
              icon: Icons.add_rounded,
              kind: PillButtonKind.secondary,
              compact: true,
              onPressed: enabled
                  ? () => context.push(
                      pickRecipeLocation(const RecipeQuery(), today),
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}
