import 'package:flutter_test/flutter_test.dart';
import 'package:tandoor_api/tandoor_api.dart' as api;
import 'package:yumdoor/data/mappers/book_mapper.dart';
import 'package:yumdoor/data/mappers/food_mapper.dart';
import 'package:yumdoor/data/mappers/keyword_mapper.dart';
import 'package:yumdoor/data/mappers/mapping.dart';
import 'package:yumdoor/data/mappers/server_mapper.dart';
import 'package:yumdoor/data/mappers/user_mapper.dart';
import 'package:yumdoor/domain/models/keyword.dart';
import 'package:yumdoor/domain/models/recipe_book.dart';
import 'package:yumdoor/domain/models/recipe_query.dart';
import 'package:yumdoor/domain/models/saved_filter.dart';
import 'package:yumdoor/domain/models/server_info.dart';
import 'package:yumdoor/domain/models/unit.dart';
import 'package:yumdoor/domain/models/user_ref.dart';

import '../../../fixtures/tandoor_fixtures.dart';

void main() {
  test('maps a food', () {
    final page = api.standardSerializers.deserializeWith(
      api.PaginatedFoodList.serializer,
      tandoorFixture('food_list.json'),
    )!;

    final karotte = page.results.single.toDomain();

    expect(karotte.name, 'Karotte');
    expect(karotte.pluralName, 'Karotten');
    expect(karotte.parentId, isNotNull);
    expect(karotte.onHand, isFalse);
    expect(karotte.ignoreShopping, isFalse);
  });

  test('maps a unit without a plural to null', () {
    final unit = api.Unit(
      (b) => b
        ..id = 1
        ..name = 'Prise'
        ..pluralName = '',
    );

    expect(unit.toDomain(), const Unit(id: 1, name: 'Prise'));
  });

  test('maps a keyword', () {
    final page = api.standardSerializers.deserializeWith(
      api.PaginatedKeywordList.serializer,
      tandoorFixture('keyword_list.json'),
    )!;

    expect(
      page.results.single.toDomain(),
      const Keyword(id: 45, name: 'Suppe'),
    );
  });

  group('recipe book', () {
    // Recorded as Anna (26); Ben is 27.
    const anna = UserRef(id: 26, name: 'Anna', username: 'anna');
    const ben = UserRef(id: 27, name: 'Ben', username: 'ben');

    List<RecipeBook> books({int userId = 26}) => [
      for (final book
          in api.standardSerializers
              .deserializeWith(
                api.PaginatedRecipeBookList.serializer,
                tandoorFixture('recipe_book_list.json'),
              )!
              .results)
        book.toDomain(userId: userId),
    ];

    test('maps an own book shared with someone', () {
      expect(
        books()[0],
        const RecipeBook(
          id: 112,
          name: 'Unsere Lieblingsrezepte',
          description: 'Was bei uns immer wieder auf den Tisch kommt.',
          owner: anna,
          own: true,
          sharedWith: [ben],
        ),
      );
      expect(books()[0].isDynamic, isFalse);
    });

    test('maps a book shared with the user', () {
      expect(
        books()[1],
        const RecipeBook(
          id: 113,
          name: "Ben's baking",
          owner: ben,
          own: false,
          sharedWith: [anna],
          order: 1,
        ),
      );
      expect(books(userId: 27)[1].own, isTrue);
    });

    test('maps a dynamic book with its saved search', () {
      final book = books()[2];

      expect(book.name, 'Schnelle Küche');
      expect(book.owner, anna);
      expect(book.own, isTrue);
      expect(book.sharedWith, isEmpty);
      expect(book.order, 2);
      expect(book.isDynamic, isTrue);
      expect(
        book.savedSearch,
        const SavedFilter(
          id: 151,
          name: 'Schnell & vegetarisch',
          query: RecipeQuery(keywordIds: {294, 301}),
        ),
      );
      expect(books(userId: 27)[2].savedSearch!.own, isFalse);
    });

    test('rejects a book without its owner', () {
      final book = api.RecipeBook(
        (b) => b
          ..id = 1
          ..name = 'Ohne Besitzer',
      );

      expect(() => book.toDomain(userId: 1), throwsFormatException);
    });
  });

  test('maps the server settings', () {
    final settings = api.standardSerializers.deserializeWith(
      api.ServerSettings.serializer,
      tandoorFixture('server_settings.json'),
    )!;

    expect(settings.toDomain(), const ServerInfo(version: '2.6.15'));
  });

  group('user name', () {
    api.User user({String? displayName, String? username}) => api.User(
      (b) => b
        ..id = 1
        ..displayName = displayName
        ..username = username,
    );

    test('is the trimmed display name', () {
      expect(
        user(displayName: 'Anna ', username: 'anna').toDomain().name,
        'Anna',
      );
    });

    test('falls back to the username', () {
      expect(user(username: 'anna').toDomain().name, 'anna');
      expect(user(displayName: ' ', username: 'anna').toDomain().name, 'anna');
    });
  });

  test('rejects objects without an id', () {
    final keyword = api.Keyword((b) => b.name = 'Suppe');

    expect(keyword.toDomain, throwsFormatException);
  });

  group('optionalUri', () {
    test('treats empty as missing', () {
      expect(optionalUri(null), isNull);
      expect(optionalUri(''), isNull);
    });

    test('parses a URL', () {
      expect(
        optionalUri('https://example.com/media/a.jpg'),
        Uri.parse('https://example.com/media/a.jpg'),
      );
    });
  });
}
