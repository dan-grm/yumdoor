import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/offline.dart';
import '../../app/platform_providers.dart';
import '../../app/session.dart';
import '../../core/failures.dart';
import '../../design/components/buttons.dart';
import '../../design/design.dart';
import '../../domain/services/draft_review.dart';
import '../../domain/models/image_upload.dart';
import '../../domain/models/recipe_picture.dart';
import '../../l10n/formatting.dart';
import '../../l10n/l10n.dart';
import '../../platform/image_picker/image_picker_service.dart';
import '../../platform/image_processor/image_processor.dart';
import '../../platform/unload_guard/unload_guard.dart';
import '../common/crop_screen.dart';
import '../common/failure_view.dart';
import '../common/layout.dart';
import '../common/loading_indicator.dart';
import '../common/offline_disabled.dart';
import '../common/up_scope.dart';
import '../search/search_location.dart';
import 'editor_controller.dart';
import 'general_tab.dart';
import 'ingredients_tab.dart';
import 'pictures_area.dart';
import 'steps_tab.dart';

/// The tabs of the editor (mockup 09-rezept-bearbeiten).
enum EditorTab { general, ingredients, steps }

/// Where the editor for the recipe [recipeId] is.
String editLocation(int recipeId) => '/recipe/$recipeId/edit';

/// Where the editor for a new recipe is.
const newRecipeLocation = '/recipe/new';

/// `GoRoute.onExit` of the editor's routes: whether the editor may close.
///
/// Called for every way of leaving it: "Abbrechen", back, and any other
/// route change (a link, the browser's back button, a typed URL). With
/// unsaved changes it asks "Änderungen verwerfen?" first, and deletes the
/// draft if the user agrees. Not while saving: the editor closes on its own
/// once saved.
Future<bool> confirmEditorExit(
  BuildContext context,
  GoRouterState state,
) async {
  // The app is being torn down.
  if (!context.mounted) return true;
  final container = ProviderScope.containerOf(context, listen: false);
  final provider = recipeEditorProvider(
    int.tryParse(state.pathParameters['id'] ?? ''),
  );
  if (!container.exists(provider)) return true;
  // Logged out: login takes over. Logout deleted the drafts; none may be
  // stored after it for the next user to find.
  if (container.exists(sessionControllerProvider)) {
    final session = container.read(sessionControllerProvider);
    if (session.hasValue && session.value == null) {
      await container.read(provider.notifier).discardChanges();
      return true;
    }
  }
  final editor = container.read(provider).value;
  if (editor == null) return true;
  // Deleted from here: nothing left to lose.
  if (editor.deleted) return true;
  if (editor.saving) return false;
  if (!editor.isDirty && !container.read(provider.notifier).hasUnaddedLine) {
    return true;
  }
  final discard = await showDialog<bool>(
    context: context,
    builder: (context) {
      final t = context.tokens;
      final l10n = context.l10n;
      return AlertDialog(
        title: Text(l10n.editorDiscardTitle),
        content: Text(l10n.editorDiscardBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.editorDiscardKeepEditing),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: t.danger),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.editorDiscard),
          ),
        ],
      );
    },
  );
  if (discard != true) return false;
  if (container.exists(provider)) {
    await container.read(provider.notifier).discardChanges();
  }
  return true;
}

/// The recipe editor (mockup `09-rezept-bearbeiten`): "Abbrechen", the
/// title and "Speichern" on top, then the tabs Allgemein, Zutaten and
/// Schritte. [recipeId] is the recipe to edit, `null` for a new one.
///
/// Saving returns to the recipe, which then shows the saved version; for a
/// new recipe it replaces the editor. Offline, "Speichern" is disabled and
/// nothing is queued.
class EditorScreen extends ConsumerStatefulWidget {
  const EditorScreen({super.key, this.recipeId});

  final int? recipeId;

  @override
  ConsumerState<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends ConsumerState<EditorScreen> {
  var _tab = EditorTab.general;

  late final ImagePickerService _picker = ref.read(imagePickerServiceProvider);

  /// Files dropped onto the window. Listened to on every tab, so a file
  /// dropped on another one isn't opened by the browser in place of the app.
  StreamSubscription<ImageDropEvent>? _drops;

  /// Whether an image file is being dragged over the window.
  var _dragging = false;

  /// The files last chosen or dropped that can't be used.
  var _rejected = const <RejectedImage>[];

  /// How many chosen photos are still being read and shrunk. Saving waits for
  /// them, or they would be missing.
  var _reading = 0;

  /// Whether a photo is being loaded for cropping, or cut.
  var _cropping = false;

  bool get _busy => _reading > 0 || _cropping;

  late final UnloadGuard _unloadGuard = ref.read(unloadGuardProvider);

  /// Stores the draft right away when the app is hidden: it may be closed
  /// before the draft's delay is over.
  late final AppLifecycleListener _lifecycle;

  /// Whether the dialog offering a stored draft is open.
  var _offering = false;

  /// How often a draft was restored; the form is built anew each time.
  var _restored = 0;

  @override
  void initState() {
    super.initState();
    if (_picker.supportsDrop) _drops = _picker.drops.listen(_onDrop);
    _lifecycle = AppLifecycleListener(
      onHide: () => unawaited(_editor.flushDraft()),
    );
    ref.listenManual(recipeEditorProvider(widget.recipeId), (_, next) {
      final state = next.value;
      _unloadGuard.active = state?.isDirty ?? false;
      if (state?.offeredDraft != null && !_offering) {
        _offering = true;
        // Not while building, which is where this first runs.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_offerDraft());
        });
      }
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    unawaited(_drops?.cancel());
    _lifecycle.dispose();
    _unloadGuard.active = false;
    super.dispose();
  }

  /// Asks whether to continue with the draft stored on an earlier visit.
  Future<void> _offerDraft() async {
    final state = ref.read(recipeEditorProvider(widget.recipeId)).value;
    final stored = state?.offeredDraft;
    if (state == null || stored == null) {
      _offering = false;
      return;
    }
    final restore = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _DraftDialog(
        savedAt: stored.savedAt,
        stale: state.offeredDraftIsStale,
      ),
    );
    _offering = false;
    if (!mounted) return;
    // Closed some other way (e.g. back): keep the work rather than lose it;
    // leaving still asks.
    if (restore ?? true) {
      _editor.restoreDraft();
      setState(() => _restored++);
    } else {
      _editor.discardDraft();
    }
  }

  RecipeEditor get _editor =>
      ref.read(recipeEditorProvider(widget.recipeId).notifier);

  /// [_canChange] now, for event handlers.
  bool get _canChangePictures =>
      _canChange(
        ref.read(recipeEditorProvider(widget.recipeId)).value,
        offline: ref.read(isOfflineProvider),
      ) &&
      !_offering;

  /// Whether the pictures can be changed: loaded, online and not saving.
  static bool _canChange(EditorState? state, {required bool offline}) =>
      state != null && !state.saving && !offline;

  void _onDrop(ImageDropEvent event) {
    switch (event) {
      case ImageDragHover(:final isOver):
        setState(() => _dragging = isOver && _canChangePictures);
      case ImageDropReading(:final count):
        setState(() {
          _reading += count;
          // Shows where they go.
          if (_canChangePictures) _tab = EditorTab.general;
        });
      case ImageDropped(:final results):
        setState(() {
          _dragging = false;
          _reading = math.max(0, _reading - results.length);
          if (_canChangePictures) _tab = EditorTab.general;
        });
        _addImages(results);
    }
  }

  /// Opens the camera or a file picker; called right from the tap, as
  /// browsers require.
  Future<void> _pick({required bool camera}) async {
    var count = 0;
    void reading(int chosen) {
      if (mounted) setState(() => _reading += count = chosen);
    }

    final results = camera
        ? [?await _picker.pickFromCamera(onReading: () => reading(1))]
        : await _picker.pickFiles(onReading: reading);
    if (!mounted) return;
    setState(() => _reading -= count);
    _addImages(results);
  }

  void _addImages(List<ImagePickResult> results) {
    if (results.isEmpty || !_canChangePictures) return;
    setState(() => _rejected = [...results.whereType<RejectedImage>()]);
    final images = results.whereType<PickedImage>();
    if (images.isEmpty) return;
    _editor.addPictures([
      for (final PickedImage(:bytes, :fileName, :mimeType) in images)
        ImageUpload(bytes: bytes, fileName: fileName, mimeType: mimeType),
    ]);
  }

  void _onPicture(DraftPicture picture, int index, PictureAction action) {
    if (!_canChangePictures) return;
    setState(() => _rejected = const []);
    switch (action) {
      case PictureAction.crop:
        unawaited(_crop(picture));
      case PictureAction.makeTitle:
        _editor.movePicture(picture.id, 0);
      case PictureAction.left:
        _editor.movePicture(picture.id, index - 1);
      case PictureAction.right:
        _editor.movePicture(picture.id, index + 1);
      case PictureAction.remove:
        final undo = _editor.removePicture(picture.id);
        final l10n = context.l10n;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(l10n.pictureRemoved),
              action: SnackBarAction(label: l10n.pictureUndo, onPressed: undo),
              persist: false,
            ),
          );
      case PictureAction.retry:
        unawaited(_save());
    }
  }

  Future<void> _crop(DraftPicture picture) async {
    final messenger = ScaffoldMessenger.of(context);
    void fail(String message) =>
        messenger.showSnackBar(SnackBar(content: Text(message)));
    final ImageUpload whole;
    setState(() => _cropping = true);
    try {
      whole = await _editor.wholePhoto(picture);
    } on Failure catch (failure) {
      if (mounted) fail(pictureFailureMessage(context, failure));
      return;
    } finally {
      if (mounted) setState(() => _cropping = false);
    }
    if (!mounted) return;
    final area = await showCropScreen(
      context,
      bytes: whole.bytes,
      aspect: recipePictureAspect,
    );
    if (area == null || !mounted) return;
    setState(() => _cropping = true);
    ProcessedImage? part;
    try {
      part = await ref
          .read(imageProcessorProvider)
          .process(whole.bytes, crop: area);
    } on Object {
      // Said below.
    } finally {
      if (mounted) setState(() => _cropping = false);
    }
    if (!mounted) return;
    if (part == null) return fail(context.l10n.editorImageUnreadable);
    _editor.cutPicture(
      picture.id,
      ImageUpload(
        bytes: part.bytes,
        fileName: part.mimeType == 'image/jpeg' ? 'image.jpg' : 'image.png',
        mimeType: part.mimeType,
      ),
      whole: whole,
    );
  }

  /// Back to where the editor was opened from: the recipe, or search (where
  /// new recipes are started) for a new recipe if the editor was opened
  /// directly.
  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(switch (widget.recipeId) {
        final id? => '/recipe/$id',
        null => searchPath,
      });
    }
  }

  Future<void> _save() async {
    if (_busy) return;
    // With the undo for a picture that saving deletes.
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    FocusManager.instance.primaryFocus?.unfocus();
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final saved = await _editor.save();
    if (saved == null || !mounted) return;
    messenger.showSnackBar(SnackBar(content: Text(l10n.editorSaved)));
    if (widget.recipeId == null) {
      // The new recipe takes the editor's place, so back leads to search.
      if (context.canPop()) {
        context.pushReplacement('/recipe/${saved.id}');
      } else {
        context.go('/recipe/${saved.id}');
      }
    } else {
      _leave();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = recipeEditorProvider(widget.recipeId);
    final editor = ref.watch(provider);
    final state = editor.value;
    final saving = state?.saving ?? false;
    final offline = ref.watch(isOfflineProvider);

    final canSave = state != null && !saving && !offline && !_busy;

    // Opened directly (a new recipe from a link), back leads to search.
    return UpScope(
      onUp: _leave,
      // Leaving while saving would race with the return after it.
      canPop: !saving,
      // Keyboard: Ctrl/Cmd+S saves, Esc leaves (through the same guard as
      // "Abbrechen"), Alt+1 to Alt+3 switch the tabs. Dialogs and menus are
      // other routes, so Esc closes those first.
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyS, control: true): () {
            if (canSave) unawaited(_save());
          },
          const SingleActivator(LogicalKeyboardKey.keyS, meta: true): () {
            if (canSave) unawaited(_save());
          },
          const SingleActivator(LogicalKeyboardKey.escape): () {
            if (!saving) _leave();
          },
          for (final (index, key) in [
            LogicalKeyboardKey.digit1,
            LogicalKeyboardKey.digit2,
            LogicalKeyboardKey.digit3,
          ].indexed)
            SingleActivator(key, alt: true): () =>
                setState(() => _tab = EditorTab.values[index]),
        },
        child: Focus(
          autofocus: true,
          skipTraversal: true,
          child: Scaffold(
            body: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Header(
                    recipeName: state?.recipeName,
                    isNew: widget.recipeId == null,
                    saving: saving,
                    canSave: state != null && !_busy,
                    onCancel: saving ? null : _leave,
                    onSave: _save,
                  ),
                  Expanded(
                    child: switch (editor) {
                      AsyncData(:final value) => _Body(
                        // A restored draft replaces what the fields hold.
                        key: ValueKey(_restored),
                        recipeId: widget.recipeId,
                        state: value,
                        tab: _tab,
                        onTab: (tab) => setState(() => _tab = tab),
                        onRetry: _save,
                        picturesArea: PicturesArea(
                          state: value,
                          enabled:
                              !_busy && _canChange(value, offline: offline),
                          canUseCamera: _picker.canUseCamera,
                          supportsDrop: _picker.supportsDrop,
                          dragging: _dragging,
                          reading: _reading,
                          rejected: _rejected,
                          onAdd: ({required camera}) =>
                              unawaited(_pick(camera: camera)),
                          onAction: _onPicture,
                        ),
                      ),
                      AsyncError(:final error) => FailureView(
                        error: error,
                        notFoundMessage: l10n.editorRecipeGone,
                        onRetry: () => ref.invalidate(provider),
                      ),
                      _ => const LoadingIndicator(),
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Offers the draft stored on an earlier visit: "Entwurf wiederherstellen"
/// pops `true`, "Verwerfen" `false`.
class _DraftDialog extends StatelessWidget {
  const _DraftDialog({required this.savedAt, required this.stale});

  /// When the draft was stored.
  final DateTime savedAt;

  /// Whether the recipe was changed on the server after that.
  final bool stale;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final format = LocaleFormat.of(context);
    final local = savedAt.toLocal();
    return AlertDialog(
      title: Text(l10n.editorDraftTitle),
      content: Text(
        [
          l10n.editorDraftBody(format.date(local), format.time(local)),
          if (stale) l10n.editorDraftStale,
        ].join('\n\n'),
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(foregroundColor: t.danger),
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.editorDraftDiscard),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.editorDraftRestore),
        ),
      ],
    );
  }
}

/// "Abbrechen", the recipe name over "Bearbeiten" (or "Neues Rezept"), and
/// "Speichern".
class _Header extends StatelessWidget {
  const _Header({
    required this.recipeName,
    required this.isNew,
    required this.saving,
    required this.canSave,
    required this.onCancel,
    required this.onSave,
  });

  final String? recipeName;
  final bool isNew;
  final bool saving;

  /// Whether there is a draft to save: not while loading.
  final bool canSave;
  final VoidCallback? onCancel;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final recipeName = this.recipeName;
    return Padding(
      padding: EdgeInsets.fromLTRB(t.space5, t.space3, t.space5, 0),
      child: Row(
        spacing: t.space2,
        children: [
          SizedBox(
            height: t.sizeTouch,
            child: TextButton(
              onPressed: onCancel,
              style: TextButton.styleFrom(
                foregroundColor: t.ink,
                textStyle: t.label,
                padding: EdgeInsets.symmetric(horizontal: t.space1),
              ),
              child: Text(l10n.editorCancel),
            ),
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: Column(
                children: [
                  if (recipeName != null)
                    Text(
                      recipeName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.caption.copyWith(
                        color: t.inkMuted,
                        fontWeight: t.label.fontWeight,
                      ),
                    ),
                  Text(
                    isNew ? l10n.editorTitleNew : l10n.editorTitleEdit,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleS.copyWith(color: t.ink),
                  ),
                ],
              ),
            ),
          ),
          if (isWideLayout(context))
            IconButton(
              // Only there for the tooltip, which shows on hover and focus.
              onPressed: () {},
              tooltip: l10n.editorShortcuts,
              icon: Icon(Icons.keyboard_outlined, color: t.inkMuted),
            ),
          if (saving)
            _SavingButton(label: l10n.editorSaving)
          else
            OfflineDisabled(
              builder: (context, enabled) => PillButton(
                label: l10n.editorSave,
                compact: true,
                onPressed: enabled && canSave ? onSave : null,
              ),
            ),
        ],
      ),
    );
  }
}

/// "Speichern" while saving: the button with a spinner in place of the
/// label, disabled.
class _SavingButton extends StatelessWidget {
  const _SavingButton({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final spinner = t.label.fontSize! + t.space1;
    return Semantics(
      label: label,
      button: true,
      enabled: false,
      child: Container(
        height: t.sizeTouch,
        padding: EdgeInsets.symmetric(horizontal: t.space5),
        decoration: ShapeDecoration(
          color: t.sage,
          shape: const StadiumBorder(),
        ),
        alignment: Alignment.center,
        child: SizedBox.square(
          dimension: spinner,
          child: CircularProgressIndicator(
            color: t.onSage,
            strokeWidth: t.space1 / 2,
          ),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({
    super.key,
    required this.recipeId,
    required this.state,
    required this.tab,
    required this.onTab,
    required this.onRetry,
    required this.picturesArea,
  });

  final int? recipeId;

  /// Shown above the Allgemein tab.
  final Widget picturesArea;
  final EditorState state;
  final EditorTab tab;
  final ValueChanged<EditorTab> onTab;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final offline = ref.watch(isOfflineProvider);
    final failure = state.failure;
    final review = DraftReview(state.draft);
    final hasProblems = state.showProblems && state.problems.isNotEmpty;
    final twoColumns = isTwoColumnEditor(context);
    // Ingredients and steps share the screen on large windows.
    final shown = twoColumns && tab == EditorTab.steps
        ? EditorTab.ingredients
        : tab;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        t.space5,
        t.space3,
        t.space5,
        // Down to the edge of the screen, the end clear of the home indicator.
        t.space6 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: twoColumns ? t.sizeWide * 2 : t.sizeWide,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Tabs(selected: shown, onSelect: onTab, merged: twoColumns),
              if (offline)
                _Notice(
                  icon: Icons.cloud_off_outlined,
                  text: l10n.offlineWriteDisabled,
                ),
              if (failure != null)
                _Notice(
                  icon: Icons.error_outline_rounded,
                  danger: true,
                  text: switch (failure) {
                    // Tandoor answers 403 for an invalid token too, but then
                    // the session ends and login takes over this screen.
                    UnauthorizedFailure() => l10n.editorForbidden,
                    _ => l10n.editorSaveFailed(
                      failureMessage(
                        context,
                        failure,
                        notFoundMessage: l10n.editorRecipeGone,
                      ),
                    ),
                  },
                  // Asking again won't change a refusal or a deleted recipe.
                  onRetry:
                      failure is UnauthorizedFailure ||
                          failure is NotFoundFailure ||
                          offline
                      ? null
                      : onRetry,
                )
              else if (state.picturesIncomplete)
                _Notice(
                  icon: Icons.error_outline_rounded,
                  danger: true,
                  text: [
                    l10n.picturesIncomplete,
                    if (state.pictureFailure case final failure?)
                      pictureFailureMessage(context, failure),
                  ].join(' '),
                  onRetry: offline ? null : onRetry,
                )
              else if (hasProblems)
                _Notice(
                  icon: Icons.error_outline_rounded,
                  danger: true,
                  text: l10n.editorProblems,
                ),
              if (review.count > 0)
                _Notice(
                  icon: Icons.warning_amber_rounded,
                  text: [
                    l10n.reviewCount(review.count),
                    if (review.noIngredients) l10n.reviewNoIngredients,
                    if (review.noInstructions) l10n.reviewNoInstructions,
                  ].join('\n'),
                  onDismiss: state.saving
                      ? null
                      : ref
                            .read(recipeEditorProvider(recipeId).notifier)
                            .finishReview,
                ),
              SizedBox(height: t.space4),
              switch (shown) {
                EditorTab.general => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: t.space4,
                  children: [
                    picturesArea,
                    GeneralTab(recipeId: recipeId),
                  ],
                ),
                EditorTab.ingredients when twoColumns => Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: t.space6,
                  children: [
                    // Each column is tabbed through on its own.
                    Expanded(
                      child: FocusTraversalGroup(
                        child: IngredientsTab(recipeId: recipeId),
                      ),
                    ),
                    Expanded(
                      child: FocusTraversalGroup(
                        child: StepsTab(recipeId: recipeId),
                      ),
                    ),
                  ],
                ),
                EditorTab.ingredients => IngredientsTab(recipeId: recipeId),
                EditorTab.steps => StepsTab(recipeId: recipeId),
              },
            ],
          ),
        ),
      ),
    );
  }
}

/// The segmented tab bar: a `surface-sunken` pill with the selected tab
/// raised on `surface`.
class _Tabs extends StatelessWidget {
  const _Tabs({
    required this.selected,
    required this.onSelect,
    required this.merged,
  });

  final EditorTab selected;

  /// Ingredients and steps are on one tab.
  final bool merged;
  final ValueChanged<EditorTab> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final labels = {
      EditorTab.general: l10n.editorTabGeneral,
      EditorTab.ingredients: merged
          ? l10n.editorTabIngredientsSteps
          : l10n.editorTabIngredients,
      if (!merged) EditorTab.steps: l10n.editorTabSteps,
    };
    return Container(
      padding: EdgeInsets.all(t.space1),
      decoration: ShapeDecoration(
        color: t.surfaceSunken,
        shape: const StadiumBorder(),
      ),
      child: Row(
        spacing: t.space1,
        children: [
          for (final MapEntry(key: tab, value: label) in labels.entries)
            Expanded(
              child: Semantics(
                selected: tab == selected,
                inMutuallyExclusiveGroup: true,
                button: true,
                child: _TabButton(
                  label: label,
                  selected: tab == selected,
                  onTap: () => onSelect(tab),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TabButton extends StatefulWidget {
  const _TabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_TabButton> createState() => _TabButtonState();
}

class _TabButtonState extends State<_TabButton> {
  var _focused = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final selected = widget.selected;
    final shape = StadiumBorder(
      side: _focused
          ? BorderSide(color: t.focus, width: t.space1 / 2)
          : selected
          ? BorderSide(color: t.line)
          : BorderSide.none,
    );
    return Material(
      color: selected ? t.surface : Colors.transparent,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: widget.onTap,
        onFocusChange: (focused) => setState(() => _focused = focused),
        child: SizedBox(
          height: t.sizeTouch,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: t.space2),
                child: Text(
                  widget.label,
                  style: t.label.copyWith(color: selected ? t.ink : t.inkMuted),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A line under the tabs: offline, or why saving failed, with a retry
/// button where trying again can help.
class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.text,
    this.danger = false,
    this.onRetry,
    this.onDismiss,
  });

  final IconData icon;
  final String text;
  final bool danger;
  final VoidCallback? onRetry;

  /// Hides it for good.
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final color = danger ? t.danger : t.inkMuted;
    final style = t.body.copyWith(color: color);
    return Padding(
      padding: EdgeInsets.only(top: t.space3),
      child: Semantics(
        liveRegion: danger,
        child: Row(
          crossAxisAlignment: onDismiss == null
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          spacing: t.space2,
          children: [
            Icon(icon, size: style.fontSize! + t.space1, color: color),
            Expanded(child: Text(text, style: style)),
            if (onRetry case final onRetry?)
              PillButton(
                label: context.l10n.retry,
                onPressed: onRetry,
                kind: PillButtonKind.secondary,
                compact: true,
              ),
            if (onDismiss case final onDismiss?)
              IconButton(
                onPressed: onDismiss,
                tooltip: context.l10n.reviewDone,
                icon: Icon(Icons.check_rounded, color: t.sage),
              ),
          ],
        ),
      ),
    );
  }
}
