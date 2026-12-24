import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/design/design.dart';
import 'package:yumdoor/l10n/l10n.dart';
import 'package:yumdoor/platform/page_background/page_background.dart';

/// `web/` can't read the tokens and the ARB files; its copies must not drift.
void main() {
  final index = File('web/index.html').readAsStringSync();
  final script = File('web/loading.js').readAsStringSync();

  for (final (name, start, t) in [
    ('light', ':root {\n      --loading-ink', YumdoorTokens.light),
    ('dark', ':root[data-theme="dark"] {', YumdoorTokens.dark),
  ]) {
    test('the loading screen has the $name colors of the tokens', () {
      final from = index.indexOf(start);
      final block = index.substring(from, index.indexOf('}', from));
      for (final (property, color) in [
        ('ink', t.ink),
        ('muted', t.inkMuted),
        ('accent', t.sage),
        ('on-accent', t.onSage),
        ('track', t.sageSoft),
      ]) {
        expect(
          block,
          contains('--loading-$property: ${cssColor(color.toARGB32())};'),
        );
      }
    });
  }

  for (final locale in AppLocalizations.supportedLocales) {
    test('the loading screen has the texts in $locale', () {
      final l10n = lookupAppLocalizations(locale);
      final from = script.indexOf('    ${locale.languageCode}: {');
      expect(from, isNonNegative);
      final block = script.substring(from, script.indexOf('    },', from));
      for (final (key, text) in [
        ('loading', l10n.webLoading),
        ('slow', l10n.webLoadingSlow),
        ('failed', l10n.webLoadingFailed),
        ('retry', l10n.retry),
      ]) {
        final quote = text.contains("'") ? '"' : "'";
        expect(block, contains('$key: $quote$text$quote'));
      }
    });
  }

  test('the loading screen is as wide as the phone', () {
    // Flutter sets its viewport only when the engine starts.
    expect(
      index,
      contains('<meta name="viewport" content="width=device-width,'),
    );
  });

  test('the loading screen fades as long as its script waits', () {
    expect(index, contains('transition: opacity 200ms'));
    expect(script, contains('const fadeOut = 200;'));
  });

  test('the loading screen comes before the app', () {
    expect(
      index.indexOf('src="loading.js"'),
      allOf(
        isNonNegative,
        lessThan(index.indexOf('flutter_bootstrap.js" async')),
      ),
    );
  });
}
