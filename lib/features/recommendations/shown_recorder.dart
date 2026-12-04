import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/calendar_day.dart';
import 'recommendation_providers.dart';

/// Records the suggestion of [recipeId] as shown on [day] in the
/// recommendation memory, once at least half of [child] is on screen: inside
/// every scrolling area around it, on a route and tab that are visible.
///
/// Records once per widget, recipe and day; the memory itself also keeps one
/// record per recipe and day.
class ShownRecorder extends ConsumerStatefulWidget {
  const ShownRecorder({
    super.key,
    required this.recipeId,
    required this.day,
    required this.child,
  });

  final int recipeId;
  final CalendarDay day;
  final Widget child;

  /// How much of the suggestion has to be on screen to count as shown.
  static const minVisibleFraction = 0.5;

  @override
  ConsumerState<ShownRecorder> createState() => _ShownRecorderState();
}

class _ShownRecorderState extends ConsumerState<ShownRecorder> {
  /// The scroll positions of every scrolling area around the child, nearest
  /// first.
  final _scrollables = <ScrollableState>[];
  var _recorded = false;
  var _active = true;
  var _checkScheduled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _unlisten();
    for (
      var scrollable = Scrollable.maybeOf(context);
      scrollable != null;
      scrollable = Scrollable.maybeOf(scrollable.context)
    ) {
      _scrollables.add(scrollable);
      scrollable.position.addListener(_scheduleCheck);
    }
  }

  @override
  void didUpdateWidget(ShownRecorder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.recipeId != widget.recipeId || oldWidget.day != widget.day) {
      _recorded = false;
    }
  }

  @override
  void dispose() {
    _unlisten();
    super.dispose();
  }

  void _unlisten() {
    for (final scrollable in _scrollables) {
      scrollable.position.removeListener(_scheduleCheck);
    }
    _scrollables.clear();
  }

  /// Checks after the next layout, when positions are known.
  void _scheduleCheck() {
    if (_recorded || _checkScheduled) return;
    _checkScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkScheduled = false;
      _check();
    });
    // A scroll has laid out already; make sure there is a frame to wait for.
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _check() {
    if (!mounted || _recorded || !_active || !_isVisible()) return;
    _recorded = true;
    unawaited(
      ref
          .read(recommendationMemoryControllerProvider.notifier)
          .recordShown(widget.recipeId, widget.day),
    );
  }

  /// Whether at least [ShownRecorder.minVisibleFraction] of the child is
  /// inside every scrolling area around it.
  bool _isVisible() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    final bounds = _globalRect(box);
    final area = bounds.width * bounds.height;
    if (area <= 0) return false;
    var visible = bounds;
    for (final scrollable in _scrollables) {
      final viewport = scrollable.context.findRenderObject();
      if (viewport is! RenderBox || !viewport.attached || !viewport.hasSize) {
        return false;
      }
      visible = visible.intersect(_globalRect(viewport));
      if (visible.width <= 0 || visible.height <= 0) return false;
    }
    return visible.width * visible.height >=
        area * ShownRecorder.minVisibleFraction;
  }

  static Rect _globalRect(RenderBox box) => MatrixUtils.transformRect(
    box.getTransformTo(null),
    Offset.zero & box.size,
  );

  @override
  Widget build(BuildContext context) {
    // Not on a covered route or a hidden tab; checked again once it shows.
    _active = TickerMode.valuesOf(context).enabled;
    _scheduleCheck();
    return widget.child;
  }
}
