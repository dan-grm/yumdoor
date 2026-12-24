import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Where the search bar is: a button on the start screen, the search field
/// on the search screen.
enum SearchBarPlace { home, search }

/// How long the search bar takes from one place to the other.
const searchFlightDuration = Duration(milliseconds: 280);

/// Lets the search bar move between the start screen and the search screen,
/// which are tabs, not routes, so a [Hero] can't.
///
/// The tab changes at once; the bar of the new screen ([SearchBarSlot]) starts
/// where the old one was, and the rest of the screen ([SearchFlightFade])
/// fades in around it. With reduced motion nothing moves.
///
/// Sits above the tabs. The search tab must be built before it is opened
/// (`StatefulShellBranch.preload`), as its field needs the focus right in the
/// tap: iOS opens the keyboard only then.
class SearchHandoffScope extends StatefulWidget {
  const SearchHandoffScope({
    super.key,
    required this.current,
    required this.child,
  });

  /// The tab that is open, if it is one of the two.
  final SearchBarPlace? current;
  final Widget child;

  @override
  State<SearchHandoffScope> createState() => SearchHandoff();
}

class SearchHandoff extends State<SearchHandoffScope>
    with SingleTickerProviderStateMixin {
  /// The one around [context], `null` outside of the main navigation.
  static SearchHandoff? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_Scope>()?.handoff;

  /// The focus of the field on the search screen.
  final fieldFocus = FocusNode(debugLabel: 'Search field');

  late final _controller = AnimationController(
    vsync: this,
    duration: searchFlightDuration,
    value: 1,
  );
  late final _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOutCubic,
  );
  final _slots = <SearchBarPlace, _RenderSlot>{};

  /// Whether the search was opened with the bar on the start screen, so that
  /// going back moves it back.
  var _openedHere = false;

  SearchBarPlace? _to;
  Rect? _from;

  /// However the user goes back (the system's back, the browser's, the tab),
  /// the bar moves back.
  @override
  void didUpdateWidget(SearchHandoffScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.current == oldWidget.current) return;
    if (oldWidget.current == SearchBarPlace.search) {
      if (_openedHere && widget.current == SearchBarPlace.home) {
        _fly(SearchBarPlace.search, SearchBarPlace.home);
      }
      _openedHere = false;
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    fieldFocus.dispose();
    super.dispose();
  }

  /// Gives the search field the focus, and with it the keyboard, and starts
  /// moving the bar there. Call it in the tap and open the tab right after.
  void toSearch() {
    if (fieldFocus.context == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) fieldFocus.requestFocus();
      });
    } else {
      // The hidden tab can't have the focus until it is rebuilt, which is
      // after the tap.
      for (final node in fieldFocus.ancestors) {
        if (!node.descendantsAreFocusable) node.descendantsAreFocusable = true;
      }
      fieldFocus.requestFocus();
    }
    _openedHere = true;
    _fly(SearchBarPlace.home, SearchBarPlace.search);
  }

  void _fly(SearchBarPlace from, SearchBarPlace to) {
    _to = to;
    _from = _slots[from]?.place;
    final target = _slots[to]?.place;
    final screen = Offset.zero & MediaQuery.sizeOf(context);
    // Not to or from a bar that is scrolled out of view.
    if (MediaQuery.disableAnimationsOf(context) ||
        _from == null ||
        !screen.overlaps(_from!) ||
        (target != null && !screen.overlaps(target))) {
      _controller.value = 1;
      return;
    }
    _controller.forward(from: 0).ignore();
  }

  /// Whether the bar is on its way, with the new screen fading in around it.
  bool get moving => _controller.isAnimating;

  /// How far the bar has arrived at [place]: 1 while nothing moves there.
  double _progress(SearchBarPlace place) => _to == place ? _curve.value : 1;

  @override
  Widget build(BuildContext context) =>
      _Scope(handoff: this, child: widget.child);
}

class _Scope extends InheritedWidget {
  const _Scope({required this.handoff, required super.child});

  final SearchHandoff handoff;

  @override
  bool updateShouldNotify(_Scope oldWidget) => handoff != oldWidget.handoff;
}

/// The search bar [child] at its [place]; see [SearchHandoffScope].
class SearchBarSlot extends SingleChildRenderObjectWidget {
  const SearchBarSlot({super.key, required this.place, required super.child});

  final SearchBarPlace place;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSlot(SearchHandoff.maybeOf(context), place);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    assert(
      (renderObject as _RenderSlot).location == place,
      'A slot stays at its place',
    );
  }
}

class _RenderSlot extends RenderProxyBox {
  _RenderSlot(this.handoff, this.location);

  final SearchHandoff? handoff;
  final SearchBarPlace location;

  /// Where the slot is on the screen, wherever its child is drawn.
  Rect? get place =>
      attached && hasSize ? localToGlobal(Offset.zero) & size : null;

  double get _progress => handoff?._progress(location) ?? 1;

  /// From the slot to where its child is drawn.
  Offset get _shift {
    final from = handoff?._from;
    final progress = _progress;
    return from == null || progress == 1
        ? Offset.zero
        : globalToLocal(from.topLeft) * (1 - progress);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    handoff?._slots[location] = this;
    handoff?._curve.addListener(_moved);
  }

  @override
  void detach() {
    handoff?._curve.removeListener(_moved);
    if (handoff?._slots[location] == this) handoff?._slots.remove(location);
    super.detach();
  }

  void _moved() {
    // The width may differ, on wide layouts.
    markNeedsLayout();
    markNeedsSemanticsUpdate();
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    final full = constraints.maxWidth;
    final from = handoff?._from?.width ?? full;
    final width = from + (full - from) * _progress;
    child.layout(
      BoxConstraints(minWidth: width, maxWidth: width),
      parentUsesSize: true,
    );
    size = constraints.constrain(Size(full, child.size.height));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child case final child?) context.paintChild(child, offset + _shift);
  }

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) {
    final shift = _shift;
    transform.translateByDouble(shift.dx, shift.dy, 0, 1);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintOffset(
        offset: _shift,
        position: position,
        hitTest: (result, transformed) =>
            child?.hitTest(result, position: transformed) ?? false,
      );
}

/// A part of the screen at [place] that fades in while the search bar moves
/// there.
class SearchFlightFade extends StatelessWidget {
  const SearchFlightFade({super.key, required this.place, required this.child});

  final SearchBarPlace place;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final handoff = SearchHandoff.maybeOf(context);
    if (handoff == null) return child;
    return FadeTransition(
      opacity: _ArrivalAnimation(handoff, place),
      child: child,
    );
  }
}

/// [SearchHandoff._progress] of a place as an animation.
class _ArrivalAnimation extends Animation<double>
    with AnimationWithParentMixin<double> {
  _ArrivalAnimation(this.handoff, this.place);

  final SearchHandoff handoff;
  final SearchBarPlace place;

  @override
  Animation<double> get parent => handoff._curve;

  @override
  double get value => handoff._progress(place);
}
