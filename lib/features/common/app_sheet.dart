import 'package:flutter/material.dart';

import '../../design/design.dart';

/// Shows a bottom sheet built by [builder], over the whole app: the barrier
/// also covers the main navigation, and behind the status bar the page is
/// dimmed along (`BarrierObserver`).
///
/// A sheet never reaches the top: it stays clear of the status bar and leaves
/// a little of the dimmed page in view, so its content has to scroll. It is as
/// tall as its content, up to about half the screen unless [tall].
///
/// With [bare] the content draws its own surface and handles its own drags.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool tall = true,
  bool bare = false,
}) {
  final t = context.tokens;
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: tall,
    showDragHandle: !bare,
    enableDrag: !bare,
    backgroundColor: bare ? Colors.transparent : t.surface,
    elevation: bare ? 0 : null,
    shape: appSheetShape(t),
    builder: (context) => LayoutBuilder(
      builder: (context, constraints) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: (constraints.maxHeight - t.space4).clamp(
            0,
            double.infinity,
          ),
        ),
        child: Builder(builder: builder),
      ),
    ),
  );
}

/// The outline of a bottom sheet: rounded at the top.
ShapeBorder appSheetShape(YumdoorTokens t) => RoundedRectangleBorder(
  borderRadius: BorderRadius.vertical(top: Radius.circular(t.radiusL)),
);
