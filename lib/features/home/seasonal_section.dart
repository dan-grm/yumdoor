import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/offline.dart';
import '../../design/design.dart';
import '../../domain/models/calendar_day.dart';
import '../../domain/models/recipe_summary.dart';
import '../../domain/models/recommendation.dart';
import '../../l10n/l10n.dart';
import '../recipe/recipe_meta.dart';
import '../recommendations/recommendation_providers.dart';
import '../recommendations/seasonal_providers.dart';
import '../recommendations/seasonal_screen.dart';
import 'home_section.dart';
import 'recommendation_section.dart';

/// How many recipes the section shows; "Mehr" has all.
const homeSeasonalCount = 10;

/// "Saisonal im Dezember" on the start screen: recipes that are in season
/// this month, as cards like those of the suggestions above. Those already
/// suggested there are left out, unless nothing else would be left.
///
/// Without a match, while loading and offline there is no section.
/// [space] is what goes above it.
class SeasonalSection extends ConsumerWidget {
  const SeasonalSection({
    super.key,
    required this.today,
    required this.side,
    required this.space,
  });

  final CalendarDay today;

  /// The space left and right of the section's content.
  final double side;
  final double space;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    if (ref.watch(isOfflineProvider)) return const SizedBox.shrink();

    final loaded = ref.watch(seasonalRecipesProvider(today));
    final rejected = ref.watch(rejectedRecipesProvider(today));
    final suggested = {
      for (final suggestion
          in ref
                  .watch(recommendationsProvider(today))
                  .value
                  ?.take(homeRecommendationCount) ??
              const <Recommendation>[])
        suggestion.recipe.id,
    };
    final all = [
      for (final recipe in loaded.value ?? const <RecipeSummary>[])
        if (!rejected.contains(recipe.id)) recipe,
    ];
    final others = [
      for (final recipe in all)
        if (!suggested.contains(recipe.id)) recipe,
    ];
    final shown = (others.isEmpty ? all : others).take(homeSeasonalCount);
    final failure = loaded.hasError && !loaded.hasValue ? loaded.error : null;
    if (shown.isEmpty && failure == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: space),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: side),
          child: HomeSectionHeader(
            title: seasonalTitle(context, today),
            actions: [
              if (failure == null)
                TextButton(
                  onPressed: () => unawaited(context.push(seasonalPath)),
                  child: Text(
                    l10n.homeSuggestionsMore,
                    style: t.label.copyWith(color: t.sage),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: t.space2),
        if (failure != null)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: side),
            child: HomeSectionFailure(
              message: l10n.seasonalFailed,
              error: failure,
              onRetry: () => ref.invalidate(seasonalRecipesProvider(today)),
            ),
          )
        else
          HomeCarousel(
            side: side,
            children: [
              for (final recipe in shown)
                SuggestionCard(
                  key: ValueKey(recipe.id),
                  recipe: recipe,
                  today: today,
                  caption: RecipeMetaLine(
                    time: recipe.workingTime + recipe.waitingTime,
                    rating: recipe.rating,
                    lastCooked: recipe.lastCooked,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
