import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/offline.dart';
import '../../app/repository_providers.dart';
import '../../core/failures.dart';
import '../../design/design.dart';
import '../../domain/models/cook_log.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../feed/feed_providers.dart';
import '../recipe/cook_history_providers.dart';
import '../recipe/recipe_providers.dart';
import 'cook_log_screen.dart';

enum _Action { edit, delete }

/// The menu of one of the current user's own cook log entries: "Bearbeiten"
/// opens the cook log screen in edit mode, "Löschen" asks first. Offline both
/// are disabled, with the reason.
class CookLogMenu extends ConsumerWidget {
  const CookLogMenu({
    super.key,
    required this.entryId,
    required this.recipeId,
    this.fromCache = false,
  });

  final int entryId;
  final int recipeId;

  /// The entry is shown from the offline cache: the actions are disabled
  /// even while the app doesn't count as offline (a request timed out).
  final bool fromCache;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final offline = ref.watch(isOfflineProvider) || fromCache;
    return PopupMenuButton<_Action>(
      tooltip: l10n.cookLogMenu,
      icon: Icon(Icons.more_vert_rounded, color: t.inkMuted),
      padding: EdgeInsets.zero,
      style: IconButton.styleFrom(
        minimumSize: Size.square(t.sizeTouch),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onSelected: (action) {
        switch (action) {
          case _Action.edit:
            unawaited(context.push(cookLogEditLocation(recipeId, entryId)));
          case _Action.delete:
            unawaited(confirmAndDeleteCookLog(context, ref, entryId, recipeId));
        }
      },
      itemBuilder: (context) => [
        if (offline)
          PopupMenuItem<_Action>(
            enabled: false,
            child: Text(
              l10n.offlineWriteDisabled,
              style: t.caption.copyWith(color: t.inkMuted),
            ),
          ),
        PopupMenuItem(
          value: _Action.edit,
          enabled: !offline,
          child: Text(l10n.cookLogMenuEdit),
        ),
        PopupMenuItem(
          value: _Action.delete,
          enabled: !offline,
          child: Text(l10n.cookLogMenuDelete),
        ),
      ],
    );
  }
}

/// Asks "Eintrag löschen?" and deletes the entry if the user agrees. The
/// lists drop it in place; if the server refuses, a snackbar says why and
/// the entry stays.
Future<void> confirmAndDeleteCookLog(
  BuildContext context,
  WidgetRef ref,
  int entryId,
  int recipeId,
) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) {
      final t = context.tokens;
      return AlertDialog(
        title: Text(l10n.cookLogDeleteTitle),
        content: Text(l10n.cookLogDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cookLogDeleteKeep),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: t.danger),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.cookLogDeleteConfirm),
          ),
        ],
      );
    },
  );
  if (confirmed != true || !context.mounted) return;
  try {
    await ref.read(cookLogRepositoryProvider).delete(entryId);
  } on NotFoundFailure {
    // Gone already: the lists should say so as well.
  } on Failure catch (failure) {
    if (context.mounted) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            l10n.cookLogDeleteFailed(failureMessage(context, failure)),
          ),
        ),
      );
    }
    return;
  }
  messenger.showSnackBar(SnackBar(content: Text(l10n.cookLogDeleted)));
  if (!context.mounted) return;
  refreshAfterCookLogChange(ref, recipeId, removed: entryId);
}

/// Makes the lists and the recipe show an edited ([edited]) or deleted
/// ([removed]) entry of [recipeId].
void refreshAfterCookLogChange(
  WidgetRef ref,
  int recipeId, {
  CookLog? edited,
  int? removed,
}) {
  if (ref.exists(feedProvider)) {
    final feed = ref.read(feedProvider.notifier);
    if (edited != null) feed.replaceEntry(edited);
    if (removed != null) feed.removeEntry(removed);
  }
  ref.invalidate(recipeCookHistoryProvider(recipeId));
  // The rating and last cooked date of the recipe may have changed.
  ref.invalidate(recipeProvider(recipeId));
}
