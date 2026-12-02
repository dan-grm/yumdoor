@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:web/web.dart' as web;
import 'package:yumdoor/platform/web_renderer/web_renderer.dart';

// The web WebRenderer in a real browser:
//   flutter test --platform chrome test/web/
// setTrial reloads the page, which would end the test run, so only the
// reading side is tested here; the switch is checked in the built app
// (docs/ARCHITECTURE.md#renderer).

void main() {
  tearDown(() => web.window.localStorage.removeItem(WebRenderer.storageKey));

  test('names the build the test runs in', () {
    expect(
      WebRenderer().running,
      const bool.fromEnvironment('dart.tool.dart2wasm')
          ? WebBuild.wasm
          : WebBuild.javaScript,
    );
  });

  test('offers the trial only in WebKit', () {
    expect(
      WebRenderer().offersTrial,
      web.window.navigator.vendor == 'Apple Computer, Inc.',
    );
  });

  test('reads the trial from the key web/flutter_bootstrap.js uses', () {
    expect(WebRenderer().trialOn, isFalse);
    web.window.localStorage.setItem('yumdoor.state.renderer', 'wasm');
    expect(WebRenderer().trialOn, isTrue);
  });
}
