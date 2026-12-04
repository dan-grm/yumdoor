import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/calendar_day.dart';
import 'recommendation_providers.dart';

/// Records the suggestion of [recipeId] as shown on [day] in the
/// recommendation memory once at least half of [child] has been on screen
/// for [ShownRecorder.dwell]: inside every scrolling area around it, on a
/// route and tab that are visible, while the app is in the foreground.
/// Scrolling past doesn't count.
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

  /// How long it has to stay on screen to count as shown.
  static const dwell = Duration(seconds: 1);

  @override
  ConsumerState<ShownRecorder> createState() => _ShownRecorderState();
}

class _ShownRecorderState extends ConsumerState<ShownRecorder> {
  /// Every scrolling area around the child, nearest first, with the
  /// position listened to.
  final _scrollables = <(ScrollableState, ScrollPosition)>[];
  var _recorded = false;
  var _active = true;
  var _checkScheduled = false;

  /// Runs while the child is on screen, to record it after
  /// [ShownRecorder.dwell].
  Timer? _dwell;

  /// Not while the app is in the background or its tab is hidden.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) => state == AppLifecycleState.resumed
          ? _scheduleCheck()
          : _cancelDwell(),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _listen();
  }

  void _listen() {
    _unlisten();
    // Depends on the nearest one only; the outer ones are found from there.
    for (
      ScrollableState? scrollable = Scrollable.maybeOf(context);
      scrollable != null;
      scrollable = scrollable.context.findAncestorStateOfType<ScrollableState>()
    ) {
      final position = scrollable.position..addListener(_scheduleCheck);
      _scrollables.add((scrollable, position));
    }
  }

  @override
  void didUpdateWidget(ShownRecorder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.recipeId != widget.recipeId || oldWidget.day != widget.day) {
      _recorded = false;
      _cancelDwell();
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _unlisten();
    _cancelDwell();
    super.dispose();
  }

  void _unlisten() {
    for (final (_, position) in _scrollables) {
      position.removeListener(_scheduleCheck);
    }
    _scrollables.clear();
  }

  void _cancelDwell() {
    _dwell?.cancel();
    _dwell = null;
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

  /// Starts the dwell while the child is on screen, stops it while not.
  void _check() {
    if (!mounted || _recorded) return;
    // An outer scrolling area may have replaced its position.
    if (_scrollables.any((e) => e.$1.position != e.$2)) _listen();
    if (!_onScreen) {
      _cancelDwell();
      return;
    }
    _dwell ??= Timer(ShownRecorder.dwell, _record);
  }

  void _record() {
    _dwell = null;
    // Checked again: a layout change may have moved it away meanwhile.
    if (!mounted || _recorded || !_onScreen) return;
    _recorded = true;
    unawaited(
      ref
          .read(recommendationMemoryControllerProvider.notifier)
          .recordShown(widget.recipeId, widget.day),
    );
  }

  bool get _onScreen =>
      _active &&
      (WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed) ==
          AppLifecycleState.resumed &&
      _isVisible();

  /// Whether at least [ShownRecorder.minVisibleFraction] of the child is
  /// inside every scrolling area around it.
  bool _isVisible() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    final bounds = _globalRect(box);
    final area = bounds.width * bounds.height;
    if (area <= 0) return false;
    var visible = bounds;
    for (final (scrollable, _) in _scrollables) {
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
    // Not on a covered route (a dialog or sheet too) or a hidden tab;
    // checked again once it shows.
    _active =
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.of(context)?.isCurrent ?? true);
    if (!_active) _cancelDwell();
    _scheduleCheck();
    return widget.child;
  }
}
