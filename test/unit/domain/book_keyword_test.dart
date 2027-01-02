import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/domain/models/keyword.dart';
import 'package:yumdoor/domain/models/recipe_book.dart';
import 'package:yumdoor/domain/models/recipe_draft.dart';
import 'package:yumdoor/domain/models/recipe_query.dart';
import 'package:yumdoor/domain/models/saved_filter.dart';
import 'package:yumdoor/domain/models/user_ref.dart';
import 'package:yumdoor/domain/services/book_keyword.dart';
import 'package:yumdoor/domain/services/text_match.dart';

void main() {
  test('the name holds the book and fits into Tandoor', () {
    expect(bookKeywordName(12, ' Gäste '), '📖 Gäste #12');

    final long = bookKeywordName(1234, '🍕' * 128);
    expect(long.runes, hasLength(64));
    expect(bookIdOfKeyword(long), 1234);
  });

  test("tells a book's keyword from the user's own", () {
    expect(bookIdOfKeyword('📖 Top #1 #12'), 12);
    for (final own in ['Suppe', 'Buch: Gäste', '📖 Gäste', 'Gäste #12', '']) {
      expect(isBookKeyword(own), isFalse, reason: own);
    }
  });

  group('a book', () {
    RecipeBook book(SavedFilter? search, {bool own = false}) => RecipeBook(
      id: 12,
      name: 'Gäste',
      owner: const UserRef(id: 2, name: 'Lena'),
      own: own,
      savedSearch: search,
    );

    test('with the search for its keyword is open', () {
      final open = book(
        const SavedFilter(
          id: 5,
          name: '📖 Alter Name #12',
          query: RecipeQuery(keywordIds: {7}),
        ),
      );

      expect(open.openKeywordId, 7);
      expect(open.canAdd, isTrue);
      expect(open.chosenSearch, isNull);
    });

    test('with any other search is not', () {
      for (final search in [
        null,
        const SavedFilter(
          id: 5,
          name: 'Suppen',
          query: RecipeQuery(keywordIds: {7}),
        ),
        // Of another book.
        const SavedFilter(
          id: 5,
          name: '📖 Gäste #13',
          query: RecipeQuery(keywordIds: {7}),
        ),
        const SavedFilter(id: 5, name: '📖 Gäste #12'),
      ]) {
        expect(book(search).isOpen, isFalse);
        expect(book(search).canAdd, isFalse);
        expect(book(search, own: true).canAdd, isTrue);
        expect(book(search).chosenSearch, search);
      }
    });
  });

  test('an older draft gets the books the recipe is in now', () {
    const soup = NamedRef(id: 1, name: 'Suppe');
    const before = NamedRef(id: 2, name: '📖 Alt #1');
    const now = NamedRef(id: 3, name: '📖 Neu #2');
    const draft = RecipeDraft(keywords: [before, soup]);

    expect(
      draft.withBookKeywordsOf(const RecipeDraft(keywords: [now])).keywords,
      [soup, now],
    );
    expect(
      draft.withBookKeywordsOf(const RecipeDraft(keywords: [before])),
      draft,
    );
  });

  test('a text does not match the hidden keywords', () {
    final text = TextMatcher('gäste');

    expect(text.keyword(const Keyword(id: 1, name: 'Gäste')), isTrue);
    expect(text.keyword(const Keyword(id: 1, name: '📖 Gäste #12')), isFalse);
  });
}
