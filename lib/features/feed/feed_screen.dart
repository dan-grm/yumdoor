import 'dart:async';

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
import '../common/user_avatar.dart';
import '../common/up_scope.dart';
import '../cook_log/cook_log_entry.dart';
import 'feed_providers.dart';

/// Where [FeedScreen] is.
const feedPath = '/feed';

/// What everyone in the space cooked, rated and wrote, newest first. Opened
/// with "Alle anzeigen" on the start screen. Loads more while scrolling and
/// reloads on pull to refresh. Offline it shows the first page as last read,
/// read-only, with when that was.
class FeedScreen extends ConsumerWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final feed = ref.watch(feedProvider);
    final now = ref.watch(clockProvider)();

    Future<void> refresh() async {
      ref
        ..invalidate(feedProvider)
        ..invalidate(userPicturesProvider);
      try {
        await ref.read(feedProvider.future);
      } on Object catch (error) {
        // The old entries stay, so the screen itself shows nothing.
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(failureMessage(context, error))),
          );
        }
      }
    }

    final Widget body = switch (feed) {
      // While it reloads, the entries stay until the new ones are there.
      AsyncValue(value: final state?) when state.items.isEmpty => _Scrollable(
        onRefresh: refresh,
        children: [
          if (state.cachedAt case final cachedAt?) ...[
            OfflineAsOf(cachedAt: cachedAt, now: now),
            SizedBox(height: t.space3),
          ],
          Text(l10n.feedEmpty, style: t.body.copyWith(color: t.inkMuted)),
        ],
      ),
      AsyncValue(value: final state?) => _Entries(
        state: state,
        now: now,
        onRefresh: refresh,
      ),
      AsyncError(:final error) => _Scrollable(
        onRefresh: refresh,
        children: [
          FailureView(
            error: error,
            onRetry: () => ref.invalidate(feedProvider),
          ),
        ],
      ),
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
                          child: Semantics(
                            header: true,
                            child: Text(
                              l10n.feedTitle,
                              style: t.titleL.copyWith(color: t.ink),
                            ),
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

EdgeInsets _padding(YumdoorTokens t) =>
    EdgeInsets.fromLTRB(t.space5, 0, t.space5, t.space6);

/// A list that can be pulled to refresh although it is short.
class _Scrollable extends StatelessWidget {
  const _Scrollable({required this.onRefresh, required this.children});

  final Future<void> Function() onRefresh;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: _padding(t),
        children: children,
      ),
    );
  }
}

class _Entries extends ConsumerWidget {
  const _Entries({
    required this.state,
    required this.now,
    required this.onRefresh,
  });

  final FeedState state;
  final DateTime now;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final items = state.items;
    final hasFooter = state.next != null;
    final cachedAt = state.cachedAt;
    // The note "Offline · Stand vom …" above the entries, if they are stored.
    final header = cachedAt == null ? 0 : 1;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: _padding(t),
        itemCount: header + items.length + (hasFooter ? 1 : 0),
        separatorBuilder: (_, _) => SizedBox(height: t.space2),
        itemBuilder: (context, position) {
          if (cachedAt != null && position == 0) {
            return Padding(
              padding: EdgeInsets.only(bottom: t.space1),
              child: OfflineAsOf(cachedAt: cachedAt, now: now),
            );
          }
          final index = position - header;
          if (index == items.length) {
            // Built when the end of the list comes into view.
            return _Footer(
              key: ValueKey(items.length),
              state: state,
              onLoad: () =>
                  unawaited(ref.read(feedProvider.notifier).loadMore()),
            );
          }
          final log = items[index];
          return CookLogEntryCard(
            log: log,
            now: now,
            detailed: true,
            own:
                state.userId != null && log.entry.createdBy?.id == state.userId,
            fromCache: cachedAt != null,
          );
        },
      ),
    );
  }
}

/// The end of the list while there is more: starts loading it as soon as it
/// is built, unless that failed, then it offers to try again.
class _Footer extends StatefulWidget {
  const _Footer({super.key, required this.state, required this.onLoad});

  final FeedState state;
  final VoidCallback onLoad;

  @override
  State<_Footer> createState() => _FooterState();
}

class _FooterState extends State<_Footer> {
  @override
  void initState() {
    super.initState();
    if (widget.state.moreError == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onLoad();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    if (widget.state.moreError case final error?) {
      return Column(
        children: [
          Text(
            '${l10n.feedLoadMoreFailed} ${failureMessage(context, error)}',
            style: t.caption.copyWith(color: t.inkMuted),
            textAlign: TextAlign.center,
          ),
          TextButton(
            onPressed: widget.onLoad,
            child: Text(l10n.retry, style: t.label.copyWith(color: t.sage)),
          ),
        ],
      );
    }
    return Padding(
      padding: EdgeInsets.all(t.space4),
      child: const LoadingIndicator(),
    );
  }
}
