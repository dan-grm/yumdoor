import 'safe_area_insets_stub.dart'
    if (dart.library.js_interop) 'safe_area_insets_web.dart';

/// How far each edge of the screen is taken up by the device (home indicator,
/// notch), in logical pixels.
typedef EdgeInsetsValues = ({
  double left,
  double top,
  double right,
  double bottom,
});

const noInsets = (left: 0.0, top: 0.0, right: 0.0, bottom: 0.0);

/// The insets of the screen that Flutter doesn't know about: its web engine
/// always reports none (docs/ARCHITECTURE.md#platform-abstraction). None in
/// native apps, where Flutter reports them itself.
abstract interface class SafeAreaInsets {
  /// The insets for the current platform.
  factory SafeAreaInsets() = PlatformSafeAreaInsets;

  EdgeInsetsValues get current;

  /// The new insets whenever they change, such as when the phone is turned.
  Stream<EdgeInsetsValues> get changes;

  void dispose();
}
