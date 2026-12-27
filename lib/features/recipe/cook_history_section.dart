import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/offline.dart';
import '../../core/failures.dart';
import '../../app/platform_providers.dart';
import '../../design/components/buttons.dart';
import '../../design/design.dart';
import '../../domain/models/cook_log.dart';
import '../../domain/models/recipe_summary.dart';
import '../../l10n/formatting.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/loading_indicator.dart';
import '../common/offline_as_of.dart';
import '../common/offline_disabled.dart';
import '../cook_log/cook_log_entry.dart';
import '../cook_log/cook_log_screen.dart';
import 'cook_history_providers.dart';

/// How many entries the recipe screen shows before "Alle anzeigen".
const _shownEntries = 3;

/// Where the full cook history of [recipeId] is.
String cookHistoryLocation(int recipeId) => '/recipe/$recipeId/history';

/// One entry of a recipe's cook history, labelled "Du" if it is the current
/// user's.
class CookHistoryEntry extends StatelessWidget {
  const CookHistoryEntry({
    super.key,
    required this.entry,
    required this.recipe,
    required this.history,
    required this.now,
  });

  final CookLog entry;
  final RecipeSummary recipe;
  final CookHistory history;
  final DateTime now;

  @override
  Widget build(BuildContext context) => CookLogEntryCard(
    log: RecentCookLog(entry: entry, recipe: recipe),
    now: now,
    detailed: true,
    ofRecipe: true,
    own: history.userId != null && entry.createdBy?.id == history.userId,
    fromCache: history.cachedAt != null,
  );
}

/// "Gekocht" on the recipe screen: how often and how well the recipe was
/// cooked, the button to log another cook, and the newest entries. Offline
/// it shows the history as last read if it was stored (with when that was),
/// otherwise one line saying it needs the server; a failure shows here and
/// leaves the rest of the recipe alone.
class CookHistorySection extends ConsumerWidget {
  const CookHistorySection({
    super.key,
    required this.recipe,
    required this.servings,
  });

  final RecipeSummary recipe;

  /// The servings chosen on the screen, for a new entry.
  final int servings;

  /// Opens the cook log screen. Asks first if [history] has an entry of the
  /// current user from today.
  Future<void> _logCook(
    BuildContext context,
    WidgetRef ref,
    CookHistory? history,
  ) async {
    final now = ref.read(clockProvider)();
    final userId = history?.userId;
    final today =
        userId != null &&
        history!.entries.any(
          (entry) =>
              entry.createdBy?.id == userId &&
              DateUtils.isSameDay(entry.createdAt.toLocal(), now.toLocal()),
        );
    if (today && !(await _askAgain(context) ?? false)) return;
    if (!context.mounted) return;
    unawaited(
      context.push(cookLogLocation(recipe.id, servings, pickDate: true)),
    );
  }

  Future<bool?> _askAgain(BuildContext context) => showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(context.l10n.cookLogAgainTitle),
      content: Text(context.l10n.cookLogAgainBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(context.l10n.cookLogCancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(context.l10n.cookLogAgainConfirm),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final history = ref.watch(recipeCookHistoryProvider(recipe.id));
    final caption = t.caption.copyWith(color: t.inkMuted);
    final now = ref.watch(clockProvider)();

    final button = OfflineDisabled(
      builder: (context, enabled) => PillButton(
        label: (history.value?.entries.isEmpty ?? true)
            ? l10n.recipeCooked
            : l10n.recipeCookedAgain,
        icon: Icons.check_rounded,
        kind: PillButtonKind.secondary,
        compact: true,
        onPressed: enabled
            ? () => unawaited(_logCook(context, ref, history.value))
            : null,
      ),
    );

    final Widget body = switch (history) {
      // While it reloads, the entries stay until the new ones are there.
      AsyncValue(value: final value?) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (value.cachedAt case final cachedAt?) ...[
            OfflineAsOf(cachedAt: cachedAt, now: now),
            SizedBox(height: t.space2),
          ],
          if (value.entries.isEmpty)
            Text(
              l10n.cookHistoryNone,
              style: t.body.copyWith(color: t.inkMuted),
            )
          else
            CookHistorySummary(history: value),
          SizedBox(height: t.space3),
          button,
          if (value.entries.isNotEmpty) ...[
            SizedBox(height: t.space3),
            _Entries(history: value, recipe: recipe, now: now),
          ],
        ],
      ),
      // Not stored for offline use. After a mere timeout, the failure below
      // offers to try again.
      AsyncError(error: OfflineFailure()) when ref.watch(isOfflineProvider) =>
        Text(l10n.cookHistoryOffline, style: caption),
      AsyncError(:final error) => Row(
        children: [
          Expanded(
            child: Text(
              '${l10n.cookHistoryFailed} ${failureMessage(context, error)}',
              style: caption,
            ),
          ),
          TextButton(
            onPressed: () =>
                ref.invalidate(recipeCookHistoryProvider(recipe.id)),
            child: Text(l10n.retry, style: t.label.copyWith(color: t.sage)),
          ),
        ],
      ),
      _ => const LoadingIndicator(),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.cookHistoryTitle,
            style: t.titleM.copyWith(color: t.ink),
          ),
        ),
        SizedBox(height: t.space2),
        body,
        // Without the history, the button comes below what is shown instead.
        if (!history.hasValue) ...[SizedBox(height: t.space3), button],
      ],
    );
  }
}

class _Entries extends StatelessWidget {
  const _Entries({
    required this.history,
    required this.recipe,
    required this.now,
  });

  final CookHistory history;
  final RecipeSummary recipe;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final entries = history.entries;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, entry) in entries.take(_shownEntries).indexed) ...[
          if (i > 0) SizedBox(height: t.space2),
          CookHistoryEntry(
            entry: entry,
            recipe: recipe,
            history: history,
            now: now,
          ),
        ],
        if (entries.length > _shownEntries)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () =>
                  unawaited(context.push(cookHistoryLocation(recipe.id))),
              child: Text(
                l10n.feedShowAll,
                style: t.label.copyWith(color: t.sage),
              ),
            ),
          ),
      ],
    );
  }
}

/// "3× gekocht · Ø 4,3".
class CookHistorySummary extends StatelessWidget {
  const CookHistorySummary({super.key, required this.history});

  final CookHistory history;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final average = history.averageRating;
    final count = l10n.cookHistoryCount(history.entries.length);
    final text = average == null
        ? count
        : l10n.cookHistoryCountAverage(
            history.entries.length,
            LocaleFormat.of(context).amount((average * 10).round() / 10),
          );
    return Text(text, style: t.label.copyWith(color: t.inkMuted));
  }
}
