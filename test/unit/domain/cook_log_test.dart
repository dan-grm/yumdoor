import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/domain/models/cook_log.dart';

void main() {
  group('NewCookLog', () {
    test('keeps the rating and a trimmed comment', () {
      final entry = NewCookLog(
        recipeId: 7,
        servings: 4,
        rating: 4,
        comment: '  Nächstes Mal mehr Honig.\n',
      );

      expect(entry.recipeId, 7);
      expect(entry.servings, 4);
      expect(entry.rating, 4);
      expect(entry.comment, 'Nächstes Mal mehr Honig.');
    });

    test('a blank comment counts as none', () {
      expect(
        NewCookLog(recipeId: 7, servings: 1, comment: ' \n ').comment,
        isNull,
      );
      expect(NewCookLog(recipeId: 7, servings: 1).comment, isNull);
    });

    test('accepts 1 to 5 stars or no rating', () {
      for (final rating in [null, 1, 2, 3, 4, 5]) {
        expect(
          NewCookLog(recipeId: 7, servings: 1, rating: rating).rating,
          rating,
        );
      }
    });

    test('rejects other ratings', () {
      // Tandoor stores any integer, so the client has to check.
      for (final rating in [0, 6, -1]) {
        expect(
          () => NewCookLog(recipeId: 7, servings: 1, rating: rating),
          throwsArgumentError,
        );
      }
    });

    test('rejects servings below 1', () {
      expect(() => NewCookLog(recipeId: 7, servings: 0), throwsArgumentError);
    });

    test('keeps when an entry logged later was cooked', () {
      final cookedAt = DateTime.utc(2026, 11, 1, 19);

      expect(
        NewCookLog(recipeId: 7, servings: 1, cookedAt: cookedAt).cookedAt,
        cookedAt,
      );
      expect(NewCookLog(recipeId: 7, servings: 1).cookedAt, isNull);
    });
  });

  group('CookLogEdit', () {
    final cookedAt = DateTime.utc(2026, 11, 1, 19);

    test('keeps the values and a trimmed comment', () {
      final edit = CookLogEdit(
        servings: 2,
        rating: 3,
        comment: ' Zu salzig. ',
        cookedAt: cookedAt,
      );

      expect(edit.servings, 2);
      expect(edit.rating, 3);
      expect(edit.comment, 'Zu salzig.');
      expect(edit.cookedAt, cookedAt);
    });

    test('no rating, no servings or a blank comment clears them', () {
      final edit = CookLogEdit(
        servings: null,
        rating: null,
        comment: ' ',
        cookedAt: cookedAt,
      );

      expect(edit.servings, isNull);
      expect(edit.rating, isNull);
      expect(edit.comment, isNull);
    });

    test('rejects ratings outside 1 to 5 and servings below 1', () {
      for (final rating in [0, 6]) {
        expect(
          () => CookLogEdit(
            servings: 1,
            comment: null,
            rating: rating,
            cookedAt: cookedAt,
          ),
          throwsArgumentError,
        );
      }
      expect(
        () => CookLogEdit(
          servings: 0,
          rating: null,
          comment: null,
          cookedAt: cookedAt,
        ),
        throwsArgumentError,
      );
    });
  });
}
