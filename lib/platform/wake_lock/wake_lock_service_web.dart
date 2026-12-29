import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import '../audio_session/audio_session_web.dart';
import 'silent_video.dart';
import 'wake_lock_service.dart';

/// Screen Wake Lock API, or a silent video where that has no effect.
///
/// Browsers release the lock whenever the page is hidden, so it is requested
/// again on `visibilitychange` while [acquire] is in effect. Safari grants the
/// first one only shortly after a tap, so every tap requests it again while it
/// is wanted but not held.
///
/// In home-screen apps on iOS and iPadOS before 18.4 the request succeeds, but
/// the screen still turns off (WebKit bug 254545). There a video plays
/// instead. WebKit 17 keeps the screen on for a video only if it has a sound
/// track, isn't muted and has no `loop` attribute
/// (`HTMLMediaElement::shouldDisableSleep`), so the video is silent rather than
/// muted and is rewound by hand.
class PlatformWakeLockService implements WakeLockService {
  /// Tests choose [useVideo] and replace the element with [createVideo].
  PlatformWakeLockService({
    bool? useVideo,
    web.HTMLVideoElement Function()? createVideo,
  }) : _useVideo = useVideo ?? _lockHasNoEffect,
       _createVideo = createVideo ?? web.HTMLVideoElement.new {
    if (!_useVideo && !_navigator.has('wakeLock')) {
      _status = WakeLockStatus.unsupported;
      return;
    }
    web.document.addEventListener('visibilitychange', _onVisibility);
    for (final type in _tapEvents) {
      web.document.addEventListener(type, _onTap, true.toJS);
    }
  }

  static JSObject get _navigator => web.window.navigator as JSObject;

  /// A home-screen app on iOS or iPadOS before 18.4. The user agent doesn't
  /// tell: iPadOS reports itself as a Mac. `Iterator` arrived with 18.4.
  static bool get _lockHasNoEffect =>
      _navigator['standalone'].dartify() == true &&
      web.window.navigator.maxTouchPoints > 1 &&
      !(web.window as JSObject).has('Iterator');

  /// Safari lets a video with sound start in these.
  static const _tapEvents = ['touchend', 'click'];

  final bool _useVideo;
  final web.HTMLVideoElement Function() _createVideo;
  final _changes = StreamController<WakeLockStatus>.broadcast();
  web.WakeLockSentinel? _sentinel;
  web.HTMLVideoElement? _video;
  Timer? _retry;
  WakeLockStatus _status = WakeLockStatus.inactive;
  bool _wanted = false;

  late final JSFunction _onVisibility = ((web.Event _) {
    if (!_wanted) return;
    if (_isVisible) {
      unawaited(_request());
    } else if (_useVideo) {
      _set(WakeLockStatus.inactive);
    }
  }).toJS;

  late final JSFunction _onTap = ((web.Event _) {
    if (_wanted && _status != WakeLockStatus.active) {
      unawaited(_request(tapped: true));
    }
  }).toJS;

  static bool get _isVisible => web.document.visibilityState == 'visible';

  @override
  WakeLockStatus get status => _status;

  @override
  Stream<WakeLockStatus> get statusChanges => _changes.stream;

  @override
  Future<WakeLockStatus> acquire() async {
    if (_status == WakeLockStatus.unsupported) return _status;
    _wanted = true;
    if (_status != WakeLockStatus.active) await _request();
    return _status;
  }

  @override
  Future<void> release() async {
    _wanted = false;
    _retry?.cancel();
    if (_status != WakeLockStatus.unsupported) _set(WakeLockStatus.inactive);
    if (_video case final video?) {
      video
        ..pause()
        ..remove();
      WebAudioSession.silentVideo = false;
    }
    final sentinel = _sentinel;
    _sentinel = null;
    if (sentinel != null && !sentinel.released) {
      await sentinel.release().toDart;
    }
  }

  Future<void> _request({bool tapped = false}) async {
    _retry?.cancel();
    try {
      await (_useVideo ? _playVideo() : _lock());
    } on Object {
      // A tap and the page showing again can both request it; one success
      // is enough. A hidden page is retried on the next visibilitychange.
      if (!_wanted || _status == WakeLockStatus.active) return;
      _set(
        !_isVisible
            ? WakeLockStatus.inactive
            : tapped
            ? WakeLockStatus.denied
            : WakeLockStatus.needsTap,
      );
    }
  }

  Future<void> _lock() async {
    final sentinel = await web.window.navigator.wakeLock
        .request('screen')
        .toDart;
    final held = _sentinel;
    if (!_wanted || (held != null && !held.released)) {
      // Released, or granted to another request, while this one was pending.
      await sentinel.release().toDart;
      return;
    }
    _sentinel = sentinel;
    sentinel.onrelease = (web.Event _) {
      if (identical(_sentinel, sentinel)) _lost();
    }.toJS;
    _set(WakeLockStatus.active);
  }

  Future<void> _playVideo() async {
    final video = _video ??= _makeVideo();
    if (!video.isConnected) web.document.body!.append(video);
    WebAudioSession.silentVideo = true;
    await video.play().toDart.timeout(const Duration(seconds: 3));
    // No `playing` event comes if the system had already resumed it.
    _onPlaying(video);
  }

  void _onPlaying(web.HTMLVideoElement video) {
    if (_wanted) {
      _set(WakeLockStatus.active);
    } else {
      video.pause();
    }
  }

  web.HTMLVideoElement _makeVideo() {
    final video = _createVideo()
      ..src = silentVideoUrl
      ..playsInline = true
      ..tabIndex = -1
      ..setAttribute('aria-hidden', 'true')
      ..setAttribute('disableremoteplayback', '')
      ..setAttribute('disablepictureinpicture', '')
      // In the page, not `display: none`: what isn't rendered may be paused.
      ..style.cssText =
          'position:fixed;top:0;left:0;width:1px;height:1px;opacity:0.01;'
          'pointer-events:none';
    void on(String type, void Function() handle) =>
        video.addEventListener(type, ((web.Event _) => handle()).toJS);
    // Also when starting took longer than the timeout.
    on('playing', () => _onPlaying(video));
    on('timeupdate', () {
      if (video.currentTime > video.duration / 2) video.currentTime = 0;
    });
    // The system paused it, e.g. for a call, or it wasn't rewound in time.
    on('pause', _lost);
    on('ended', _lost);
    return video;
  }

  /// Lost without [release]: requested again after a moment, so that a
  /// platform that keeps taking it away isn't asked in a tight loop.
  void _lost() {
    if (!_wanted || _status != WakeLockStatus.active) return;
    _set(WakeLockStatus.inactive);
    _retry?.cancel();
    if (_isVisible) {
      _retry = Timer(const Duration(seconds: 1), () {
        if (_wanted) unawaited(_request());
      });
    }
  }

  void _set(WakeLockStatus status) {
    if (status == _status || _changes.isClosed) return;
    _status = status;
    _changes.add(status);
  }

  @override
  void dispose() {
    web.document.removeEventListener('visibilitychange', _onVisibility);
    for (final type in _tapEvents) {
      web.document.removeEventListener(type, _onTap, true.toJS);
    }
    unawaited(release());
    unawaited(_changes.close());
  }
}
