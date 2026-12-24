import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'platform_providers.dart';

/// Keeps what surrounds the app (see [pageBackgroundProvider]) in [color].
class PageBackgroundSync extends ConsumerStatefulWidget {
  const PageBackgroundSync({
    super.key,
    required this.color,
    required this.child,
  });

  final Color color;
  final Widget child;

  @override
  ConsumerState<PageBackgroundSync> createState() => _PageBackgroundSyncState();
}

class _PageBackgroundSyncState extends ConsumerState<PageBackgroundSync> {
  void _show() =>
      ref.read(pageBackgroundProvider).show(widget.color.toARGB32());

  @override
  void initState() {
    super.initState();
    _show();
  }

  @override
  void didUpdateWidget(PageBackgroundSync oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.color != widget.color) _show();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
