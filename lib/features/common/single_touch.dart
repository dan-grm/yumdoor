import 'dart:async';

import 'package:flutter/gestures.dart';

/// Tells taps with one finger from those with several, which are ignored:
/// once a second finger is on the screen, a tap [isAmbiguous] until all are
/// lifted.
///
/// It only watches the fingers, wherever they are, so scrolling works as
/// before. Assistive technologies act without a finger and always get through.
class SingleTouch {
  SingleTouch() {
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
  }

  final _down = <int>{};
  var _several = false;

  void dispose() =>
      GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);

  void _onPointer(PointerEvent event) {
    switch (event) {
      case PointerDownEvent():
        _down.add(event.pointer);
        if (_down.length > 1) _several = true;
      case PointerUpEvent() || PointerCancelEvent():
        _down.remove(event.pointer);
        // Not at once: the tap this finger ends comes right after.
        if (_down.isEmpty) {
          scheduleMicrotask(() {
            if (_down.isEmpty) _several = false;
          });
        }
    }
  }

  /// Whether several fingers are on the screen, or were since all were lifted:
  /// a tap now doesn't count.
  bool get isAmbiguous => _several;
}
