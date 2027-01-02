import '../../core/cancellation.dart';
import '../../core/failures.dart';
import '../models/keyword.dart';
import '../models/result_page.dart';

/// Keywords of the current space, without those of open books
/// (`isBookKeyword`). Methods throw a [Failure].
abstract interface class KeywordRepository {
  /// Up to [limit] keywords whose name matches [query], best matches first.
  /// [cancel] aborts the request.
  Future<List<Keyword>> autocomplete(
    String query, {
    int limit = 10,
    CancelSignal? cancel,
  });

  /// One page of the keywords whose name matches [query], all of them if it is
  /// blank, starting with [page] 1: by name, or for a text the best matches
  /// first. The total count includes those of open books, which are left out.
  /// [cancel] aborts the request.
  Future<ResultPage<Keyword>> list(
    String query, {
    required int page,
    int pageSize = 50,
    CancelSignal? cancel,
  });

  /// Throws [NotFoundFailure] if the keyword doesn't exist.
  Future<Keyword> fetchKeyword(int id);

  /// Creates a keyword called [name] (trimmed). If a keyword with that name
  /// already exists (ignoring case), returns it unchanged instead.
  /// Fails with an [ArgumentError] if [name] is blank.
  Future<Keyword> create(String name);
}
