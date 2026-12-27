import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'barrier_observer.dart';
import 'platform_providers.dart';

/// Keeps what surrounds the app (see [pageBackgroundProvider]) in [color],
/// dimmed while a sheet or dialog dims the app ([BarrierObserver]).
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
  late final BarrierObserver _barriers = ref.read(barrierObserverProvider);
  int? _shown;

  void _show() {
    final color = _barriers.dim(widget.color).toARGB32();
    if (color == _shown) return;
    _shown = color;
    ref.read(pageBackgroundProvider).show(color);
  }

  @override
  void initState() {
    super.initState();
    _barriers.addListener(_show);
    _show();
  }

  @override
  void dispose() {
    _barriers.removeListener(_show);
    super.dispose();
  }

  @override
  void didUpdateWidget(PageBackgroundSync oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.color != widget.color) _show();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
