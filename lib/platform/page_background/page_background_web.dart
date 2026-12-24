import 'package:web/web.dart' as web;

import 'page_background.dart';

/// Sets the `--page-background` property that `web/index.html` uses for the
/// page and for the strip that colors the iOS status bar, and its
/// `theme-color`, which other browsers use for their bars.
class PlatformPageBackground implements PageBackground {
  @override
  void show(int argb) {
    final color = cssColor(argb);
    (web.document.documentElement as web.HTMLElement?)?.style.setProperty(
      '--page-background',
      color,
    );
    // The first one is ours: Flutter appends its own (#flutterweb-theme).
    web.document
        .querySelector('meta[name="theme-color"]:not(#flutterweb-theme)')
        ?.setAttribute('content', color);
  }
}
