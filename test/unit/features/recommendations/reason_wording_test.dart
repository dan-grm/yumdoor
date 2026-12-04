import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/l10n/generated/app_localizations.dart';

void main() {
  test('a similar recipe names the liked one', () {
    expect(
      lookupAppLocalizations(const Locale('de')).reasonSimilarTo('Linsensuppe'),
      'Weil dir „Linsensuppe“ geschmeckt hat',
    );
    expect(
      lookupAppLocalizations(const Locale('en')).reasonSimilarTo('Lentil soup'),
      'Because you liked “Lentil soup”',
    );
  });
}
