import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/models/image_upload.dart';
import '../../domain/models/recipe_draft.dart';
import '../../domain/models/recipe_picture.dart';
import '../../domain/models/stored_draft.dart';
import '../../domain/repositories/draft_store.dart';
import 'cache_database.dart';

/// Keeps the editor's drafts in the [CacheDatabase]'s `editor_draft` table.
class DraftCache implements DraftStore {
  DraftCache(this._db);

  final CacheDatabase _db;

  static int _key(int? recipeId) => recipeId ?? newRecipeDraftId;

  @override
  Future<StoredDraft?> load(int? recipeId) async {
    final query = _db.select(_db.editorDrafts)
      ..where((d) => d.recipeId.equals(_key(recipeId)));
    final row = await query.getSingleOrNull();
    if (row == null) return null;
    try {
      final json = jsonDecode(row.json) as Map<String, dynamic>;
      return StoredDraft(
        draft: RecipeDraft.fromJson(json),
        savedAt: row.savedAt,
        baseUpdatedAt: switch (row.baseUpdatedAt) {
          final micros? => DateTime.fromMicrosecondsSinceEpoch(
            micros,
            isUtc: true,
          ),
          null => null,
        },
        pictures: row.hasPictures
            ? await _pictures(recipeId)
            : _olderPictures(row, json),
      );
    } on Object {
      // Only if RecipeDraft changed in a way its JSON doesn't follow.
      await delete(recipeId);
      return null;
    }
  }

  Future<List<DraftPicture>> _pictures(int? recipeId) async {
    final query = _db.select(_db.editorDraftPictures)
      ..where((p) => p.recipeId.equals(_key(recipeId)))
      ..orderBy([(p) => OrderingTerm.asc(p.position)]);
    return [
      for (final row in await query.get())
        _picture(
          jsonDecode(row.json) as Map<String, dynamic>,
          row.upload,
          row.original,
        ),
    ];
  }

  /// The photo of a draft stored when a recipe had only one.
  static List<DraftPicture>? _olderPictures(
    EditorDraftRow row,
    Map<String, dynamic> json,
  ) {
    if ((row.imageBytes, row.imageFileName, row.imageMimeType) case (
      final bytes?,
      final fileName?,
      final mimeType?,
    )) {
      return [
        DraftPicture(
          id: 'draft',
          upload: ImageUpload(
            bytes: bytes,
            fileName: fileName,
            mimeType: mimeType,
          ),
        ),
      ];
    }
    if (json['imageUrl'] case final String url) {
      return [DraftPicture(id: 'draft', importUrl: Uri.parse(url))];
    }
    return row.removeImage ? const [] : null;
  }

  @override
  Future<void> save(
    int? recipeId,
    StoredDraft draft, {
    bool picturesChanged = true,
  }) => _db.transaction(() async {
    final row = EditorDraftsCompanion(
      recipeId: Value(_key(recipeId)),
      json: Value(jsonEncode(draft.draft.toJson())),
      savedAt: Value(draft.savedAt),
      baseUpdatedAt: Value(draft.baseUpdatedAt?.microsecondsSinceEpoch),
    );
    if (!picturesChanged) {
      final updated = await (_db.update(
        _db.editorDrafts,
      )..where((d) => d.recipeId.equals(_key(recipeId)))).write(row);
      if (updated > 0) return;
    }
    await _db
        .into(_db.editorDrafts)
        .insertOnConflictUpdate(
          row.copyWith(
            hasPictures: Value(draft.pictures != null),
            removeImage: const Value(false),
            imageBytes: const Value(null),
            imageFileName: const Value(null),
            imageMimeType: const Value(null),
          ),
        );
    await _deletePictures(recipeId);
    for (final (index, picture)
        in (draft.pictures ?? const <DraftPicture>[]).indexed) {
      await _db
          .into(_db.editorDraftPictures)
          .insert(
            EditorDraftPicturesCompanion.insert(
              recipeId: _key(recipeId),
              position: index,
              json: jsonEncode(_toJson(picture)),
              upload: Value(picture.upload?.bytes),
              original: Value(picture.original?.bytes),
            ),
          );
    }
  });

  Future<void> _deletePictures(int? recipeId) => (_db.delete(
    _db.editorDraftPictures,
  )..where((p) => p.recipeId.equals(_key(recipeId)))).go();

  @override
  Future<void> delete(int? recipeId) => _db.transaction(() async {
    await (_db.delete(
      _db.editorDrafts,
    )..where((d) => d.recipeId.equals(_key(recipeId)))).go();
    await _deletePictures(recipeId);
  });

  @override
  Future<void> clear() => _db.transaction(() async {
    await _db.delete(_db.editorDrafts).go();
    await _db.delete(_db.editorDraftPictures).go();
  });
}

// The JSON of a DraftPicture, without the bytes of its photos.

Map<String, Object?> _toJson(DraftPicture picture) => {
  'id': picture.id,
  if (picture.stored case final stored?)
    'stored': {
      'key': stored.key,
      'fileId': stored.fileId,
      'position': stored.position,
      'url': '${stored.url}',
      'original': _originalToJson(stored.original),
    },
  'upload': _uploadToJson(picture.upload),
  'original': _uploadToJson(picture.original),
  'keptOriginal': _originalToJson(picture.keptOriginal),
  'importUrl': picture.importUrl?.toString(),
};

Object? _uploadToJson(ImageUpload? image) => image == null
    ? null
    : {'fileName': image.fileName, 'mimeType': image.mimeType};

Object? _originalToJson(PictureOriginal? original) => original == null
    ? null
    : {'fileId': original.fileId, 'url': '${original.url}'};

DraftPicture _picture(
  Map<String, dynamic> json,
  Uint8List? upload,
  Uint8List? original,
) => DraftPicture(
  id: json['id'] as String,
  stored: switch (json['stored']) {
    {
      'key': final String key,
      'fileId': final int fileId,
      'position': final int position,
      'url': final String url,
      'original': final original,
    } =>
      RecipePicture.further(
        key: key,
        fileId: fileId,
        position: position,
        url: Uri.parse(url),
        original: _original(original),
      ),
    {'url': final String url, 'original': final original} =>
      RecipePicture.title(Uri.parse(url), original: _original(original)),
    _ => null,
  },
  upload: _upload(json['upload'], upload),
  original: _upload(json['original'], original),
  keptOriginal: _original(json['keptOriginal']),
  importUrl: switch (json['importUrl']) {
    final String url => Uri.parse(url),
    _ => null,
  },
);

ImageUpload? _upload(Object? json, Uint8List? bytes) => switch (json) {
  {'fileName': final String fileName, 'mimeType': final String mimeType}
      when bytes != null =>
    ImageUpload(bytes: bytes, fileName: fileName, mimeType: mimeType),
  _ => null,
};

PictureOriginal? _original(Object? json) => switch (json) {
  {'fileId': final int fileId, 'url': final String url} => (
    fileId: fileId,
    url: Uri.parse(url),
  ),
  _ => null,
};
