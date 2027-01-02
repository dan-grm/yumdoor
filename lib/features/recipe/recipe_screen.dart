import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/offline.dart';
import '../../app/platform_providers.dart';
import '../../design/components/buttons.dart';
import '../../design/components/servings_picker.dart';
import '../../design/design.dart';
import '../../domain/models/calendar_day.dart';
import '../../domain/models/diet.dart';
import '../../domain/models/recipe.dart';
import '../../domain/models/recipe_picture.dart';
import '../../domain/models/recipe_step.dart';
import '../../domain/services/book_keyword.dart';
import '../../domain/services/scaling_service.dart';
import '../../domain/services/step_template.dart';
import '../../domain/services/text_match.dart';
import '../../l10n/l10n.dart';
import '../books/book_providers.dart';
import '../books/book_sheet.dart';
import '../common/failure_view.dart';
import '../common/layout.dart';
import '../common/loading_indicator.dart';
import '../common/markdown_text.dart';
import '../common/offline_disabled.dart';
import '../common/step_text.dart';
import '../common/up_scope.dart';
import '../diet/diet_name.dart';
import '../cooking/cooking_screen.dart';
import '../editor/editor_screen.dart';
import '../planner/plan_sheet.dart';
import '../recommendations/recommendation_providers.dart';
import '../shell/app_shell.dart';
import 'cook_history_section.dart';
import 'ingredient_lines.dart';
import 'shopping_sheet.dart';
import 'recipe_books_section.dart';
import 'recipe_gallery.dart';
import 'recipe_meta.dart';
import 'recipe_providers.dart';

/// Height of the image above the title (mockup 04-rezept).
const _imageHeight = 200.0;

/// How long the shopping snackbar stays, and how long an error does.
const _snackBarDuration = Duration(seconds: 4);
const _failureDuration = Duration(seconds: 8);

/// How long scrolling to "Gekocht" takes.
const _scrollDuration = Duration(milliseconds: 350);

/// The location of the recipe with [recipeId], its servings picker starting
/// at [servings] if given (`/recipe/7?servings=4`).
String recipeLocation(int recipeId, {int? servings}) => Uri(
  path: '/recipe/$recipeId',
  queryParameters: servings == null ? null : {'servings': '$servings'},
).toString();

/// A recipe with the servings picker and its scaled ingredients
/// (mockup `04-rezept`). "Kochen starten" opens cooking mode with the chosen
/// servings.
class RecipeScreen extends ConsumerWidget {
  const RecipeScreen({super.key, required this.recipeId, this.servings});

  final int recipeId;

  /// The servings to start with, such as a meal plan's; `null` for the
  /// recipe's own.
  final int? servings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recipe = ref.watch(recipeProvider(recipeId));
    return UpScope(
      onUp: () => context.go('/'),
      child: Scaffold(
        // While it reloads (after a cook log entry was saved) the recipe
        // stays, and so do the chosen servings; a failed reload keeps it too.
        body: switch (recipe) {
          AsyncValue(value: final value?) => _RecipeView(
            recipe: value,
            servings: servings,
          ),
          AsyncError(:final error) => SafeArea(
            child: Stack(
              children: [
                FailureView(
                  error: error,
                  notFoundMessage: context.l10n.recipeNotFound,
                  onRetry: () => ref.invalidate(recipeProvider(recipeId)),
                ),
                const _BackButton(),
              ],
            ),
          ),
          _ => const SafeArea(
            child: Stack(children: [LoadingIndicator(), _BackButton()]),
          ),
        },
      ),
    );
  }
}

class _RecipeView extends ConsumerStatefulWidget {
  const _RecipeView({required this.recipe, this.servings});

  final Recipe recipe;
  final int? servings;

  @override
  ConsumerState<_RecipeView> createState() => _RecipeViewState();
}

class _RecipeViewState extends ConsumerState<_RecipeView> {
  late int _servings = widget.servings ?? math.max(widget.recipe.servings, 1);
  final _historyKey = GlobalKey();

  /// Scrolls to "Gekocht".
  void _showHistory() {
    final section = _historyKey.currentContext;
    if (section == null) return;
    unawaited(
      Scrollable.ensureVisible(
        section,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : _scrollDuration,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    // Opening a recipe ends its pause as a suggestion.
    unawaited(
      ref
          .read(recommendationMemoryControllerProvider.notifier)
          .recordOpened(
            widget.recipe.id,
            CalendarDay.of(ref.read(clockProvider)()),
          ),
    );
  }

  /// Lets the user choose the ingredients for the shopping list, and says how
  /// it went in a snackbar that outlives this screen.
  Future<void> _shop() {
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);

    void report(
      String Function(BuildContext context) message, {
      Duration duration = _snackBarDuration,
      SnackBarAction? action,
    }) {
      if (!messenger.mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message(messenger.context)),
            // With an action, a snackbar would stay until it is closed.
            persist: false,
            duration: duration,
            action: action,
          ),
        );
    }

    return showShoppingSheet(
      context,
      recipeId: widget.recipe.id,
      servings: _servings,
      onAdded: (count) => report(
        (context) => context.l10n.recipeShopAdded(count),
        action: messenger.mounted
            ? SnackBarAction(
                label: messenger.context.l10n.recipeShopOpen,
                onPressed: () => router.go(shoppingPath),
              )
            : null,
      ),
      onFailedAfterClose: (failure) => report(
        (context) =>
            context.l10n.recipeShopFailed(failureMessage(context, failure)),
        duration: _failureDuration,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final recipe = widget.recipe;
    final scaling = ScalingService(
      recipeServings: recipe.servings,
      servings: _servings,
    );
    String servings(int count) =>
        servingsLabel(context, count, recipe.servingsText);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(recipe: recipe),
                // Content clear of notches in landscape; the image stays
                // edge to edge.
                SafeArea(
                  top: false,
                  bottom: false,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      t.space5,
                      t.space4,
                      t.space5,
                      t.space6,
                    ),
                    child: Builder(
                      builder: (context) {
                        final details = Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _TitleBlock(
                              recipe: recipe,
                              onShowHistory: _showHistory,
                            ),
                            SizedBox(height: t.space4),
                            _WriteActions(
                              recipeId: recipe.id,
                              onPlan: () => showPlanSheet(
                                context,
                                recipeId: recipe.id,
                                recipeName: recipe.name,
                                servings: _servings,
                                servingsText: recipe.servingsText,
                              ),
                              onShop: _shop,
                              onBook: () => showBookSheet(
                                context,
                                recipeId: recipe.id,
                                recipeName: recipe.name,
                              ),
                              onEdit: () =>
                                  context.push(editLocation(recipe.id)),
                            ),
                            SizedBox(height: t.space5),
                            Divider(height: 1, thickness: 1, color: t.line),
                            SizedBox(height: t.space4),
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: t.space3,
                              runSpacing: t.space2,
                              children: [
                                Semantics(
                                  header: true,
                                  child: Text(
                                    l10n.recipeIngredients,
                                    style: t.titleM.copyWith(color: t.ink),
                                  ),
                                ),
                                ServingsPicker(
                                  servings: _servings,
                                  label: servings(_servings),
                                  onChanged: (value) =>
                                      setState(() => _servings = value),
                                ),
                              ],
                            ),
                            if (scaling.factor != 1) ...[
                              SizedBox(height: t.space1),
                              Text(
                                l10n.recipeScaledFrom(
                                  servings(math.max(recipe.servings, 1)),
                                ),
                                style: t.caption.copyWith(color: t.inkMuted),
                              ),
                            ],
                            SizedBox(height: t.space2),
                            IngredientOverview(
                              steps: recipe.steps,
                              scaling: scaling,
                            ),
                          ],
                        );
                        final Widget content;
                        if (!isWideLayout(context) ||
                            !recipe.steps.any(_Steps.hasText)) {
                          content = details;
                        } else {
                          // Wide: the steps next to the ingredients.
                          content = Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: details),
                              SizedBox(width: t.space8),
                              Expanded(
                                child: _Steps(
                                  steps: recipe.steps,
                                  scaling: scaling,
                                ),
                              ),
                            ],
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            content,
                            SizedBox(height: t.space6),
                            RecipeBooksSection(
                              recipeId: recipe.id,
                              spacing: t.space6,
                            ),
                            CookHistorySection(
                              key: _historyKey,
                              recipe: recipe.summary,
                              servings: _servings,
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: t.surface,
            border: Border(top: BorderSide(color: t.line)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                t.space5,
                t.space4,
                t.space5,
                t.space6,
              ),
              child: PillButton(
                label: l10n.recipeStartCooking(servings(_servings)),
                icon: Icons.play_arrow_rounded,
                onPressed: recipe.steps.isEmpty
                    ? null
                    : () => context.push(cookingLocation(recipe.id, _servings)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The image (or a placeholder) with the back button over it. A copy from
/// the offline cache is preferred over the network.
class _Header extends ConsumerWidget {
  const _Header({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final placeholder = Center(
      child: Icon(
        Icons.soup_kitchen_outlined,
        size: t.sizeButton + t.space4,
        color: t.sage,
      ),
    );

    return SizedBox(
      height: _imageHeight,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: t.sageSoft,
            child: RecipeGallery(
              pictures:
                  ref.watch(recipePicturesProvider(recipe.id)).value ??
                  [if (recipe.image case final url?) RecipePicture.title(url)],
              placeholder: placeholder,
            ),
          ),
          const SafeArea(child: _BackButton()),
        ],
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: EdgeInsets.fromLTRB(t.space5, t.space4, 0, 0),
        child: RoundIconButton(
          icon: Icons.chevron_left_rounded,
          label: context.l10n.back,
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
      ),
    );
  }
}

/// Name, meta line, keywords and description.
class _TitleBlock extends StatelessWidget {
  const _TitleBlock({required this.recipe, required this.onShowHistory});

  final Recipe recipe;

  /// Scrolls to the cook history, from the rating line.
  final VoidCallback onShowHistory;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final hasTimes =
        recipe.workingTime.inMinutes > 0 || recipe.waitingTime.inMinutes > 0;
    final hasMeta = recipe.rating != null || recipe.lastCooked != null;
    // The open books are listed below.
    final keywords = [
      for (final keyword in recipe.keywords)
        if (!isBookKeyword(keyword.name)) keyword,
    ];
    // Not twice if the recipe also has a keyword of that name.
    final diet = switch (certainDiet(recipe.foods)) {
      final diet?
          when !recipe.keywords.any(
            (k) => foldText(k.name) == foldText(dietName(context.l10n, diet)),
          ) =>
        diet,
      _ => null,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(recipe.name, style: t.titleL.copyWith(color: t.ink)),
        ),
        if (hasTimes || hasMeta) ...[
          SizedBox(height: t.space1),
          DefaultTextStyle.merge(
            style: t.caption.copyWith(color: t.inkMuted),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (hasTimes)
                  RecipeTimesLine(
                    workingTime: recipe.workingTime,
                    waitingTime: recipe.waitingTime,
                  ),
                if (hasMeta)
                  Semantics(
                    button: true,
                    hint: context.l10n.recipeShowCookHistory,
                    child: InkWell(
                      onTap: onShowHistory,
                      borderRadius: BorderRadius.circular(t.radiusS),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: t.sizeTouch),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: RecipeMetaLine(
                                rating: recipe.rating,
                                lastCooked: recipe.lastCooked,
                              ),
                            ),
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
              ],
            ),
          ),
        ],
        if (keywords.isNotEmpty || diet != null) ...[
          SizedBox(height: t.space3),
          Wrap(
            spacing: t.space2,
            runSpacing: t.space2,
            children: [
              if (diet != null) _DietBadge(diet),
              for (final keyword in keywords)
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: t.surfaceSunken,
                    borderRadius: BorderRadius.circular(t.radiusFull),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: t.space3,
                      vertical: t.space1,
                    ),
                    child: Text(
                      keyword.name,
                      style: t.caption.copyWith(color: t.inkMuted),
                    ),
                  ),
                ),
            ],
          ),
        ],
        if (recipe.description.trim().isNotEmpty) ...[
          SizedBox(height: t.space4),
          MarkdownText(
            recipe.description.trim(),
            style: t.body.copyWith(color: t.ink),
          ),
        ],
      ],
    );
  }
}

/// "Vegan" or "Vegetarisch", next to the keywords of a recipe that certainly
/// is.
class _DietBadge extends StatelessWidget {
  const _DietBadge(this.diet);

  final Diet diet;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = t.caption.copyWith(color: t.ink);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.sageSoft,
        borderRadius: BorderRadius.circular(t.radiusFull),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: t.space3, vertical: t.space1),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: t.space1,
          children: [
            Icon(
              diet == Diet.vegan ? Icons.eco_outlined : Icons.egg_outlined,
              size: style.fontSize,
              color: t.ink,
            ),
            Text(dietName(context.l10n, diet), style: style),
          ],
        ),
      ),
    );
  }
}

/// Plan, shop, add to a book and edit. All of them are disabled while
/// offline.
class _WriteActions extends ConsumerWidget {
  const _WriteActions({
    required this.recipeId,
    required this.onPlan,
    required this.onShop,
    required this.onBook,
    required this.onEdit,
  });

  final int recipeId;

  /// Opens the plan sheet for the chosen servings.
  final VoidCallback onPlan;

  /// Opens the sheet that puts ingredients on the shopping list.
  final VoidCallback onShop;

  /// Opens the sheet that adds the recipe to books.
  final VoidCallback onBook;

  /// Opens the editor.
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final offline = ref.watch(isOfflineProvider);
    // Zero while they load and if they can't be loaded.
    final bookCount =
        ref.watch(booksOfRecipeProvider(recipeId)).value?.books.length ?? 0;
    final actions = [
      (Icons.calendar_today_outlined, l10n.recipePlan, onPlan),
      (Icons.shopping_cart_outlined, l10n.recipeShop, onShop),
      if (bookCount == 0)
        (Icons.menu_book_outlined, l10n.recipeBookAdd, onBook)
      else
        (Icons.check_rounded, l10n.recipeInBooks(bookCount), onBook),
      (Icons.edit_outlined, l10n.recipeEdit, onEdit),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Two by two: "Zu Buch hinzufügen" is too long for a row of four.
        for (final (r, row) in [
          actions.sublist(0, 2),
          actions.sublist(2),
        ].indexed) ...[
          Row(
            children: [
              for (final (index, (icon, label, onPressed)) in row.indexed) ...[
                if (index > 0) SizedBox(width: t.space2),
                Expanded(
                  child: OfflineDisabled(
                    builder: (context, enabled) => PillButton(
                      label: label,
                      icon: icon,
                      kind: PillButtonKind.secondary,
                      compact: true,
                      onPressed: enabled ? onPressed : null,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (r == 0) SizedBox(height: t.space2),
        ],
        if (offline) ...[
          SizedBox(height: t.space2),
          Text(
            l10n.offlineWriteDisabled,
            style: t.caption.copyWith(color: t.inkMuted),
          ),
        ],
      ],
    );
  }
}

/// The steps with their text, as a column next to the ingredients in the wide
/// layout. Templates are scaled to the chosen servings.
class _Steps extends StatelessWidget {
  const _Steps({required this.steps, required this.scaling});

  final List<RecipeStep> steps;
  final ScalingService scaling;

  /// Steps with neither name nor text (only ingredients) are left out.
  static bool hasText(RecipeStep step) =>
      step.name.trim().isNotEmpty || step.instruction.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.recipeMethod,
            style: t.titleM.copyWith(color: t.ink),
          ),
        ),
        for (final (index, step) in steps.indexed)
          if (hasText(step)) ...[
            SizedBox(height: t.space4),
            // Numbered like cooking mode, with the step's name below.
            Semantics(
              header: true,
              child: Text(
                l10n.recipeStepTitle(index + 1).toUpperCase(),
                style: t.overline.copyWith(color: t.sage),
              ),
            ),
            if (step.name.trim().isNotEmpty)
              Text(step.name.trim(), style: t.bodyL.copyWith(color: t.ink)),
            if (step.instruction.trim().isNotEmpty) ...[
              SizedBox(height: t.space1),
              MarkdownText(
                step.instruction.trim(),
                style: t.body.copyWith(color: t.ink),
                spanBuilder: stepTemplateSpans(
                  context,
                  StepTemplate(ingredients: step.ingredients, scaling: scaling),
                ),
              ),
            ],
          ],
      ],
    );
  }
}
