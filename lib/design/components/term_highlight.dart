import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../design.dart';

const _dash = 4.0;
const _gap = 3.0;
const _lineWidth = 1.5;

/// Which [TermHighlight] below shows its details: one at a time, and none
/// after [close].
class TermDetailsController extends ChangeNotifier {
  Object? _open;

  bool _isOpen(Object term) => identical(_open, term);

  void _set(Object? term) {
    if (identical(_open, term)) return;
    _open = term;
    notifyListeners();
  }

  /// Hides the details shown, if any.
  void close() => _set(null);
}

/// Words in running text with a dashed underline in the color of links. A tap
/// shows [details] in a small card next to them; tapping them again, tapping
/// anywhere else or Escape closes it. The card stays on the screen and follows
/// the words when the text scrolls.
///
/// The text goes in a [TermTouchArea].
class TermHighlight extends StatefulWidget {
  const TermHighlight({
    super.key,
    required this.text,
    required this.style,
    required this.semanticsLabel,
    required this.controller,
    required this.details,
    this.screenPadding = EdgeInsets.zero,
  });

  /// The words as written.
  final String text;

  /// The running text's style around them.
  final TextStyle style;

  /// "Mehl, Menge anzeigen".
  final String semanticsLabel;
  final TermDetailsController controller;
  final WidgetBuilder details;

  /// What the device takes up at the edges of the screen; the card keeps
  /// clear of it.
  final EdgeInsets screenPadding;

  @override
  State<TermHighlight> createState() => _TermHighlightState();
}

class _TermHighlightState extends State<TermHighlight> {
  final _portal = OverlayPortalController();

  /// Groups the words and the card: taps in either aren't outside.
  final _group = Object();
  var _focused = false;

  bool get _open => widget.controller._isOpen(this);

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_update);
  }

  @override
  void didUpdateWidget(TermHighlight oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_update);
      widget.controller.addListener(_update);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_update);
    // Nothing else is open then.
    if (_open) widget.controller._open = null;
    super.dispose();
  }

  void _update() {
    if (_open == _portal.isShowing) return;
    setState(_portal.toggle);
  }

  void _toggle() => widget.controller._set(_open ? null : this);

  void _close() {
    if (_open) widget.controller.close();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radius = BorderRadius.circular(t.radiusS);
    final words = Text(
      widget.text,
      // The text around it is scaled already.
      textScaler: TextScaler.noScaling,
      style: widget.style.copyWith(color: t.sage),
    );
    return CallbackShortcuts(
      bindings: {
        if (_open) const SingleActivator(LogicalKeyboardKey.escape): _close,
      },
      child: OverlayPortal.overlayChildLayoutBuilder(
        controller: _portal,
        overlayChildBuilder: _card,
        child: _TermTarget(
          child: TapRegion(
            groupId: _group,
            onTapOutside: (_) => _close(),
            child: Semantics(
              button: true,
              expanded: _open,
              label: widget.semanticsLabel,
              onTap: _toggle,
              excludeSemantics: true,
              child: InkWell(
                onTap: _toggle,
                onFocusChange: (focused) => setState(() => _focused = focused),
                borderRadius: radius,
                child: CustomPaint(
                  foregroundPainter: _DashedLinePainter(t.sage),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      color: _open || _focused ? t.sageSoft : null,
                    ),
                    child: words,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(BuildContext context, OverlayChildLayoutInfo info) {
    final t = context.tokens;
    return CustomSingleChildLayout(
      delegate: _CardLayout(
        words: MatrixUtils.transformRect(
          info.childPaintTransform,
          Offset.zero & info.childSize,
        ),
        padding: widget.screenPadding + EdgeInsets.all(t.space3),
        gap: t.space2,
        maxWidth: t.sizeWide / 2,
      ),
      child: TapRegion(
        groupId: _group,
        child: Semantics(
          liveRegion: true,
          container: true,
          child: Material(
            color: t.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(t.radiusM),
              side: BorderSide(color: t.controlBorder),
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: t.space4,
                vertical: t.space3,
              ),
              child: widget.details(context),
            ),
          ),
        ),
      ),
    );
  }
}

/// Puts the card above the [words], or below them if there is more room, and
/// keeps it inside [padding].
class _CardLayout extends SingleChildLayoutDelegate {
  _CardLayout({
    required this.words,
    required this.padding,
    required this.gap,
    required this.maxWidth,
  });

  final Rect words;
  final EdgeInsets padding;
  final double gap;
  final double maxWidth;

  double _above() => words.top - gap - padding.top;
  double _below(Size size) => size.height - padding.bottom - words.bottom - gap;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final size = constraints.biggest;
    return BoxConstraints(
      maxWidth: math.max(
        0,
        math.min(maxWidth, size.width - padding.horizontal),
      ),
      maxHeight: math.max(0, math.max(_above(), _below(size))),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    double inside(double value, double min, double max) =>
        math.max(min, math.min(value, max));
    final y = childSize.height <= _above() || _above() >= _below(size)
        ? words.top - gap - childSize.height
        : words.bottom + gap;
    return Offset(
      inside(
        words.center.dx - childSize.width / 2,
        padding.left,
        size.width - padding.right - childSize.width,
      ),
      inside(y, padding.top, size.height - padding.bottom - childSize.height),
    );
  }

  @override
  bool shouldRelayout(_CardLayout old) =>
      old.words != words ||
      old.padding != padding ||
      old.gap != gap ||
      old.maxWidth != maxWidth;
}

/// A dashed line along the bottom.
class _DashedLinePainter extends CustomPainter {
  _DashedLinePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = _lineWidth;
    // Just below the baseline: the line height leaves room under it.
    final y = size.height - size.height / 8;
    for (var x = 0.0; x < size.width; x += _dash + _gap) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + _dash, size.width), y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedLinePainter old) => old.color != color;
}

/// Marks the words for the [TermTouchArea] around the text.
class _TermTarget extends SingleChildRenderObjectWidget {
  const _TermTarget({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderTermTarget();
}

class _RenderTermTarget extends RenderProxyBox {}

/// Makes the [TermHighlight]s in [child], a card with running text, easy to
/// hit: a tap next to one counts for it, within the size of a button. Taps on
/// other highlights and links stay theirs.
class TermTouchArea extends SingleChildRenderObjectWidget {
  const TermTouchArea({super.key, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderTermTouchArea(context.tokens.sizeTouch);

  @override
  void updateRenderObject(
    BuildContext context,
    // ignore: library_private_types_in_public_api
    _RenderTermTouchArea renderObject,
  ) => renderObject.minSize = context.tokens.sizeTouch;
}

class _RenderTermTouchArea extends RenderProxyBox {
  _RenderTermTouchArea(this.minSize);

  double minSize;

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final direct = BoxHitTestResult();
    super.hitTestChildren(direct, position: position);
    if (!direct.path.any(_takesTaps)) {
      if (_near(position) case (final target, final nearest)?) {
        return result.addWithPaintTransform(
          transform: target.getTransformTo(this),
          position: nearest,
          hitTest: (result, position) =>
              target.hitTest(result, position: position),
        );
      }
    }
    return super.hitTestChildren(result, position: position);
  }

  static bool _takesTaps(HitTestEntry entry) => switch (entry.target) {
    RenderPointerListener() => true,
    TextSpan(:final recognizer) => recognizer != null,
    _ => false,
  };

  /// The words closest to [position], if close enough, and the point in them.
  (_RenderTermTarget, Offset)? _near(Offset position) {
    (_RenderTermTarget, Offset)? best;
    var bestDistance = double.infinity;
    void visit(RenderObject object) {
      if (object is! _RenderTermTarget) return object.visitChildren(visit);
      final rect = MatrixUtils.transformRect(
        object.getTransformTo(this),
        Offset.zero & object.size,
      );
      final area = Rect.fromCenter(
        center: rect.center,
        width: math.max(rect.width, minSize),
        height: math.max(rect.height, minSize),
      );
      if (!area.contains(position)) return;
      final inside = rect.deflate(0.5);
      final nearest = Offset(
        position.dx.clamp(inside.left, inside.right),
        position.dy.clamp(inside.top, inside.bottom),
      );
      final distance = (nearest - position).distance;
      if (distance < bestDistance) {
        bestDistance = distance;
        best = (object, nearest);
      }
    }

    visitChildren(visit);
    return best;
  }
}
