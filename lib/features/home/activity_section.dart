import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/offline.dart';
import '../../core/failures.dart';
import '../../design/design.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/offline_as_of.dart';
import '../cook_log/cook_log_entry.dart';
import '../feed/feed_screen.dart';
import 'home_providers.dart';

/// "Was andere kochen" on the start screen: the last cook log entries of
/// other users, each with who cooked what, the rating, how long ago and the
/// comment. A row opens the recipe.
///
/// It loads on its own, so a failure shows here and leaves the rest of the
/// start screen alone. Offline it shows the entries of the feed as last read,
/// with when that was; without those it is one line saying it needs the
/// server. Comments are untrusted: they are shown as plain text, at most two
/// lines.
class ActivitySection extends ConsumerWidget {
  const ActivitySection({super.key, required this.now});

  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final activity = ref.watch(othersActivityProvider);
    // While it reloads, the entries stay until the new ones are there.
    final Widget body = switch (activity) {
      AsyncValue(value: final value?) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (value.cachedAt case final cachedAt?) ...[
            OfflineAsOf(cachedAt: cachedAt, now: now),
            SizedBox(height: t.space2),
          ],
          if (value.items.isEmpty)
            Text(
              l10n.homeActivityEmpty,
              style: t.body.copyWith(color: t.inkMuted),
            ),
          for (final (i, log) in value.items.indexed) ...[
            if (i > 0) SizedBox(height: t.space2),
            CookLogEntryCard(log: log, now: now),
          ],
        ],
      ),
      // Nothing stored for offline use. After a mere timeout, the failure
      // below offers to try again.
      AsyncError(error: OfflineFailure()) when ref.watch(isOfflineProvider) =>
        Text(
          l10n.homeActivityOffline,
          style: t.caption.copyWith(color: t.inkMuted),
        ),
      AsyncError(:final error) => Row(
        children: [
          Expanded(
            child: Text(
              '${l10n.homeActivityFailed} ${failureMessage(context, error)}',
              style: t.caption.copyWith(color: t.inkMuted),
            ),
          ),
          TextButton(
            onPressed: () => ref.invalidate(othersActivityProvider),
            child: Text(l10n.retry, style: t.label.copyWith(color: t.sage)),
          ),
        ],
      ),
      _ => const _Placeholders(),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.homeActivity,
                      style: t.titleS.copyWith(color: t.ink),
                    ),
                  ),
                  Text(
                    l10n.homeActivitySubtitle,
                    style: t.caption.copyWith(color: t.inkMuted),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () => unawaited(context.push(feedPath)),
              child: Text(
                l10n.feedShowAll,
                style: t.label.copyWith(color: t.sage),
              ),
            ),
          ],
        ),
        SizedBox(height: t.space3),
        body,
      ],
    );
  }
}

/// Boxes where the entries will be, while they load.
class _Placeholders extends StatelessWidget {
  const _Placeholders();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ExcludeSemantics(
      child: Column(
        children: [
          for (var i = 0; i < 2; i++) ...[
            if (i > 0) SizedBox(height: t.space2),
            DecoratedBox(
              decoration: BoxDecoration(
                color: t.sageSoft,
                borderRadius: BorderRadius.circular(t.radiusM),
              ),
              child: SizedBox(width: double.infinity, height: t.sizeTouch),
            ),
          ],
        ],
      ),
    );
  }
}
