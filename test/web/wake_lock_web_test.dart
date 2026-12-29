@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter_test/flutter_test.dart';
import 'package:web/web.dart' as web;
import 'package:yumdoor/platform/audio_session/audio_session_web.dart';
import 'package:yumdoor/platform/wake_lock/wake_lock_service.dart';
import 'package:yumdoor/platform/wake_lock/wake_lock_service_web.dart'
    show PlatformWakeLockService;

// Safari's rules, played by fakes: a page's first lock and a video with sound
// need a tap.

void main() {
  final navigator = web.window.navigator as JSObject;

  /// Shadows a property of [object] for one test.
  void shadow(JSObject object, String name, JSAny? value) {
    final descriptor = JSObject()
      ..['value'] = value
      ..['configurable'] = true.toJS;
    (globalContext['Object']! as JSObject).callMethod<JSAny?>(
      'defineProperty'.toJS,
      object,
      name.toJS,
      descriptor,
    );
    addTearDown(() => object.delete(name.toJS));
  }

  void show({required bool visible}) {
    shadow(
      web.document as JSObject,
      'visibilityState',
      (visible ? 'visible' : 'hidden').toJS,
    );
    web.document.dispatchEvent(web.Event('visibilitychange'));
  }

  void tap() => web.document.dispatchEvent(web.Event('touchend'));

  Future<JSAny?> answer(bool granted, [JSAny? value]) async =>
      granted ? value : throw StateError('NotAllowedError');

  group('with the wake lock', () {
    late bool granted;
    late int requests;
    late List<JSObject> locks;
    late PlatformWakeLockService service;

    /// The platform takes the lock away, or it is released.
    void end(JSObject lock) {
      if ((lock['released']! as JSBoolean).toDart) return;
      lock['released'] = true.toJS;
      (lock['onrelease'] as JSFunction?)?.callAsFunction(
        lock,
        web.Event('release'),
      );
    }

    setUp(() {
      granted = true;
      requests = 0;
      locks = [];
      final wakeLock = JSObject();
      wakeLock['request'] = ((JSString _) {
        requests++;
        final lock = JSObject()..['released'] = false.toJS;
        lock['release'] = (() {
          end(lock);
          return answer(true).toJS;
        }).toJS;
        if (granted) locks.add(lock);
        return answer(granted, lock).toJS;
      }).toJS;
      shadow(navigator, 'wakeLock', wakeLock);
      show(visible: true);
      service = PlatformWakeLockService(useVideo: false);
      addTearDown(service.dispose);
    });

    int held() =>
        locks.where((l) => !(l['released']! as JSBoolean).toDart).length;

    test('refused without a tap, granted on the next one', () async {
      granted = false;
      expect(await service.acquire(), WakeLockStatus.needsTap);

      granted = true;
      tap();
      await pumpEventQueue();
      expect(service.status, WakeLockStatus.active);

      tap();
      await pumpEventQueue();
      expect(requests, 2);
    });

    test('refused although the user tapped', () async {
      granted = false;
      await service.acquire();
      tap();
      await pumpEventQueue();
      expect(service.status, WakeLockStatus.denied);
    });

    test('taken away while visible: requested again after a moment', () async {
      await service.acquire();
      end(locks.single);
      expect(service.status, WakeLockStatus.inactive);
      await pumpEventQueue();
      expect(requests, 1);

      await Future<void>.delayed(const Duration(milliseconds: 1200));
      expect(service.status, WakeLockStatus.active);
      expect(requests, 2);
    });

    test('hidden and visible again', () async {
      await service.acquire();
      show(visible: false);
      end(locks.single);
      expect(service.status, WakeLockStatus.inactive);

      show(visible: true);
      await pumpEventQueue();
      expect(service.status, WakeLockStatus.active);
    });

    test('turned off: taps and coming back leave it off', () async {
      await service.acquire();
      await service.release();
      expect(held(), 0);

      tap();
      show(visible: false);
      show(visible: true);
      await pumpEventQueue();
      expect(service.status, WakeLockStatus.inactive);
      expect(requests, 1);
    });

    test('two requests at once hold one lock', () async {
      final first = service.acquire();
      tap();
      await first;
      await pumpEventQueue();
      expect(held(), 1);

      await service.release();
      expect(held(), 0);
    });

    test('released while the request is pending', () async {
      final pending = service.acquire();
      await service.release();
      await pending;
      await pumpEventQueue();
      expect(held(), 0);
      expect(service.status, WakeLockStatus.inactive);
    });
  });

  group('with the video', () {
    late bool granted;
    late bool playing;
    late web.HTMLVideoElement video;
    late JSObject session;
    late PlatformWakeLockService service;

    void pause() {
      if (!playing) return;
      playing = false;
      video.dispatchEvent(web.Event('pause'));
    }

    setUp(() {
      granted = true;
      playing = false;
      video = web.HTMLVideoElement();
      (video as JSObject)
        ..['play'] = (() {
          if (granted) playing = true;
          return answer(granted).toJS;
        }).toJS
        ..['pause'] = pause.toJS;
      session = JSObject();
      shadow(navigator, 'audioSession', session);
      show(visible: true);
      service = PlatformWakeLockService(
        useVideo: true,
        createVideo: () => video,
      );
      addTearDown(service.dispose);
    });

    String? type() => (session['type'] as JSString?)?.toDart;

    test('fulfills what WebKit 17 asks of a video', () async {
      expect(await service.acquire(), WakeLockStatus.active);
      expect(video.isConnected, isTrue);
      expect(video.muted, isFalse);
      expect(video.volume, 1);
      expect(video.loop, isFalse);
      expect(video.playsInline, isTrue);
      expect(video.src, startsWith('data:video/mp4;base64,'));
      expect(video.getAttribute('aria-hidden'), 'true');
    });

    test('is rewound before it ends', () async {
      await service.acquire();
      shadow(video as JSObject, 'duration', 20.toJS);
      var time = 9.0;
      final descriptor = JSObject()
        ..['configurable'] = true.toJS
        ..['get'] = (() => time).toJS
        ..['set'] = ((double value) => time = value).toJS;
      (globalContext['Object']! as JSObject).callMethod<JSAny?>(
        'defineProperty'.toJS,
        video,
        'currentTime'.toJS,
        descriptor,
      );

      video.dispatchEvent(web.Event('timeupdate'));
      expect(time, 9);
      time = 11;
      video.dispatchEvent(web.Event('timeupdate'));
      expect(time, 0);
    });

    test('refused, then started on a tap', () async {
      granted = false;
      expect(await service.acquire(), WakeLockStatus.needsTap);
      granted = true;
      tap();
      await pumpEventQueue();
      expect(service.status, WakeLockStatus.active);
    });

    test('paused by the system: goes on after a moment', () async {
      await service.acquire();
      pause();
      expect(service.status, WakeLockStatus.inactive);
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      expect(playing, isTrue);
      expect(service.status, WakeLockStatus.active);
    });

    test('hidden and visible again', () async {
      await service.acquire();
      show(visible: false);
      expect(service.status, WakeLockStatus.inactive);
      show(visible: true);
      await pumpEventQueue();
      expect(service.status, WakeLockStatus.active);
    });

    test('released: stopped, removed, and a tap leaves it off', () async {
      await service.acquire();
      await service.release();
      tap();
      await pumpEventQueue();
      expect(playing, isFalse);
      expect(video.isConnected, isFalse);
      expect(service.status, WakeLockStatus.inactive);
      expect(type(), 'auto');
    });

    test('lets other music play; the chime wins while it rings', () async {
      await service.acquire();
      expect(type(), 'ambient');
      WebAudioSession.chime = true;
      expect(type(), 'playback');
      WebAudioSession.chime = false;
      expect(type(), 'ambient');
    });
  });

  test('only a home-screen app before iOS 18.4 plays the video', () async {
    final wakeLock = JSObject();
    var locked = 0;
    wakeLock['request'] = ((JSString _) {
      locked++;
      return answer(false).toJS;
    }).toJS;
    shadow(navigator, 'wakeLock', wakeLock);
    shadow(navigator, 'standalone', true.toJS);
    shadow(navigator, 'maxTouchPoints', 5.toJS);
    show(visible: true);

    Future<int> locksOf() async {
      locked = 0;
      final service = PlatformWakeLockService(
        createVideo: () {
          final video = web.HTMLVideoElement();
          (video as JSObject)['play'] = (() => answer(true).toJS).toJS;
          return video;
        },
      );
      await service.acquire();
      service.dispose();
      return locked;
    }

    // This Chrome has `Iterator`, like Safari from 18.4.
    expect(await locksOf(), 1);

    final iterator = globalContext['Iterator'];
    globalContext.delete('Iterator'.toJS);
    addTearDown(() => globalContext['Iterator'] = iterator);
    expect(await locksOf(), 0);

    shadow(navigator, 'standalone', false.toJS);
    expect(await locksOf(), 1);
  });
}
