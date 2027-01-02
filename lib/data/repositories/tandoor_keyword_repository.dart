import 'package:tandoor_api/tandoor_api.dart' as api;

import '../../core/cancellation.dart';
import '../../domain/models/keyword.dart';
import '../../domain/models/result_page.dart';
import '../../domain/repositories/keyword_repository.dart';
import '../../domain/services/book_keyword.dart';
import '../api/api_failures.dart';
import '../mappers/keyword_mapper.dart';
import '../mappers/mapping.dart';

class TandoorKeywordRepository implements KeywordRepository {
  TandoorKeywordRepository(this._api);

  final api.ApiApi _api;

  @override
  Future<List<Keyword>> autocomplete(
    String query, {
    int limit = 10,
    CancelSignal? cancel,
  }) => guardRequest(() async {
    final response = await _api.apiKeywordList(
      query: query.trim(),
      pageSize: limit,
      cancelToken: cancelTokenFor(cancel),
    );
    return [
      for (final keyword in requireBody(response.data).results)
        if (!isBookKeyword(keyword.name)) keyword.toDomain(),
    ];
  });

  @override
  Future<ResultPage<Keyword>> list(
    String query, {
    required int page,
    int pageSize = 50,
    CancelSignal? cancel,
  }) => guardRequest(() async {
    final response = requireBody(
      (await _api.apiKeywordList(
        query: query.trim(),
        page: page,
        pageSize: pageSize,
        cancelToken: cancelTokenFor(cancel),
      )).data,
    );
    return ResultPage(
      items: [
        for (final keyword in response.results)
          if (!isBookKeyword(keyword.name)) keyword.toDomain(),
      ],
      totalCount: response.count,
      hasMore: response.next != null && response.results.isNotEmpty,
    );
  });

  @override
  Future<Keyword> fetchKeyword(int id) => guardRequest(() async {
    final response = await _api.apiKeywordRetrieve(id: id);
    return requireBody(response.data).toDomain();
  });

  @override
  Future<Keyword> create(String name) async {
    final trimmed = requireName(name);
    return guardRequest(() async {
      final response = await _api.apiKeywordCreate(
        keyword: api.Keyword((b) => b..name = trimmed),
      );
      return requireBody(response.data).toDomain();
    });
  }
}
