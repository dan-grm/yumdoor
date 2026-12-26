import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/common/layout.dart';
import '../platform/safe_area/safe_area_insets.dart';
import 'platform_providers.dart';

/// Adds the insets of the screen that Flutter doesn't know about (see
/// [safeAreaInsetsProvider]) to the [MediaQuery] of [child], so that
/// [SafeArea] and Material's bars keep clear of them.
class SafeAreaSync extends ConsumerStatefulWidget {
  const SafeAreaSync({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<SafeAreaSync> createState() => _SafeAreaSyncState();
}

class _SafeAreaSyncState extends ConsumerState<SafeAreaSync> {
  late final StreamSubscription<EdgeInsetsValues> _changes;
  late EdgeInsetsValues _insets;

  @override
  void initState() {
    super.initState();
    final service = ref.read(safeAreaInsetsProvider);
    _insets = service.current;
    _changes = service.changes.listen(
      (insets) => setState(() => _insets = insets),
    );
  }

  @override
  void dispose() {
    unawaited(_changes.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final (:left, :top, :right, :bottom) = _insets;
    final viewPadding = EdgeInsets.fromLTRB(
      math.max(left, media.viewPadding.left),
      math.max(top, media.viewPadding.top),
      math.max(right, media.viewPadding.right),
      math.max(bottom, media.viewPadding.bottom),
    );
    return DisplayPadding(
      padding: viewPadding,
      child: MediaQuery(
        data: media.copyWith(
          viewPadding: viewPadding,
          // As Flutter defines it: without what the keyboard covers.
          padding: (viewPadding - media.viewInsets).clamp(
            EdgeInsets.zero,
            viewPadding,
          ) as EdgeInsets,
        ),
        child: widget.child,
      ),
    );
  }
}
