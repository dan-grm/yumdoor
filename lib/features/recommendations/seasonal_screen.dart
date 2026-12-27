import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/offline.dart';
import '../../app/platform_providers.dart';
import '../../design/components/buttons.dart';
import '../../design/components/recipe_card.dart';
import '../../design/design.dart';
import '../../domain/models/calendar_day.dart';
import '../../domain/models/recipe_summary.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/loading_indicator.dart';
import '../common/up_scope.dart';
import '../recipe/recipe_meta.dart';
import '../recipe/recipe_screen.dart';
import 'season_providers.dart';
import 'seasonal_providers.dart';
import 'suggestion_actions.dart';

/// Where [SeasonalScreen] is.
const seasonalPath = '/seasonal';

/// "Saisonal im Dezember", for the month of [day].
String seasonalTitle(BuildContext context, CalendarDay day) =>
    context.l10n.seasonalTitle(
      DateFormat.MMMM(Localizations.localeOf(context).toLanguageTag())
          .format(DateTime(2000, day.month)),
    );

/// Every recipe that is in season this month, in the order of the start
/// screen. Opened with "Mehr" there.
class SeasonalScreen extends ConsumerWidget {
  const SeasonalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final today = CalendarDay.of(ref.watch(clockProvider)());
    final loaded = ref.watch(seasonalRecipesProvider(today));
    final rejected = ref.watch(rejectedRecipesProvider(today));
    final offline = ref.watch(isOfflineProvider);
    final recipes = [
      if (!offline)
        for (final recipe in loaded.value ?? const <RecipeSummary>[])
          if (!rejected.contains(recipe.id)) recipe,
    ];

    Future<void> refresh() async {
      ref.read(seasonResolverProvider).forget();
      ref
        ..invalidate(seasonMonthProvider)
        ..invalidate(seasonalRecipesProvider(today));
      try {
        await ref.read(seasonalRecipesProvider(today).future);
      } on Object {
        // The screen shows the failure.
      }
    }

    // Instead of recipes.
    final Widget? message = switch (loaded) {
      _ when recipes.isNotEmpty => null,
      _ when offline => Text(
        l10n.homeSuggestionsOffline,
        style: t.body.copyWith(color: t.inkMuted),
      ),
      AsyncValue(isLoading: true) => Padding(
        padding: EdgeInsets.all(t.space6),
        child: const LoadingIndicator(),
      ),
      AsyncError(:final error) => FailureView(
        error: error,
        onRetry: () => ref.invalidate(seasonalRecipesProvider(today)),
      ),
      _ => Text(l10n.seasonalEmpty, style: t.body.copyWith(color: t.inkMuted)),
    };

    return UpScope(
      onUp: () => context.go('/'),
      child: Scaffold(
        body: SafeArea(
          child: RefreshIndicator(
            onRefresh: refresh,
            child: ListView.builder(
              padding: EdgeInsets.fromLTRB(
                t.space5,
                t.space3,
                t.space5,
                t.space6,
              ),
              itemCount: 1 + (message == null ? recipes.length : 1),
              itemBuilder: (context, index) {
                final Widget child;
                if (index == 0) {
                  child = Row(
                    children: [
                      RoundIconButton(
                        icon: Icons.arrow_back_rounded,
                        label: l10n.back,
                        onPressed: () =>
                            context.canPop() ? context.pop() : context.go('/'),
                      ),
                      SizedBox(width: t.space3),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            seasonalTitle(context, today),
                            style: t.titleL.copyWith(color: t.ink),
                          ),
                        ),
                      ),
                    ],
                  );
                } else if (message != null) {
                  child = message;
                } else {
                  final recipe = recipes[index - 1];
                  child = RecipeCard(
                    title: recipe.name,
                    image: recipe.image,
                    meta: RecipeMetaLine(
                      time: recipe.workingTime + recipe.waitingTime,
                      rating: recipe.rating,
                      lastCooked: recipe.lastCooked,
                    ),
                    trailing: SuggestionMenuButton(recipe: recipe, day: today),
                    onTap: () =>
                        unawaited(context.push(recipeLocation(recipe.id))),
                  );
                }
                return Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: t.sizeWide),
                    child: Padding(
                      padding: EdgeInsets.only(
                        bottom: index == 0 ? t.space5 : t.space3,
                      ),
                      child: child,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
