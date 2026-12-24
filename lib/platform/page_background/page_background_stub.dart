import 'page_background.dart';

/// Native apps draw behind the status bar themselves.
class PlatformPageBackground implements PageBackground {
  @override
  void show(int argb) {}
}
