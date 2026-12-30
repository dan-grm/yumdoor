import 'package:freezed_annotation/freezed_annotation.dart';

import 'recipe_summary.dart';
import 'user_ref.dart';

part 'cook_log.freezed.dart';

/// The lowest and highest rating of a cook log entry, in whole stars.
const minCookLogRating = 1;
const maxCookLogRating = 5;

/// An entry in Tandoor's cook log: someone cooked a recipe, optionally with a
/// rating and a comment. Every member of the space can read it.
@freezed
abstract class CookLog with _$CookLog {
  const factory CookLog({
    required int id,
    required int recipeId,

    /// The servings that were cooked, `null` if not recorded.
    double? servings,

    /// 1 to 5 stars, `null` if not rated.
    int? rating,

    /// `null` if there is none.
    String? comment,
    UserRef? createdBy,
    required DateTime createdAt,
  }) = _CookLog;
}

/// A cook log entry with the recipe it is about, e.g. for "recently cooked"
/// lists. Who cooked it is [CookLog.createdBy].
@freezed
abstract class RecentCookLog with _$RecentCookLog {
  const factory RecentCookLog({
    required CookLog entry,
    required RecipeSummary recipe,
  }) = _RecentCookLog;
}

/// Throws an [ArgumentError] for [servings] that aren't positive or a [rating]
/// outside [minCookLogRating]..[maxCookLogRating]; returns [comment] trimmed, `null`
/// if blank.
String? _checked(num? servings, int? rating, String? comment) {
  if (servings != null && servings <= 0) {
    throw ArgumentError.value(servings, 'servings', 'must be positive');
  }
  if (rating != null &&
      (rating < minCookLogRating || rating > maxCookLogRating)) {
    throw ArgumentError.value(
      rating,
      'rating',
      'must be $minCookLogRating to $maxCookLogRating',
    );
  }
  final text = comment?.trim() ?? '';
  return text.isEmpty ? null : text;
}

/// A cook log entry to create, for the current user.
class NewCookLog {
  /// Throws an [ArgumentError] for [servings] that aren't positive or a [rating]
  /// outside [minCookLogRating]..[maxCookLogRating]. A blank [comment] counts as none.
  /// Without [cookedAt], the server uses the current time.
  factory NewCookLog({
    required int recipeId,
    required int servings,
    int? rating,
    String? comment,
    DateTime? cookedAt,
  }) {
    final text = _checked(servings, rating, comment);
    return NewCookLog._(recipeId, servings, rating, text, cookedAt);
  }

  const NewCookLog._(
    this.recipeId,
    this.servings,
    this.rating,
    this.comment,
    this.cookedAt,
  );

  final int recipeId;
  final int servings;
  final int? rating;
  final String? comment;

  /// When it was cooked, for an entry logged later; `null` for now.
  final DateTime? cookedAt;

  @override
  bool operator ==(Object other) =>
      other is NewCookLog &&
      other.recipeId == recipeId &&
      other.servings == servings &&
      other.rating == rating &&
      other.comment == comment &&
      other.cookedAt == cookedAt;

  @override
  int get hashCode =>
      Object.hash(recipeId, servings, rating, comment, cookedAt);

  @override
  String toString() =>
      'NewCookLog(recipeId: $recipeId, servings: $servings, rating: $rating, '
      'comment: $comment, cookedAt: $cookedAt)';
}

/// The new values of an existing entry. Every field is replaced, so each is
/// required: a `null` [servings] or [rating] or a blank [comment] clears it.
class CookLogEdit {
  /// Throws an [ArgumentError] for [servings] that aren't positive or a [rating]
  /// outside [minCookLogRating]..[maxCookLogRating].
  factory CookLogEdit({
    required double? servings,
    required int? rating,
    required String? comment,
    required DateTime cookedAt,
  }) {
    final text = _checked(servings, rating, comment);
    return CookLogEdit._(servings, rating, text, cookedAt);
  }

  const CookLogEdit._(this.servings, this.rating, this.comment, this.cookedAt);

  final double? servings;
  final int? rating;
  final String? comment;

  /// When it was cooked: the entry's `createdAt`.
  final DateTime cookedAt;

  @override
  bool operator ==(Object other) =>
      other is CookLogEdit &&
      other.servings == servings &&
      other.rating == rating &&
      other.comment == comment &&
      other.cookedAt == cookedAt;

  @override
  int get hashCode => Object.hash(servings, rating, comment, cookedAt);

  @override
  String toString() =>
      'CookLogEdit(servings: $servings, rating: $rating, comment: $comment, '
      'cookedAt: $cookedAt)';
}

/// Where [CookLogFeedPage.next] goes on. Opaque: only the repository that
/// made it reads it.
final class CookLogFeedCursor {
  const CookLogFeedCursor({required this.page, this.beforeId});

  /// The server page to read next.
  final int page;

  /// Entries from this id on were shown already; `null` if none was.
  final int? beforeId;

  @override
  bool operator ==(Object other) =>
      other is CookLogFeedCursor &&
      other.page == page &&
      other.beforeId == beforeId;

  @override
  int get hashCode => Object.hash(page, beforeId);

  @override
  String toString() => 'CookLogFeedCursor(page: $page, beforeId: $beforeId)';
}

/// One page of the space's cook log feed, newest first.
final class CookLogFeedPage {
  const CookLogFeedPage({required this.items, this.next, this.cachedAt});

  final List<RecentCookLog> items;

  /// Passed to the next call to load more; `null` at the oldest entry.
  final CookLogFeedCursor? next;

  /// When the page was read from the server, if it comes from the offline
  /// cache; `null` for a page the server just sent.
  final DateTime? cachedAt;
}

/// Every entry of a recipe's cook log, newest first.
final class CookLogHistory {
  const CookLogHistory({required this.entries, this.cachedAt});

  final List<CookLog> entries;

  /// When it was read from the server, if it comes from the offline cache;
  /// `null` for one the server just sent.
  final DateTime? cachedAt;
}
