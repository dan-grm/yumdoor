import 'page_background_stub.dart'
    if (dart.library.js_interop) 'page_background_web.dart';

/// The color of what surrounds the app's own surface: in the web build the
/// page behind Flutter, which the browser continues into the status bar
/// (docs/ARCHITECTURE.md#platform-abstraction). Nothing in native apps, where
/// Flutter draws up to the edges.
abstract interface class PageBackground {
  /// The page background for the current platform.
  factory PageBackground() = PlatformPageBackground;

  /// Shows [argb], an opaque 0xAARRGGBB color.
  void show(int argb);
}

/// [argb] as a CSS hex color, without its alpha.
String cssColor(int argb) =>
    '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
