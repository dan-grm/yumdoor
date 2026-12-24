import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/offline.dart';
import '../../design/components/buttons.dart';
import '../../design/design.dart';
import '../../domain/models/calendar_day.dart';
import '../../domain/models/recommendation.dart';
import '../../l10n/l10n.dart';
import '../common/recipe_image.dart';
import '../recipe/recipe_screen.dart';
import '../recommendations/reason_text.dart';
import '../recommendations/recommendation_providers.dart';
import '../recommendations/recommendations_screen.dart';
import '../recommendations/seasonal_keyword_providers.dart';
import '../recommendations/shown_recorder.dart';
import '../recommendations/suggestion_actions.dart';
import '../settings/settings_screen.dart';
import 'home_section.dart';

/// "Vorschläge für dich" on the start screen: what to cook next, each with
/// the first reason why, in a row of cards that scrolls sideways, and "Mehr"
/// for the full list.
///
/// It loads on its own, so a failure shows here and leaves the rest of the
/// start screen alone. Suggestions need the server, so offline it is one
/// line saying so. Without seasonal keywords a hint offers to set them up,
/// until the user dismisses it.
class RecommendationSection extends ConsumerWidget {
  const RecommendationSection({
    super.key,
    required this.today,
    required this.side,
  });

  final CalendarDay today;

  /// The space left and right of the section's content; the cards scroll
  /// through it to the edges of the screen.
  final double side;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    if (ref.watch(isOfflineProvider)) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: side),
        child: Text(
          l10n.homeSuggestionsOffline,
          style: t.caption.copyWith(color: t.inkMuted),
        ),
      );
    }

    final suggestions = ref.watch(recommendationsProvider(today));
    final mapping = ref.watch(seasonalKeywordMappingProvider).value;
    final showHint =
        mapping != null &&
        mapping.isEmpty &&
        !ref.watch(seasonalHintDismissedProvider) &&
        // Not before the cards above it, which would move it.
        (suggestions.hasValue || suggestions.hasError);

    final Widget body = switch (suggestions) {
      AsyncData(:final value) when value.isEmpty => const SizedBox.shrink(),
      AsyncData(:final value) => HomeCarousel(
        side: side,
        children: [
          for (final recommendation in value.take(homeRecommendationCount))
            ShownRecorder(
              recipeId: recommendation.recipe.id,
              day: today,
              child: _SuggestionCard(
                recommendation: recommendation,
                today: today,
              ),
            ),
        ],
      ),
      AsyncError(:final error) => Padding(
        padding: EdgeInsets.symmetric(horizontal: side),
        child: HomeSectionFailure(
          message: l10n.homeSuggestionsFailed,
          error: error,
          onRetry: () => ref.invalidate(recommendationsProvider(today)),
        ),
      ),
      _ => ExcludeSemantics(
        child: HomeCarousel(
          side: side,
          children: [for (var i = 0; i < 2; i++) const _Placeholder()],
        ),
      ),
    };
    final hasSuggestions = switch (suggestions) {
      AsyncData(:final value) => value.isNotEmpty,
      _ => true,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasSuggestions) ...[
          Padding(
            padding: EdgeInsets.symmetric(horizontal: side),
            child: HomeSectionHeader(
              title: l10n.homeSuggestions,
              actions: [
                if (suggestions.hasValue)
                  RoundIconButton(
                    icon: Icons.shuffle_rounded,
                    label: l10n.suggestionsOther,
                    onPressed: suggestions.isLoading
                        ? null
                        : () => ref
                              .read(recommendationRoundProvider(today).notifier)
                              .next(),
                  ),
                if (suggestions.hasValue)
                  TextButton(
                    onPressed: () =>
                        unawaited(context.push(recommendationsPath)),
                    child: Text(
                      l10n.homeSuggestionsMore,
                      style: t.label.copyWith(color: t.sage),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: t.space2),
          body,
        ],
        if (showHint) ...[
          if (hasSuggestions) SizedBox(height: t.space4),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: side),
            child: const _SeasonalHint(),
          ),
        ],
      ],
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({required this.recommendation, required this.today});

  final Recommendation recommendation;
  final CalendarDay today;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final recipe = recommendation.recipe;
    final reasons = reasonLines(context, recommendation.reasons, today);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(t.radiusL),
      side: BorderSide(color: t.line),
    );
    return Material(
      color: t.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => unawaited(context.push(recipeLocation(recipe.id))),
        customBorder: shape,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 16 / 10,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(
                    color: t.sageSoft,
                    child: RecipeImage(
                      url: recipe.image,
                      placeholder: Center(
                        child: Icon(
                          Icons.soup_kitchen_outlined,
                          size: t.titleL.fontSize,
                          color: t.sage,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: t.space1,
                    right: t.space1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: t.surface,
                        shape: BoxShape.circle,
                      ),
                      child: SuggestionMenuButton(recipe: recipe, day: today),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.all(t.space3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleS.copyWith(color: t.ink),
                  ),
                  if (reasons.isNotEmpty) ...[
                    SizedBox(height: t.space1),
                    DefaultTextStyle.merge(
                      style: t.caption.copyWith(color: t.inkMuted),
                      child: ReasonText(
                        reasons.first,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A grey-green box where a card will be, while they load.
class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.sageSoft,
        borderRadius: BorderRadius.circular(t.radiusL),
      ),
      child: const AspectRatio(aspectRatio: 10 / 9),
    );
  }
}

/// Offers to set up the seasonal keywords, with a button that dismisses it
/// for good.
class _SeasonalHint extends ConsumerWidget {
  const _SeasonalHint();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.sageSoft,
        borderRadius: BorderRadius.circular(t.radiusL),
      ),
      child: Padding(
        padding: EdgeInsets.all(t.space4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.homeSeasonalHint,
                    style: t.body.copyWith(color: t.ink),
                  ),
                  SizedBox(height: t.space3),
                  PillButton(
                    label: l10n.homeSeasonalHintOpen,
                    kind: PillButtonKind.secondary,
                    compact: true,
                    onPressed: () =>
                        unawaited(context.push(settingsSeasonalLocation)),
                  ),
                ],
              ),
            ),
            RoundIconButton(
              icon: Icons.close_rounded,
              label: l10n.homeSeasonalHintDismiss,
              onPressed: () =>
                  ref.read(seasonalHintDismissedProvider.notifier).dismiss(),
            ),
          ],
        ),
      ),
    );
  }
}
