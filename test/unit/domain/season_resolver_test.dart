import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/domain/models/food.dart';
import 'package:yumdoor/domain/models/keyword.dart';
import 'package:yumdoor/domain/models/season_settings.dart';
import 'package:yumdoor/domain/services/season_resolver.dart';

import '../../fakes/fake_food_keyword_repositories.dart';

void main() {
  late FakeFoodRepository foods;
  late FakeKeywordRepository keywords;
  late SeasonResolver resolver;

  setUp(() {
    foods = FakeFoodRepository(const [
      Food(id: 1, name: 'Kürbiskerne'),
      Food(id: 2, name: 'kürbis', pluralName: 'Kürbisse'),
      Food(id: 3, name: 'Äpfel'),
      Food(id: 4, name: 'Birne'),
    ]);
    keywords = FakeKeywordRepository(const [
      Keyword(id: 5, name: 'Herbst'),
      Keyword(id: 6, name: 'Eintopf'),
    ]);
    resolver = SeasonResolver(
      findKeywords: keywords.autocomplete,
      findFoods: foods.autocomplete,
      fetchKeyword: keywords.fetchKeyword,
      fetchFood: foods.fetchFood,
    );
  });

  List<String> names(List<SeasonItem> items) => [for (final i in items) i.name];

  test('finds the defaults that exist, creating none', () async {
    final october = await resolver.resolve(10, SeasonChanges.none);

    expect(names(october.keywords), ['Herbst']);
    expect(names(october.foods), ['kürbis', 'Äpfel', 'Birne']);
    expect(october.foods.first.id, 2);
    expect(october.foods.first.defaultKey, 'kürbis');
    expect(foods.created, isEmpty);
    expect(keywords.created, isEmpty);
  });

  test('applies what the user changed, each once', () async {
    final settings = const SeasonSettings()
        .remove(10, (await resolver.resolve(10, SeasonChanges.none)).foods[0])
        // A default, added as well.
        .add(10, SeasonItemKind.food, 4, name: 'Birne')
        .add(10, SeasonItemKind.keyword, 6, name: '')
        // Deleted since.
        .add(10, SeasonItemKind.keyword, 99, name: '');

    final october = await resolver.resolve(10, settings.month(10));

    expect(names(october.foods), ['Äpfel', 'Birne']);
    expect(names(october.keywords), ['Herbst', 'Eintopf']);
  });

  test('finds singular and plural when both exist', () async {
    foods.foods.addAll(const [
      Food(id: 10, name: 'Tomate'),
      Food(id: 11, name: 'Tomaten'),
    ]);
    final july = await resolver.resolve(7, SeasonChanges.none);
    expect(names(july.foods), containsAll(['Tomate', 'Tomaten']));
    final without = await resolver.resolve(
      7,
      const SeasonSettings()
          .remove(7, july.foods.firstWhere((f) => f.id == 10))
          .month(7),
    );
    expect(names(without.foods), isNot(contains('Tomaten')));
  });

  test('uses the name an added one has now, or had', () async {
    final changes = const SeasonSettings()
        .add(5, SeasonItemKind.food, 4, name: 'Birnen (alt)')
        .month(5);
    expect(names((await resolver.resolve(5, changes)).foods), ['Birne']);

    final broken = SeasonResolver(
      findKeywords: keywords.autocomplete,
      findFoods: foods.autocomplete,
      fetchKeyword: keywords.fetchKeyword,
      fetchFood: (_) => throw const ServerFailure(),
    );
    expect(names((await broken.resolve(5, changes)).foods), ['Birnen (alt)']);
  });

  test('survives JSON', () async {
    final october = await resolver.resolve(10, SeasonChanges.none);
    expect(SeasonMonth.fromJson(october.toJson()), october);
    expect(SeasonMonth.fromJson(const {'food': 1}), const SeasonMonth());
  });

  test('looks each name up once, again after a failure or forget', () async {
    foods.failure = const ServerFailure();
    await expectLater(
      resolver.resolve(10, SeasonChanges.none),
      throwsA(isA<ServerFailure>()),
    );
    foods.failure = null;
    await resolver.resolve(10, SeasonChanges.none);
    foods.queries.clear();
    await resolver.resolve(10, SeasonChanges.none);
    expect(foods.queries, isEmpty);

    foods.foods.add(const Food(id: 8, name: 'Marone'));
    resolver.forget();
    final october = await resolver.resolve(10, SeasonChanges.none);
    expect(names(october.foods), contains('Marone'));
  });
}
