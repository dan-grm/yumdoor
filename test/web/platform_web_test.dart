@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/platform/connectivity/connectivity_service.dart';
import 'package:yumdoor/platform/link_opener/link_opener.dart';
import 'package:yumdoor/platform/local_store/local_store.dart';
import 'package:yumdoor/platform/page_background/page_background.dart';
import 'package:yumdoor/platform/timers/alert_channels_web.dart';
import 'package:yumdoor/platform/token_store/secure_storage_token_store.dart';
import 'package:yumdoor/platform/wake_lock/wake_lock_service.dart';
import 'package:web/web.dart' as web;

import '../platform/contracts.dart';

// The web implementations in a real browser:
//   flutter test --platform chrome test/web/
// Headless Chrome may refuse the wake lock (denied); the contract allows it.

void main() {
  group('SecureStorageTokenStore', () {
    tokenStoreContract(SecureStorageTokenStore.new);
  });

  group('web WakeLockService', () => wakeLockContract(WakeLockService.new));

  // Only refusals: opening a link would open a tab in the test browser.
  group('web LinkOpener', () => linkOpenerContract(LinkOpener.new));

  group('web AlertChannels', () {
    alertChannelsContract(PlatformAlertChannels.new);

    test('the chime plays in a playback session, also on silent', () async {
      final session = JSObject();
      final navigator = web.window.navigator as JSObject;
      navigator['audioSession'] = session;
      addTearDown(() => navigator.delete('audioSession'.toJS));
      String? type() => (session['type'] as JSString?)?.toDart;
      final channels = PlatformAlertChannels();

      // Chrome may refuse sound without a tap; the session is reset anyway.
      final played = channels.playChime().then(
        (_) => true,
        onError: (_) => false,
      );
      expect(type(), 'playback');
      if (await played) expect(type(), 'playback');
      await channels.stopChime();
      expect(type(), 'auto');
    });
  });

  group('web LocalStore', () => localStoreContract(LocalStore.new));

  test('web PageBackground sets the property index.html uses', () {
    PageBackground().show(0xFF0A1B2C);
    final root = web.document.documentElement! as web.HTMLElement;
    expect(root.style.getPropertyValue('--page-background'), '#0a1b2c');
  });

  group('web ConnectivityService', () {
    connectivityContract(ConnectivityService.new);
  });
}
