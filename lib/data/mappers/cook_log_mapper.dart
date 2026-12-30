import 'package:tandoor_api/tandoor_api.dart' as api;

import '../../domain/models/cook_log.dart';
import 'mapping.dart';
import 'user_mapper.dart';

extension CookLogMapper on api.CookLog {
  CookLog toDomain() => CookLog(
    id: requireId(id, 'CookLog'),
    recipeId: recipe,
    servings: servings,
    rating: rating,
    comment: switch (comment?.trim()) {
      final text? when text.isNotEmpty => text,
      _ => null,
    },
    createdBy: createdBy?.toDomain(),
    createdAt:
        createdAt ?? (throw const FormatException('CookLog without a date')),
  );
}

extension NewCookLogMapper on NewCookLog {
  /// The request body. Without [NewCookLog.cookedAt], `created_at` is left
  /// out, so the server uses now.
  api.CookLog toApi() => api.CookLog(
    (b) => b
      ..recipe = recipeId
      ..servings = servings.toDouble()
      ..rating = rating
      ..comment = comment
      ..createdAt = cookedAt?.toUtc(),
  );
}

extension CookLogEditMapper on CookLogEdit {
  /// The PATCH body, as JSON: the generated `PatchedCookLog` leaves `null`
  /// fields out, and clearing needs them sent as `null`. An empty comment
  /// is sent as `null` too; Tandoor would store `""`.
  Map<String, Object?> toApiJson() => {
    'servings': servings,
    'rating': rating,
    'comment': comment,
    'created_at': cookedAt.toUtc().toIso8601String(),
  };
}
