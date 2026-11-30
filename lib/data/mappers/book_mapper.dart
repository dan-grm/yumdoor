import 'package:tandoor_api/tandoor_api.dart' as api;

import '../../domain/models/recipe_book.dart';
import 'mapping.dart';
import 'saved_filter_mapper.dart';
import 'user_mapper.dart';

extension BookMapper on api.RecipeBook {
  /// [userId] is the current user's, to tell their own books and saved
  /// searches from those shared with them.
  RecipeBook toDomain({required int userId}) {
    final owner =
        createdBy?.toDomain() ??
        (throw const FormatException('RecipeBook without created_by'));
    return RecipeBook(
      id: requireId(id, 'RecipeBook'),
      name: name,
      description: description ?? '',
      owner: owner,
      own: owner.id == userId,
      sharedWith: [for (final user in shared) user.toDomain()],
      savedSearch: filter?.toDomain(userId: userId),
      order: order ?? 0,
    );
  }
}
