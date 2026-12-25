import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/platform_providers.dart';
import '../../design/components/buttons.dart';
import '../../design/design.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/loading_indicator.dart';
import '../common/offline_as_of.dart';
import '../common/up_scope.dart';
import 'cook_history_providers.dart';
import 'cook_history_section.dart';
import 'recipe_providers.dart';

/// Everything cooked of one recipe, newest first (`/recipe/:id/history`).
/// Opened with "Alle anzeigen" on the recipe screen; reloads on pull to
/// refresh. Offline it shows the history as last read, if it was stored,
/// read-only.
class CookHistoryScreen extends ConsumerWidget {
  const CookHistoryScreen({super.key, required this.recipeId});

  final int recipeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final history = ref.watch(recipeCookHistoryProvider(recipeId));
    final recipeAsync = ref.watch(recipeProvider(recipeId));
    final recipe = recipeAsync.value;
    final now = ref.watch(clockProvider)();

    Future<void> refresh() async {
      ref.invalidate(recipeCookHistoryProvider(recipeId));
      try {
        await ref.read(recipeCookHistoryProvider(recipeId).future);
      } on Object catch (error) {
        // The old entries stay, so the screen itself shows nothing.
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(failureMessage(context, error))),
          );
        }
      }
    }

    Widget scrollable(List<Widget> children) => RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(t.space5, 0, t.space5, t.space6),
        children: children,
      ),
    );

    final Widget body = switch (history) {
      AsyncValue(value: final value?) when recipe != null => scrollable([
        if (value.cachedAt case final cachedAt?) ...[
          OfflineAsOf(cachedAt: cachedAt, now: now),
          SizedBox(height: t.space3),
        ],
        CookHistorySummary(history: value),
        SizedBox(height: t.space3),
        if (value.entries.isEmpty)
          Text(l10n.cookHistoryNone, style: t.body.copyWith(color: t.inkMuted)),
        for (final (i, entry) in value.entries.indexed) ...[
          if (i > 0) SizedBox(height: t.space2),
          CookHistoryEntry(
            entry: entry,
            recipe: recipe.summary,
            history: value,
            now: now,
          ),
        ],
      ]),
      AsyncError(:final error) => scrollable([
        FailureView(
          error: error,
          onRetry: () => ref.invalidate(recipeCookHistoryProvider(recipeId)),
        ),
      ]),
      // The history is there but not the recipe it is shown for.
      _ when recipeAsync.hasError && recipe == null => scrollable([
        FailureView(
          error: recipeAsync.error!,
          notFoundMessage: l10n.recipeNotFound,
          onRetry: () => ref.invalidate(recipeProvider(recipeId)),
        ),
      ]),
      _ => Padding(
        padding: EdgeInsets.all(t.space6),
        child: const LoadingIndicator(),
      ),
    };

    return UpScope(
      onUp: () => context.go('/'),
      child: Scaffold(
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: t.sizeWide),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      t.space5,
                      t.space3,
                      t.space5,
                      t.space3,
                    ),
                    child: Row(
                      children: [
                        RoundIconButton(
                          icon: Icons.arrow_back_rounded,
                          label: l10n.back,
                          onPressed: () => context.canPop()
                              ? context.pop()
                              : context.go('/'),
                        ),
                        SizedBox(width: t.space3),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  l10n.cookHistoryTitle,
                                  style: t.titleL.copyWith(color: t.ink),
                                ),
                              ),
                              if (recipe != null)
                                Text(
                                  recipe.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.caption.copyWith(color: t.inkMuted),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(child: body),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
