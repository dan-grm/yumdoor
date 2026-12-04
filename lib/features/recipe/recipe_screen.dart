import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/offline.dart';
import '../../app/platform_providers.dart';
import '../../app/repository_providers.dart';
import '../../core/failures.dart';
import '../../design/components/buttons.dart';
import '../../design/components/servings_picker.dart';
import '../../design/design.dart';
import '../../domain/models/calendar_day.dart';
import '../../domain/models/recipe.dart';
import '../../domain/models/recipe_step.dart';
import '../../domain/services/scaling_service.dart';
import '../../domain/services/step_template.dart';
import '../../l10n/l10n.dart';
import '../books/book_sheet.dart';
import '../common/failure_view.dart';
import '../common/layout.dart';
import '../common/markdown_text.dart';
import '../common/offline_disabled.dart';
import '../common/recipe_image.dart';
import '../common/step_text.dart';
import '../common/up_scope.dart';
import '../cook_log/cook_log_screen.dart';
import '../cooking/cooking_screen.dart';
import '../editor/editor_screen.dart';
import '../planner/plan_sheet.dart';
import '../recommendations/recommendation_providers.dart';
import '../shell/app_shell.dart';
import 'cook_history_section.dart';
import 'ingredient_lines.dart';
import 'recipe_meta.dart';
import 'recipe_providers.dart';

/// Height of the image above the title (mockup 04-rezept).
const _imageHeight = 200.0;

/// How long the shopping snackbar stays, and how long an error does.
const _snackBarDuration = Duration(seconds: 4);
const _failureDuration = Duration(seconds: 8);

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
          _ => const Center(child: CircularProgressIndicator()),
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

  /// Whether the ingredients are being put on the shopping list.
  var _shopping = false;

  /// Puts the ingredients for the chosen servings on the shopping list, and
  /// says how it went in a snackbar that outlives this screen.
  Future<void> _shop() async {
    if (_shopping) return;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final recipes = ref.read(recipeRepositoryProvider);
    final shoppingList = ref.read(shoppingRepositoryProvider);
    final recipeId = widget.recipe.id;
    final servings = _servings;
    setState(() => _shopping = true);

    Failure? failure;
    var added = false;
    var hasIngredients = true;
    var needed = 0;
    var onHand = 0;
    try {
      // Freshly read: what is on hand may have changed since it was opened.
      final recipe = await recipes.fetchRecipe(recipeId);
      final result = await shoppingList.addRecipe(recipe, servings.toDouble());
      needed = result.neededCount;
      onHand = result.onHandCount;
      added = !result.isEmpty;
      hasIngredients = needed + onHand > 0;
    } on Failure catch (error) {
      failure = error;
    } on Object catch (error, stack) {
      // A bug rather than the server; reported, and said like a server error.
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'shopping',
        ),
      );
      failure = ServerFailure(cause: error);
    }
    if (mounted) setState(() => _shopping = false);
    _report(
      messenger,
      router,
      failure: failure,
      added: added,
      hasIngredients: hasIngredients,
      needed: needed,
      onHand: onHand,
    );
  }

  /// Says how adding to the shopping list went. Through the messenger, which
  /// outlives this screen.
  static void _report(
    ScaffoldMessengerState messenger,
    GoRouter router, {
    required Failure? failure,
    required bool added,
    required bool hasIngredients,
    required int needed,
    required int onHand,
  }) {
    if (!messenger.mounted) return;
    final messengerContext = messenger.context;
    final l10n = messengerContext.l10n;
    final message = switch (failure) {
      final failure? => l10n.recipeShopFailed(
        failureMessage(messengerContext, failure),
      ),
      null when added && onHand > 0 => l10n.recipeShopAddedOnHand(
        needed,
        onHand,
      ),
      null when added => l10n.recipeShopAdded(needed),
      null when hasIngredients => l10n.recipeShopNothing,
      null => l10n.recipeShopNoIngredients,
    };
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          // With an action, a snackbar would stay until it is closed.
          persist: false,
          duration: failure == null ? _snackBarDuration : _failureDuration,
          action: added
              ? SnackBarAction(
                  label: l10n.recipeShopOpen,
                  onPressed: () => router.go(shoppingPath),
                )
              : null,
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
                            _TitleBlock(recipe: recipe),
                            SizedBox(height: t.space4),
                            _WriteActions(
                              onCooked: () => context.push(
                                cookLogLocation(
                                  recipe.id,
                                  _servings,
                                  pickDate: true,
                                ),
                              ),
                              onPlan: () => showPlanSheet(
                                context,
                                recipeId: recipe.id,
                                recipeName: recipe.name,
                                servings: _servings,
                                servingsText: recipe.servingsText,
                              ),
                              onShop: _shopping ? null : _shop,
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
                            IngredientGroups(
                              steps: recipe.steps,
                              scaling: scaling,
                              dividers: true,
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
                            CookHistorySection(recipe: recipe.summary),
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
class _Header extends StatelessWidget {
  const _Header({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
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
            child: RecipeImage(url: recipe.image, placeholder: placeholder),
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
  const _TitleBlock({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final time = recipe.workingTime + recipe.waitingTime;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(recipe.name, style: t.titleL.copyWith(color: t.ink)),
        ),
        if (time.inMinutes > 0 ||
            recipe.rating != null ||
            recipe.lastCooked != null) ...[
          SizedBox(height: t.space1),
          DefaultTextStyle.merge(
            style: t.caption.copyWith(color: t.inkMuted),
            child: RecipeMetaLine(
              time: time,
              rating: recipe.rating,
              lastCooked: recipe.lastCooked,
            ),
          ),
        ],
        if (recipe.keywords.isNotEmpty) ...[
          SizedBox(height: t.space3),
          Wrap(
            spacing: t.space2,
            runSpacing: t.space2,
            children: [
              for (final keyword in recipe.keywords)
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

/// "Als gekocht eintragen", then plan, shop and edit. All of them are
/// disabled while offline.
class _WriteActions extends ConsumerWidget {
  const _WriteActions({
    required this.onCooked,
    required this.onPlan,
    required this.onShop,
    required this.onBook,
    required this.onEdit,
  });

  /// Opens the cook log screen for the chosen servings.
  final VoidCallback onCooked;

  /// Opens the plan sheet for the chosen servings.
  final VoidCallback onPlan;

  /// Puts the ingredients on the shopping list; `null` while that is going on.
  final VoidCallback? onShop;

  /// Opens the sheet that adds the recipe to books.
  final VoidCallback onBook;

  /// Opens the editor.
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final offline = ref.watch(isOfflineProvider);
    final actions = [
      (Icons.calendar_today_outlined, l10n.recipePlan, onPlan),
      (Icons.shopping_cart_outlined, l10n.recipeShop, onShop),
      (Icons.menu_book_outlined, l10n.recipeBookAdd, onBook),
      (Icons.edit_outlined, l10n.recipeEdit, onEdit),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OfflineDisabled(
          builder: (context, enabled) => PillButton(
            label: l10n.recipeCooked,
            icon: Icons.check_rounded,
            kind: PillButtonKind.secondary,
            compact: true,
            onPressed: enabled ? onCooked : null,
          ),
        ),
        SizedBox(height: t.space2),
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
