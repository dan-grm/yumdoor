import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design.dart';

const _fadeDuration = Duration(milliseconds: 400);

/// An [InkWell] that lights up for a moment when a long press triggers, so
/// the finger can be lifted. Lifting it is no tap then; a finger that moves
/// scrolls instead.
class LongPressInkWell extends StatefulWidget {
  const LongPressInkWell({
    super.key,
    required this.onTap,
    required this.onLongPress,
    this.borderRadius,
    required this.child,
  });

  final VoidCallback? onTap;

  /// `null` for a plain [InkWell].
  final VoidCallback? onLongPress;
  final BorderRadius? borderRadius;
  final Widget child;

  @override
  State<LongPressInkWell> createState() => _LongPressInkWellState();
}

class _LongPressInkWellState extends State<LongPressInkWell>
    with SingleTickerProviderStateMixin {
  late final _light = AnimationController(vsync: this, duration: _fadeDuration);

  @override
  void dispose() {
    _light.dispose();
    super.dispose();
  }

  void _longPressed() {
    HapticFeedback.mediumImpact();
    _light.reverse(from: 1);
    widget.onLongPress!();
  }

  @override
  Widget build(BuildContext context) {
    final color = context.tokens.sageSoft;
    return AnimatedBuilder(
      animation: _light,
      builder: (context, child) => DecoratedBox(
        decoration: BoxDecoration(
          color: color.withValues(alpha: _light.value),
          borderRadius: widget.borderRadius,
        ),
        child: child,
      ),
      child: InkWell(
        onTap: widget.onTap,
        onLongPress: widget.onLongPress == null ? null : _longPressed,
        borderRadius: widget.borderRadius,
        child: widget.child,
      ),
    );
  }
}
