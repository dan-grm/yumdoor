import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/design.dart';
import '../../domain/models/calendar_day.dart';
import '../../domain/models/recipe_summary.dart';
import '../../l10n/l10n.dart';
import 'recommendation_providers.dart';

enum _Action { skipToday, block }

/// How long the snackbar with "Rückgängig" stays.
const suggestionSnackBarDuration = Duration(seconds: 6);

/// The menu on a suggestion with "Heute nicht" and "Nicht mehr vorschlagen".
/// Choosing one hides [recipe] at once (the suggestions are refilled with
/// others) and offers to take it back in a snackbar.
class SuggestionMenuButton extends ConsumerWidget {
  const SuggestionMenuButton({
    super.key,
    required this.recipe,
    required this.day,
  });

  final RecipeSummary recipe;
  final CalendarDay day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    return PopupMenuButton<_Action>(
      tooltip: l10n.suggestionActions(recipe.name),
      icon: Icon(Icons.more_vert_rounded, color: t.inkMuted),
      color: t.surface,
      onSelected: (action) => unawaited(
        hideSuggestion(
          context,
          ref,
          recipe,
          day,
          permanent: action == _Action.block,
        ),
      ),
      itemBuilder: (context) => [
        PopupMenuItem(
          value: _Action.skipToday,
          child: Text(l10n.suggestionSkipToday),
        ),
        PopupMenuItem(value: _Action.block, child: Text(l10n.suggestionBlock)),
      ],
    );
  }
}

/// Hides [recipe] for [day], or for good with [permanent], and shows a
/// snackbar that takes it back.
Future<void> hideSuggestion(
  BuildContext context,
  WidgetRef ref,
  RecipeSummary recipe,
  CalendarDay day, {
  required bool permanent,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  final controller = ref.read(recommendationMemoryControllerProvider.notifier);
  final saved = permanent
      ? await controller.block(recipe.id, day, name: recipe.name)
      : await controller.skipToday(recipe.id, day);
  if (!messenger.mounted) return;
  messenger.clearSnackBars();
  if (!saved) {
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.suggestionHideFailed), persist: false),
    );
    return;
  }
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        permanent
            ? l10n.suggestionBlocked(recipe.name)
            : l10n.suggestionSkipped(recipe.name),
      ),
      persist: false,
      duration: suggestionSnackBarDuration,
      action: SnackBarAction(
        label: l10n.suggestionUndo,
        onPressed: () => unawaited(
          permanent
              ? controller.unblock(recipe.id, day)
              : controller.undoSkip(recipe.id, day),
        ),
      ),
    ),
  );
}
