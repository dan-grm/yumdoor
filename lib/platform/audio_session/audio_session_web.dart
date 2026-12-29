import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

/// The page's audio session (`navigator.audioSession`, Safari only), shared by
/// the timer chime and the video that keeps the screen on.
///
/// `playback` is heard on silent but can stop music from other apps; `ambient`
/// mixes with it. The chime needs the first while it plays, the video wants
/// the second all the time, so the chime wins and the video's choice comes
/// back afterwards.
abstract final class WebAudioSession {
  static bool _chime = false;
  static bool _silentVideo = false;

  static set chime(bool plays) {
    _chime = plays;
    _apply();
  }

  static set silentVideo(bool plays) {
    _silentVideo = plays;
    _apply();
  }

  static void _apply() {
    final navigator = web.window.navigator as JSObject;
    if (!navigator.has('audioSession')) return;
    final type = _chime
        ? 'playback'
        : _silentVideo
        ? 'ambient'
        : 'auto';
    navigator
        .getProperty<JSObject>('audioSession'.toJS)
        .setProperty('type'.toJS, type.toJS);
  }
}
