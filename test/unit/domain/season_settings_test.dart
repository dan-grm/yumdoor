import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/domain/models/season_defaults.dart';
import 'package:yumdoor/domain/models/season_settings.dart';

void main() {
  const pumpkin = SeasonItem(
    kind: SeasonItemKind.food,
    id: 7,
    name: 'Kürbis',
    defaultKey: 'kürbis',
  );

  test('every month has keywords and foods by default', () {
    for (var month = 1; month <= 12; month++) {
      for (final kind in SeasonItemKind.values) {
        final keys = [for (final d in seasonDefaults(month, kind)) d.key];
        expect(keys, isNotEmpty);
        expect(keys.toSet(), hasLength(keys.length));
      }
    }
    expect(
      [for (final d in seasonDefaults(4, SeasonItemKind.keyword)) d.singular],
      ['Frühling', 'Ostern'],
    );
  });

  test('defaults match singular and plural, ignoring case', () {
    const apple = SeasonDefault('Apfel', 'Äpfel');
    expect(apple.matches('apfel'), isTrue);
    expect(apple.matches(' ÄPFEL '), isTrue);
    expect(apple.matches('Apfelmus'), isFalse);
    expect(apple.matches(''), isFalse);
  });

  test('a removed default is remembered, an added one goes away', () {
    var settings = const SeasonSettings()
        .add(10, SeasonItemKind.food, 9, name: 'Quitte')
        .remove(10, pumpkin);
    expect(settings.month(10).foods, {9: 'Quitte'});
    expect(settings.month(10).removedFoods, {'kürbis'});
    expect(settings.month(11).isEmpty, isTrue);

    settings = settings.remove(
      10,
      const SeasonItem(kind: SeasonItemKind.food, id: 9, name: 'Quitte'),
    );
    expect(settings.month(10).foods, isEmpty);
    expect(settings.reset(10).isEmpty, isTrue);
  });

  test('survives JSON', () {
    final settings = const SeasonSettings()
        .add(1, SeasonItemKind.keyword, 4, name: 'Eintopf')
        .add(10, SeasonItemKind.food, 9, name: 'Quitte')
        .remove(10, pumpkin);
    final json = jsonDecode(jsonEncode(settings.toJson()));

    expect(SeasonSettings.fromJson(json as Map<String, Object?>), settings);
    expect(
      SeasonSettings.fromJson(const {'13': {}, 'x': 1, '2': 3}).isEmpty,
      isTrue,
    );
  });

  test('takes over the keywords an earlier version kept on the device', () {
    final settings = const SeasonSettings()
        .add(4, SeasonItemKind.food, 1, name: 'Spargel')
        .withDeviceKeywords('{"4":[4,7],"10":[12],"names":{"4":"Ostern"}}');

    expect(settings.month(4).keywords, {4: 'Ostern', 7: ''});
    expect(settings.month(4).foods, {1: 'Spargel'});
    expect(settings.month(10).keywords, {12: ''});
    for (final bad in ['', '[1]', '{"13":[1]}', '{"1":"x"}']) {
      expect(const SeasonSettings().withDeviceKeywords(bad).isEmpty, isTrue);
    }
  });
}
