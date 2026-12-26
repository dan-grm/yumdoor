import 'package:flutter/widgets.dart';

import '../../design/design.dart';

/// What the device takes up at the edges of the screen (notch, home
/// indicator), wherever in the app one asks: a [SafeArea] removes it from the
/// [MediaQuery] its children see. Without one, the [View] tells.
class DisplayPadding extends InheritedWidget {
  const DisplayPadding({
    super.key,
    required this.padding,
    required super.child,
  });

  final EdgeInsets padding;

  static EdgeInsets of(BuildContext context) {
    final padding = context
        .dependOnInheritedWidgetOfExactType<DisplayPadding>()
        ?.padding;
    if (padding != null) return padding;
    final view = View.of(context);
    return EdgeInsets.fromViewPadding(view.padding, view.devicePixelRatio);
  }

  @override
  bool updateShouldNotify(DisplayPadding oldWidget) =>
      oldWidget.padding != padding;
}

/// Whether the screen is wide enough for two columns (`size-wide`: tablets,
/// phones in landscape). Every screen decides on the window width inside the
/// safe area (notches, rounded corners), so they switch together on the same
/// device.
bool isWideLayout(BuildContext context) =>
    _safeWidth(context) >= context.tokens.sizeWide;

/// Whether the editor shows ingredients and steps side by side: from one and
/// a half times [isWideLayout]'s width (laptops and desktops), where each
/// column still has room for its fields.
bool isTwoColumnEditor(BuildContext context) =>
    _safeWidth(context) >= context.tokens.sizeWide * 1.5;

double _safeWidth(BuildContext context) =>
    MediaQuery.sizeOf(context).width - DisplayPadding.of(context).horizontal;
