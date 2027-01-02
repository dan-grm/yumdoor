/// The keyword that puts recipes into an open book, one that not only its
/// owner adds recipes to (docs/TANDOOR_API.md#open-books). Its name carries
/// the book's id, so books with the same name don't share one, and Yumdoor
/// can tell these keywords from the user's own and hide them.
library;

/// The longest keyword name Tandoor stores.
const _maxLength = 64;

final _pattern = RegExp(r'^📖 .*#(\d+)$', dotAll: true);

/// The name of the keyword for the book [id] called [name], e.g.
/// "📖 Lieblingsrezepte #12"; also that of the saved search for it.
String bookKeywordName(int id, String name) {
  const start = '📖 ';
  final end = ' #$id';
  final room = _maxLength - start.runes.length - end.length;
  final short = String.fromCharCodes(name.trim().runes.take(room)).trimRight();
  return '$start$short$end';
}

/// The id of the book the keyword called [name] is for, `null` if it isn't
/// one of a book.
int? bookIdOfKeyword(String name) =>
    int.tryParse(_pattern.firstMatch(name)?.group(1) ?? '');

/// Whether the keyword (or saved search) called [name] is one of a book.
bool isBookKeyword(String name) => bookIdOfKeyword(name) != null;
