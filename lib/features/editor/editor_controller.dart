import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/platform_providers.dart';
import '../../app/repository_providers.dart';
import '../../core/failures.dart';
import '../../domain/models/image_upload.dart';
import '../../domain/models/keyword.dart';
import '../../domain/models/parsed_ingredient.dart';
import '../../domain/models/recipe.dart';
import '../../domain/models/recipe_draft.dart';
import '../../domain/models/recipe_picture.dart';
import '../../domain/models/stored_draft.dart';
import '../../domain/repositories/draft_store.dart';
import '../../domain/services/recipe_draft_validation.dart';
import '../../domain/services/recipe_importer.dart';
import '../../domain/services/recipe_picture_saver.dart';
import '../planner/planner_providers.dart';
import '../recipe/recipe_providers.dart';
import '../search/search_providers.dart';

part 'editor_controller.g.dart';

/// What the recipe editor shows: the draft being edited and how saving it
/// went.
final class EditorState {
  const EditorState({
    required this.draft,
    this.original = const RecipeDraft(),
    this.recipeId,
    this.recipeName,
    this.updatedAt,
    this.saving = false,
    this.failure,
    this.showProblems = false,
    this.storedPictures = const RecipePictures(),
    this.pictures = const [],
    this.pictureFailure,
    this.offeredDraft,
    this.deleted = false,
  });

  /// The recipe being edited, `null` for a new one until it is created.
  final int? recipeId;

  /// The draft as the recipe is saved: as loaded, or as last saved from
  /// here. An empty draft for a new recipe.
  final RecipeDraft original;

  /// When the recipe was last changed on the server, as loaded.
  final DateTime? updatedAt;

  /// A draft from an earlier visit with changes that weren't saved, until
  /// the user restores ([RecipeEditor.restoreDraft]) or discards
  /// ([RecipeEditor.discardDraft]) it. Not overwritten meanwhile.
  final StoredDraft? offeredDraft;

  /// Whether the recipe on the server was changed after the offered draft
  /// started from it: saving the draft would overwrite those changes.
  bool get offeredDraftIsStale =>
      recipeId != null &&
      offeredDraft != null &&
      !_sameTime(offeredDraft!.baseUpdatedAt, updatedAt);

  /// Whether there are changes that saving would send: to the draft or the
  /// pictures.
  bool get isDirty => draft != original || picturesChanged;

  /// The recipe's pictures on the server, as loaded or last saved.
  final RecipePictures storedPictures;

  /// The pictures the recipe will have after saving, the title picture first.
  final List<DraftPicture> pictures;

  /// Whether saving changes the pictures.
  bool get picturesChanged => !samePictures(storedPictures, pictures);

  /// Why deleting or reordering pictures failed when saving. Those that
  /// weren't stored say so themselves (`DraftPicture.failure`).
  final Failure? pictureFailure;

  /// Whether the recipe itself is saved, but not all changes to its pictures.
  bool get picturesIncomplete =>
      pictureFailure != null || pictures.any((p) => p.failure != null);

  /// The recipe's name as it was loaded, for the header; `null` for a new
  /// recipe.
  final String? recipeName;
  final RecipeDraft draft;

  /// Whether the recipe was deleted from here: the editor closes without
  /// asking about changes, which are gone with the recipe.
  final bool deleted;

  /// While a save is under way. The form can't be saved again meanwhile.
  final bool saving;

  /// Why the last save failed, until the next try.
  final Failure? failure;

  /// Whether [problems] are shown at their fields: after the first try to
  /// save a draft that has some, so an empty new form isn't all red.
  final bool showProblems;

  /// What keeps the draft from being saved; see [validateDraft].
  Map<DraftField, DraftProblem> get problems => validateDraft(draft);

  EditorState _copyWith({
    RecipeDraft? draft,
    RecipeDraft? original,
    bool? saving,
    Failure? Function()? failure,
    bool? showProblems,
    int? recipeId,
    String? recipeName,
    DateTime? updatedAt,
    RecipePictures? storedPictures,
    List<DraftPicture>? pictures,
    Failure? Function()? pictureFailure,
    StoredDraft? Function()? offeredDraft,
    bool? deleted,
  }) => EditorState(
    recipeId: recipeId ?? this.recipeId,
    recipeName: recipeName ?? this.recipeName,
    updatedAt: updatedAt ?? this.updatedAt,
    draft: draft ?? this.draft,
    original: original ?? this.original,
    offeredDraft: offeredDraft != null ? offeredDraft() : this.offeredDraft,
    saving: saving ?? this.saving,
    failure: failure != null ? failure() : this.failure,
    showProblems: showProblems ?? this.showProblems,
    storedPictures: storedPictures ?? this.storedPictures,
    pictures: pictures ?? this.pictures,
    pictureFailure: pictureFailure != null
        ? pictureFailure()
        : this.pictureFailure,
    deleted: deleted ?? this.deleted,
  );
}

/// Hands the draft of an imported recipe to the editor for a new recipe,
/// which takes it when it opens.
class ImportedDraft {
  RecipeDraft? _draft;

  void put(RecipeDraft draft) => _draft = draft;

  RecipeDraft? take() {
    final draft = _draft;
    _draft = null;
    return draft;
  }
}

@Riverpod(keepAlive: true)
ImportedDraft importedDraft(Ref ref) => ImportedDraft();

/// Reads recipes from elsewhere; without the shopping items among the foods.
@riverpod
RecipeImporter recipeImporter(Ref ref) => RecipeImporter(
  foods: ref.watch(ingredientFoodsProvider),
  units: ref.watch(unitRepositoryProvider),
  keywords: ref.watch(keywordRepositoryProvider),
  recipes: ref.watch(recipeRepositoryProvider),
  pages: ref.watch(recipePageReaderProvider),
);

/// The recipe editor's state: the single source for all its tabs.
///
/// [recipeId] is the recipe to edit, `null` for a new one. Loading fetches
/// the recipe fresh from the server and fails with [OfflineFailure] rather
/// than edit a cached copy; failures are shown with a retry button instead
/// of retrying on their own.
///
/// Saving overwrites the recipe as it is on the server: the last save wins,
/// without checking for changes made elsewhere meanwhile, like Tandoor's own
/// editor (decided in M3, docs/ROADMAP.md).
///
/// Unsaved changes are kept in the [DraftStore] ([draftDelay] after the last
/// change, and when the editor closes), one draft per recipe and one for a
/// new recipe. Loading offers a stored draft that differs from the recipe
/// ([EditorState.offeredDraft]); saving deletes it, and so does
/// [discardChanges].
@Riverpod(retry: _noRetry)
class RecipeEditor extends _$RecipeEditor {
  /// How long after the last change the draft is stored.
  static const draftDelay = Duration(seconds: 1);

  late DraftStore _drafts;
  late DateTime Function() _clock;
  Timer? _draftTimer;

  /// The state to store as draft when [_draftTimer] fires.
  EditorState? _pendingDraft;

  /// The `Recipe.updatedAt` the changes started from: as loaded, as last
  /// saved from here, or as a restored draft's.
  DateTime? _draftBase;

  /// The pictures of the stored draft; `null` while none is stored.
  List<DraftPicture>? _draftPictures;

  /// The recipe the draft is stored for: a new recipe that was created, but
  /// not completely saved, has an id by now.
  int? get _draftKey => state.value?.recipeId ?? recipeId;

  var _pictureCount = 0;

  String _pictureId() =>
      'new-${_clock().microsecondsSinceEpoch}-${_pictureCount++}';

  @override
  Future<EditorState> build(int? recipeId) async {
    _drafts = ref.read(draftStoreProvider);
    _clock = ref.read(clockProvider);
    // Leaving the editor right after a change keeps it all the same.
    ref.onDispose(() => unawaited(flushDraft()));
    if (recipeId == null) {
      if (ref.read(importedDraftProvider).take() case final imported?) {
        final state = EditorState(
          draft: imported.copyWith(imageUrls: const []),
          // The server loads them when the recipe is saved.
          pictures: [
            for (final url in imported.imageUrls)
              DraftPicture(id: _pictureId(), importUrl: Uri.parse(url)),
          ],
        );
        // Kept like changes made here, in place of an older draft.
        _scheduleDraft(state);
        return state;
      }
    }
    final stored = _loadDraft(recipeId);
    if (recipeId == null) {
      return _offer(const EditorState(draft: RecipeDraft()), await stored);
    }
    // Not the offline copy: it may be old, and saving it later would undo
    // newer changes on the server.
    final recipe = await ref
        .read(recipeRepositoryProvider)
        .fetchRecipe(recipeId, allowCached: false);
    final pictures = await _loadPictures(recipe);
    final draft = RecipeDraft.fromRecipe(recipe);
    _draftBase = recipe.updatedAt;
    return _offer(
      EditorState(
        recipeId: recipeId,
        recipeName: recipe.name,
        updatedAt: recipe.updatedAt,
        draft: draft,
        original: draft,
        storedPictures: pictures,
        pictures: [for (final p in pictures.all) DraftPicture.stored(p)],
      ),
      await stored,
    );
  }

  Future<RecipePictures> _loadPictures(Recipe recipe) async {
    try {
      return await ref
          .read(recipePictureRepositoryProvider)
          .pictures(recipe.id, title: recipe.image);
    } on UnauthorizedFailure {
      // Tandoor's guests see only the title picture.
      return RecipePictures(
        title: switch (recipe.image) {
          final url? => RecipePicture.title(url),
          null => null,
        },
      );
    }
  }

  /// The stored draft for [recipeId]; `null` if it can't be read, which
  /// mustn't keep the editor from opening.
  Future<StoredDraft?> _loadDraft(int? recipeId) async {
    try {
      return await _drafts.load(recipeId);
    } on Object {
      return null;
    }
  }

  /// [state] offering [stored] if it has changes; a draft without any is
  /// deleted.
  EditorState _offer(EditorState state, StoredDraft? stored) {
    if (stored == null) return state;
    final changed =
        stored.draft.withBookKeywordsOf(state.original) != state.original ||
        (stored.pictures != null &&
            !samePictures(state.storedPictures, stored.pictures!));
    if (!changed) {
      unawaited(_deleteDraft(state.recipeId));
      return state;
    }
    return state._copyWith(offeredDraft: () => stored);
  }

  /// Continues with the offered draft: its changes replace the loaded
  /// recipe's.
  void restoreDraft() {
    final current = state.value;
    final stored = current?.offeredDraft;
    if (current == null || stored == null || current.saving) return;
    state = AsyncData(
      current._copyWith(
        draft: stored.draft.withBookKeywordsOf(current.original),
        pictures: switch (stored.pictures) {
          final pictures? => _stillThere(pictures, current.storedPictures),
          null => null,
        },
        offeredDraft: () => null,
      ),
    );
    _draftBase = stored.baseUpdatedAt;
    // The next write stores the pictures again: some may be left out, or the
    // draft is from a version that stored them differently.
    _draftPictures = null;
  }

  /// [pictures] of an older draft, without what is no longer on the server.
  static List<DraftPicture> _stillThere(
    List<DraftPicture> pictures,
    RecipePictures stored,
  ) {
    final originals = {
      for (final picture in stored.all) ?picture.original?.fileId,
      ...stored.leftOver,
    };
    PictureOriginal? kept(DraftPicture picture) =>
        originals.contains(picture.keptOriginal?.fileId)
        ? picture.keptOriginal
        : null;
    return [
      for (final picture in pictures)
        if (picture.stored case final old?)
          if (stored.all.where(old.isSame).firstOrNull case final now?)
            DraftPicture(
              id: picture.id,
              stored: now,
              upload: picture.upload,
              original: picture.original,
              keptOriginal: kept(picture),
            )
          else if (picture.upload != null)
            DraftPicture(
              id: picture.id,
              upload: picture.upload,
              original: picture.original,
              keptOriginal: kept(picture),
            )
          // Replaced meanwhile: the draft only left it as it was.
          else if (stored.title case final title? when old.isTitle)
            DraftPicture.stored(title)
          else
            ...const []
        else
          DraftPicture(
            id: picture.id,
            upload: picture.upload,
            original: picture.original,
            importUrl: picture.importUrl,
            keptOriginal: kept(picture),
          ),
    ];
  }

  /// Deletes the offered draft and continues with the recipe as loaded.
  void discardDraft() {
    final current = state.value;
    if (current?.offeredDraft == null) return;
    final next = current!._copyWith(offeredDraft: () => null);
    state = AsyncData(next);
    unawaited(_deleteDraft(_draftKey));
    // A change made while it was offered is stored then.
    if (next.isDirty) _scheduleDraft(next);
  }

  /// Deletes the draft of the changes made here, for leaving without
  /// saving them. Changes made afterwards are stored again.
  Future<void> discardChanges() async {
    _draftTimer?.cancel();
    _pendingDraft = null;
    await _deleteDraft(_draftKey);
  }

  /// Stores the draft now if a change is waiting for [draftDelay], e.g.
  /// when the app is hidden and may be closed.
  Future<void> flushDraft() async {
    _draftTimer?.cancel();
    final pending = _pendingDraft;
    _pendingDraft = null;
    if (pending == null || pending.offeredDraft != null) return;
    try {
      if (pending.isDirty) {
        final changed = !identical(_draftPictures, pending.pictures);
        // Before the write, so a flush meanwhile doesn't write it again.
        _draftPictures = pending.pictures;
        await _drafts.save(
          pending.recipeId,
          StoredDraft(
            draft: pending.draft,
            pictures: pending.picturesChanged ? pending.pictures : null,
            savedAt: _clock(),
            baseUpdatedAt: _draftBase,
          ),
          // Photos can be many MB; typing shouldn't write them again.
          picturesChanged: changed,
        );
      } else {
        await _deleteDraft(pending.recipeId);
      }
    } on Object {
      // The draft is a safety net; editing goes on without it. The next
      // write stores everything.
      _draftPictures = null;
    }
  }

  Future<void> _deleteDraft(int? recipeId) async {
    _draftPictures = null;
    try {
      await _drafts.delete(recipeId);
    } on Object {
      // A draft left behind is offered again, and can be discarded then.
    }
  }

  /// Changes the draft. Ignored while loading or saving; returns whether
  /// the change was made.
  bool edit(RecipeDraft Function(RecipeDraft draft) change) =>
      _change((state) => state._copyWith(draft: change(state.draft)));

  void _editPictures(
    List<DraftPicture> Function(List<DraftPicture> pictures) change,
  ) => _change(
    (state) => state._copyWith(pictures: change([...state.pictures])),
  );

  /// Adds [images] after the other pictures. This and the following methods
  /// do nothing while loading or saving.
  void addPictures(Iterable<ImageUpload> images) => _editPictures(
    (pictures) => [
      ...pictures,
      for (final image in images) DraftPicture(id: _pictureId(), upload: image),
    ],
  );

  /// Moves the picture [id] to place [to]; the first is the title picture.
  void movePicture(String id, int to) => _editPictures((pictures) {
    final from = pictures.indexWhere((p) => p.id == id);
    if (from < 0 || to < 0 || to >= pictures.length) return pictures;
    return pictures..insert(to, pictures.removeAt(from));
  });

  /// Removes the picture [id] and returns the function that brings it back.
  void Function() removePicture(String id) {
    final pictures = state.value?.pictures ?? const [];
    final index = pictures.indexWhere((p) => p.id == id);
    if (index < 0) return () {};
    final removed = pictures[index];
    _editPictures((pictures) => pictures..removeAt(index));
    return () {
      final current = ref.mounted ? state.value : null;
      if (current == null || current.pictures.any((p) => p.id == id)) return;
      // Saving may have deleted it on the server meanwhile.
      final back = _stillThere([removed], current.storedPictures);
      _editPictures(
        (pictures) =>
            pictures..insertAll(index.clamp(0, pictures.length), back),
      );
    };
  }

  /// The photo to cut the picture [picture] from: the whole one, if there is
  /// one. Throws a [Failure] if it can't be loaded.
  Future<ImageUpload> wholePhoto(DraftPicture picture) async {
    final repository = ref.read(recipePictureRepositoryProvider);
    if (picture.original case final original?) return original;
    if (picture.keptOriginal case final kept?) {
      return repository.download(kept.url);
    }
    return picture.upload ?? await repository.download(picture.stored!.url);
  }

  /// Makes the picture [id] the [part] cut from [whole] ([wholePhoto]).
  void cutPicture(String id, ImageUpload part, {required ImageUpload whole}) =>
      _editPictures(
        (pictures) => [
          for (final picture in pictures)
            if (picture.id != id)
              picture
            else if (picture.original != null || picture.keptOriginal != null)
              picture.cut(part)
            else
              picture.cut(part, from: whole),
        ],
      );

  /// Hides what the import left to check, once the user has.
  void finishReview() => edit((draft) => draft.copyWith(imported: false));

  /// Changes the state with [change]. Ignored while loading or saving;
  /// returns whether the change was made.
  bool _change(EditorState Function(EditorState state) change) {
    final current = state.value;
    if (current == null || current.saving) return false;
    final changed = change(current);
    state = AsyncData(changed);
    _scheduleDraft(changed);
    return true;
  }

  /// Stores [state] as draft after [draftDelay], unless it changes again
  /// meanwhile.
  void _scheduleDraft(EditorState state) {
    _pendingDraft = state;
    _draftTimer?.cancel();
    _draftTimer = Timer(draftDelay, () => unawaited(flushDraft()));
  }

  /// Adds [keyword] to the draft unless it is there already.
  void addKeyword(Keyword keyword) => edit(
    (draft) => draft.keywords.any((k) => k.id == keyword.id)
        ? draft
        : draft.copyWith(
            keywords: [...draft.keywords, NamedRef.keyword(keyword)],
          ),
  );

  /// Removes the keyword at [index] from the draft.
  void removeKeywordAt(int index) => edit(
    (draft) => draft.copyWith(keywords: [...draft.keywords]..removeAt(index)),
  );

  /// Parses [line] with Tandoor's ingredient parser and adds the result to
  /// the step at [step], or to the last step if `null` (decided in M3,
  /// docs/ROADMAP.md). Returns what was added, or `null` if [line] is blank
  /// or the draft can't be changed (loading, saving).
  ///
  /// A line the parser can't split is added all the same, with its text as
  /// note and no food ([ParsedIngredient.unparsed]). Throws the [Failure] of
  /// a request that fails (offline, …); nothing is added then.
  Future<IngredientDraft?> addLine(String line, {int? step}) async {
    if (line.trim().isEmpty) return null;
    final current = state.value;
    if (current == null || current.saving) return null;
    final parsed = await ref.read(ingredientParserProvider).parse(line);
    if (!ref.mounted) return null;
    final ingredient = parsed.toDraft();
    final added = edit((draft) => draft.addIngredient(ingredient, step: step));
    return added ? ingredient : null;
  }

  /// Registers [finish] to be awaited by [save] before it saves: an
  /// ingredient entry adds the line typed into it (or still being parsed)
  /// and returns whether that worked. Returns the function that unregisters
  /// it.
  ///
  /// So a line typed right before "Speichern" is saved too, and a line that
  /// can't be added stops the save, with the entry saying why, instead of
  /// being lost.
  ///
  /// [hasText] says whether a line is typed in, so leaving the editor asks
  /// first ([hasUnaddedLine]).
  void Function() addPendingLine(
    Future<bool> Function() finish, {
    bool Function()? hasText,
  }) {
    _pendingLines.add(finish);
    if (hasText != null) _typedLines.add(hasText);
    return () {
      _pendingLines.remove(finish);
      if (hasText != null) _typedLines.remove(hasText);
    };
  }

  final _pendingLines = <Future<bool> Function()>{};
  final _typedLines = <bool Function()>{};

  /// Whether an ingredient entry holds a line that isn't added yet. It isn't
  /// in the draft, but leaving would lose it.
  bool get hasUnaddedLine => _typedLines.any((hasText) => hasText());

  /// Adds a section header with [title] at the end of the step at [step],
  /// or of the last step if `null`. A blank title adds nothing.
  void addHeader(String title, {int? step}) {
    if (title.trim().isEmpty) return;
    edit(
      (draft) => draft.addIngredient(IngredientDraft.header(title), step: step),
    );
  }

  /// Replaces the ingredient at [index] of the step at [step].
  void updateIngredient(int step, int index, IngredientDraft ingredient) =>
      edit((draft) => draft.replaceIngredient(step, index, ingredient));

  /// Removes the ingredient at [index] of the step at [step].
  void removeIngredient(int step, int index) =>
      edit((draft) => draft.removeIngredient(step, index));

  /// Moves the ingredient at [index] of the step at [step] by [offset]
  /// places within the step (-1 up, 1 down); not past its ends.
  void moveIngredient(int step, int index, int offset) =>
      edit((draft) => draft.moveIngredient(step, index, index + offset));

  /// Adds an empty step at the end.
  void addStep() => edit((draft) => draft.addStep());

  /// Removes the step at [index] with its ingredients.
  void removeStep(int index) => edit((draft) => draft.removeStep(index));

  /// Moves the step at [index] by [offset] places (-1 up, 1 down); not past
  /// the ends.
  void moveStep(int index, int offset) =>
      edit((draft) => draft.moveStep(index, index + offset));

  /// Moves the step at [index] to place [to].
  void reorderStep(int index, int to) =>
      edit((draft) => draft.moveStep(index, to));

  /// Sets the instruction of the step at [index].
  void setStepInstruction(int index, String instruction) => edit(
    (draft) =>
        draft.changeStep(index, (s) => s.copyWith(instruction: instruction)),
  );

  /// Sets the name of the step at [index].
  void setStepName(int index, String name) =>
      edit((draft) => draft.changeStep(index, (s) => s.copyWith(name: name)));

  /// Sets the explicit duration of the step at [index], in whole minutes;
  /// [Duration.zero] for none.
  void setStepTime(int index, Duration time) => edit(
    (draft) => draft.changeStep(
      index,
      (s) => s.copyWith(time: Duration(minutes: time.inMinutes)),
    ),
  );

  /// Moves the ingredient at [index] of the step at [from] to the end of the
  /// step at [to].
  void moveIngredientToStep(int from, int index, int to) =>
      edit((draft) => draft.moveIngredientToStep(from, index, to));

  /// Saves the draft, creating the recipe if it is new, then its pictures,
  /// and returns the recipe as saved.
  ///
  /// Returns `null` if the editor should stay open: the draft has problems,
  /// which are then shown at their fields; saving failed
  /// ([EditorState.failure]); not all pictures could be saved
  /// ([EditorState.picturesIncomplete]), while the recipe is, and saving again
  /// tries the rest; or another save is under way.
  ///
  /// Adds the lines typed into ingredient entries first
  /// ([addPendingLine]); returns `null` without saving if one can't be
  /// added.
  Future<Recipe?> save() async {
    if (state.value?.saving ?? true) return null;
    for (final finish in [..._pendingLines]) {
      final added = await finish();
      if (!ref.mounted || !added) return null;
    }
    final current = state.value;
    if (current == null || current.saving) return null;
    if (current.problems.isNotEmpty) {
      state = AsyncData(
        current._copyWith(showProblems: true, failure: () => null),
      );
      return null;
    }
    // What the last save said no longer applies.
    final base = current._copyWith(
      showProblems: true,
      failure: () => null,
      pictureFailure: () => null,
    );
    state = AsyncData(base._copyWith(saving: true));
    final draft = current.draft.copyWith(name: current.draft.name.trim());
    final repository = ref.read(recipeRepositoryProvider);
    Recipe saved;
    try {
      saved = switch (current.recipeId) {
        final id? => await repository.updateRecipe(id, draft),
        null => await repository.createRecipe(draft),
      };
    } on Object catch (error) {
      // Anything else, too: a save stuck in `saving` would lock the editor.
      if (ref.mounted) {
        state = AsyncData(
          base._copyWith(saving: false, failure: () => _asFailure(error)),
        );
      }
      return null;
    }
    // The pictures go in requests of their own, once the recipe exists. The
    // app may be closed meanwhile: then the draft has what is missing, for the
    // recipe there is now.
    Future<void> keep(List<DraftPicture> pictures) async {
      _draftTimer?.cancel();
      _pendingDraft = null;
      try {
        await _drafts.save(
          saved.id,
          StoredDraft(
            draft: RecipeDraft.fromRecipe(saved),
            pictures: pictures,
            savedAt: _clock(),
            baseUpdatedAt: saved.updatedAt,
          ),
        );
      } on Object {
        // Without the safety net, then.
        return;
      }
      if (current.recipeId == null) await _deleteDraft(null);
    }

    if (current.picturesChanged) await keep(current.pictures);
    final result =
        await RecipePictureSaver(
          repository,
          ref.read(recipePictureRepositoryProvider),
        ).save(
          saved.id,
          stored: current.storedPictures,
          wanted: current.pictures,
          onChange: (pictures) {
            if (ref.mounted) {
              state = AsyncData(
                state.requireValue._copyWith(pictures: pictures),
              );
            }
          },
          onRescued: keep,
        );
    saved = saved.copyWith(image: result.stored.title?.url);
    final next = base._copyWith(
      saving: false,
      recipeId: saved.id,
      recipeName: saved.name,
      updatedAt: saved.updatedAt,
      original: current.draft,
      storedPictures: result.stored,
      pictures: result.pictures,
      pictureFailure: () => result.failure,
    );
    _draftBase = saved.updatedAt;
    // Saved again, it is this recipe that changes, with its steps.
    final stored = RecipeDraft.fromRecipe(saved);
    final incomplete = next.picturesIncomplete
        ? next._copyWith(draft: stored, original: stored)
        : null;
    if (incomplete == null) {
      // Saved: the draft has done its job.
      await discardChanges();
      if (current.recipeId == null) await _deleteDraft(saved.id);
    } else {
      // At once: a picture may be nowhere else.
      _pendingDraft = incomplete;
      await flushDraft();
    }
    if (!ref.mounted) return saved;
    // Screens showing the recipe load it again, as saved, also the meal
    // plans, which show its name and image.
    ref
      ..invalidate(recipeProvider(saved.id))
      ..invalidate(recipePicturesProvider)
      ..invalidate(searchResultsProvider)
      ..invalidate(weekPlansProvider);
    state = AsyncData(incomplete ?? next);
    return incomplete == null ? saved : null;
  }

  /// Deletes the recipe from the server, and with it the draft stored for
  /// it. Returns `null` once it is gone ([EditorState.deleted]; a recipe the
  /// server no longer has counts), else why it isn't. Does nothing for a new
  /// recipe, or while saving.
  ///
  /// The editor stays locked after a deletion: the screen leaves.
  Future<Failure?> deleteRecipe() async {
    final current = state.value;
    final id = current?.recipeId;
    if (current == null || id == null || current.saving) return null;
    final pictures = ref.read(recipePictureRepositoryProvider);
    state = AsyncData(current._copyWith(saving: true, failure: () => null));
    try {
      await ref.read(recipeRepositoryProvider).deleteRecipe(id);
    } on NotFoundFailure {
      // Deleted elsewhere meanwhile: as good as done.
    } on Object catch (error) {
      if (ref.mounted) {
        state = AsyncData(state.requireValue._copyWith(saving: false));
      }
      return _asFailure(error);
    }
    // Its files go along; one that stays is only a bit of space.
    unawaited(pictures.deleteAll(id).catchError((_) {}));
    await discardChanges();
    if (ref.mounted) {
      // Screens listing or showing the recipe load again, also the meal
      // plans, which Tandoor deletes with it.
      ref
        ..invalidate(searchResultsProvider)
        ..invalidate(weekPlansProvider);
      state = AsyncData(state.requireValue._copyWith(deleted: true));
    }
    return null;
  }
}

bool _sameTime(DateTime? a, DateTime? b) =>
    a?.microsecondsSinceEpoch == b?.microsecondsSinceEpoch;

/// [error] as a [Failure]; anything else as a [ServerFailure].
Failure _asFailure(Object error) =>
    error is Failure ? error : ServerFailure(cause: error);

Duration? _noRetry(int retryCount, Object error) => null;
