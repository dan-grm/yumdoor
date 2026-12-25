import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/offline.dart';
import '../../core/failures.dart';
import '../../app/platform_providers.dart';
import '../../design/design.dart';
import '../../domain/models/cook_log.dart';
import '../../domain/models/recipe_summary.dart';
import '../../l10n/formatting.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/loading_indicator.dart';
import '../common/offline_as_of.dart';
import '../cook_log/cook_log_entry.dart';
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
/// cooked, and the newest entries. Without entries it is one line. Offline
/// it shows the history as last read if it was stored (with when that was),
/// otherwise one line saying it needs the server; a failure shows here and
/// leaves the rest of the recipe alone.
class CookHistorySection extends ConsumerWidget {
  const CookHistorySection({super.key, required this.recipe});

  final RecipeSummary recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final history = ref.watch(recipeCookHistoryProvider(recipe.id));
    final caption = t.caption.copyWith(color: t.inkMuted);
    final now = ref.watch(clockProvider)();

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
            _Entries(history: value, recipe: recipe, now: now),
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
        CookHistorySummary(history: history),
        SizedBox(height: t.space3),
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
