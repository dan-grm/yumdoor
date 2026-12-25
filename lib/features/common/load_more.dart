import 'package:flutter/material.dart';

import '../../design/components/buttons.dart';
import '../../design/design.dart';
import '../../l10n/l10n.dart';
import 'loading_indicator.dart';

/// The end of the recipes loaded so far: loads the next page as soon as it is
/// built, or offers to retry when that [failed]. Needs a new key for every
/// page.
class LoadMore extends StatefulWidget {
  const LoadMore({super.key, required this.failed, required this.onLoadMore});

  final bool failed;
  final VoidCallback onLoadMore;

  @override
  State<LoadMore> createState() => _LoadMoreState();
}

class _LoadMoreState extends State<LoadMore> {
  @override
  void initState() {
    super.initState();
    _loadAfterFrame();
  }

  @override
  void didUpdateWidget(LoadMore oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The list may have been loading again, which ignores the first call.
    if (!widget.failed) _loadAfterFrame();
  }

  /// [LoadMore.onLoadMore] does nothing while a page is loading.
  void _loadAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onLoadMore();
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: t.space4),
      child: !widget.failed
          ? const LoadingIndicator()
          : Column(
              children: [
                Text(
                  l10n.searchLoadMoreFailed,
                  textAlign: TextAlign.center,
                  style: t.body.copyWith(color: t.ink),
                ),
                SizedBox(height: t.space2),
                PillButton(
                  label: l10n.retry,
                  onPressed: widget.onLoadMore,
                  kind: PillButtonKind.secondary,
                  compact: true,
                ),
              ],
            ),
    );
  }
}
