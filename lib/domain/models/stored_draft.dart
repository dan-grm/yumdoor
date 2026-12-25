import 'recipe_draft.dart';
import 'recipe_picture.dart';

/// Unsaved changes from the recipe editor, kept on the device so a reload, a
/// crash or lost connectivity doesn't throw them away.
///
/// Everything the editor changes: the [draft] of all tabs and the [pictures].
final class StoredDraft {
  const StoredDraft({
    required this.draft,
    required this.savedAt,
    this.baseUpdatedAt,
    this.pictures,
  });

  final RecipeDraft draft;

  /// The pictures the recipe is to have; `null` if they weren't changed.
  final List<DraftPicture>? pictures;

  /// When the draft was stored.
  final DateTime savedAt;

  /// When the recipe the draft started from was last changed on the server
  /// (`Recipe.updatedAt`); `null` for a new recipe. A recipe changed since
  /// has changes the draft would overwrite.
  final DateTime? baseUpdatedAt;
}
