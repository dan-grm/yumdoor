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

  test('never cooked and newly added', () {
    final de = lookupAppLocalizations(const Locale('de'));
    final en = lookupAppLocalizations(const Locale('en'));
    expect(de.reasonNeverCooked, 'Noch nie gekocht');
    expect(en.reasonNeverCooked, 'Never cooked yet');
    expect(de.reasonNewlyAdded('12. Nov.'), 'Neu seit 12. Nov.');
    expect(en.reasonNewlyAdded('Nov 12'), 'New since Nov 12');
  });
}
