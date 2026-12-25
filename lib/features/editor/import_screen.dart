import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/repository_providers.dart';
import '../../core/cancellation.dart';
import '../../core/failures.dart';
import '../../design/components/buttons.dart';
import '../../design/design.dart';
import '../../domain/repositories/recipe_page_reader.dart';
import '../../domain/services/import_url.dart';
import '../../domain/services/recipe_json_ld.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/offline_disabled.dart';
import '../common/up_scope.dart';
import '../search/option_sheet.dart';
import '../search/search_location.dart';
import 'editor_controller.dart';
import 'editor_field.dart';
import 'editor_screen.dart';

/// Where [ImportScreen] is.
const importRecipeLocation = '/recipe/import';

/// Where [ImportScreen.url] is.
const importUrlLocation = '/recipe/import-url';

/// The "+" that adds a recipe ([addRecipe]), on the start and search screens;
/// disabled offline.
class AddRecipeButton extends StatelessWidget {
  const AddRecipeButton({super.key});

  @override
  Widget build(BuildContext context) => OfflineDisabled(
    builder: (context, enabled) => RoundIconButton(
      icon: Icons.add_rounded,
      label: context.l10n.addRecipe,
      onPressed: enabled ? () => unawaited(addRecipe(context)) : null,
    ),
  );
}

/// Asks how to add a recipe, by hand, from a web page or from JSON-LD, and
/// opens the screen for it.
Future<void> addRecipe(BuildContext context) async {
  final l10n = context.l10n;
  final location = await showOptionSheet<String>(
    context,
    title: l10n.addRecipe,
    options: [
      (l10n.newRecipeCreate, newRecipeLocation),
      (l10n.newRecipeImportUrl, importUrlLocation),
      (l10n.newRecipeImport, importRecipeLocation),
    ],
  );
  if (location != null && context.mounted) {
    unawaited(context.push(location));
  }
}

/// Takes the JSON-LD of a recipe, or with [ImportScreen.url] the address of
/// a web page with one, and opens the editor for a new recipe
/// filled in with it, in place of this screen. Nothing is saved here. A text
/// that can't be imported stays, with the reason.
class ImportScreen extends ConsumerStatefulWidget {
  const ImportScreen({super.key}) : fromUrl = false;

  const ImportScreen.url({super.key}) : fromUrl = true;

  final bool fromUrl;

  @override
  ConsumerState<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends ConsumerState<ImportScreen> {
  final _text = TextEditingController();
  var _importing = false;

  /// Whether the recipe has been read and only questions about it may be
  /// left.
  var _asking = false;
  String? _error;

  /// What is wrong with the address itself, shown at the field.
  String? _fieldError;

  /// The import under way; another one, or none, once it is cancelled.
  CancelSignal? _running;

  @override
  void dispose() {
    _running?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _leave() => context.canPop() ? context.pop() : context.go(searchPath);

  void _cancel() {
    _running?.cancel();
    setState(() {
      _running = null;
      _importing = false;
    });
  }

  Future<void> _import() async {
    if (_importing) return;
    final l10n = context.l10n;
    Uri? url;
    if (widget.fromUrl) {
      final parsed = parseImportUrl(_text.text);
      if (parsed.problem case final problem?) {
        setState(() {
          _error = null;
          _fieldError = switch (problem) {
            ImportUrlProblem.invalid => l10n.importUrlInvalid,
            ImportUrlProblem.unsupported => l10n.importUrlUnsupported,
          };
        });
        return;
      }
      url = parsed.url;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    final running = _running = CancelSignal();
    setState(() {
      _importing = true;
      _asking = false;
      _error = null;
      _fieldError = null;
    });
    String? error;
    try {
      final importer = ref.read(recipeImporterProvider);
      final imported = url == null
          ? await importer.fromJsonLd(_text.text)
          : await importer.fromPage(url, cancel: running);
      if (running.isCancelled || !mounted) return;
      setState(() => _asking = true);
      if (imported.duplicate case final duplicate?) {
        final open = await _askAboutDuplicate(duplicate.name);
        if (open == null || !mounted) return;
        if (open) {
          _replaceWith('/recipe/${duplicate.id}');
          return;
        }
      }
      if (!await _mayReplaceDraft() || !mounted) return;
      ref.read(importedDraftProvider).put(imported.draft);
      _replaceWith(newRecipeLocation);
    } on JsonLdException catch (e) {
      error = switch (e.problem) {
        JsonLdProblem.invalidJson => l10n.importInvalidJson,
        JsonLdProblem.noRecipe => l10n.importNoRecipe,
      };
    } on RecipePageException catch (e) {
      error = switch (e.problem) {
        RecipePageProblem.unreachable => l10n.importUrlUnreachable,
        RecipePageProblem.noRecipe => l10n.importUrlNoRecipe,
        RecipePageProblem.serverError => l10n.importUrlServerError,
      };
    } on Object catch (e) {
      if (!mounted) return;
      final failure = e is Failure ? e : ServerFailure(cause: e);
      error = l10n.importFailed(failureMessage(context, failure));
    } finally {
      // Not over what a new try after cancelling shows.
      if (mounted && identical(_running, running)) {
        setState(() {
          _importing = false;
          _error = error;
        });
      }
    }
  }

  /// Opens [location] in place of this screen, so back leads to where it was
  /// opened from.
  void _replaceWith(String location) {
    if (context.canPop()) {
      context.pushReplacement(location);
    } else {
      context.go(location);
    }
  }

  /// Whether to open the recipe [name] the space already has (`true`) or to
  /// import anyway (`false`); `null` for neither.
  Future<bool?> _askAboutDuplicate(String name) => showDialog<bool>(
    context: context,
    builder: (context) {
      final l10n = context.l10n;
      return AlertDialog(
        title: Text(l10n.importDuplicateTitle),
        content: Text(l10n.importDuplicateBody(name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.importDuplicateAnyway),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.importDuplicateOpen),
          ),
        ],
      );
    },
  );

  /// There is one draft for a new recipe. If one from an earlier visit is
  /// still there, asks whether the import may replace it.
  Future<bool> _mayReplaceDraft() async {
    try {
      if (await ref.read(draftStoreProvider).load(null) == null) return true;
    } on Object {
      // It couldn't be offered in the editor either.
      return true;
    }
    if (!mounted) return false;
    final replace = await showDialog<bool>(
      context: context,
      builder: (context) {
        final l10n = context.l10n;
        return AlertDialog(
          title: Text(l10n.importReplaceTitle),
          content: Text(l10n.importReplaceBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.editorCancel),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: context.tokens.danger,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.importReplace),
            ),
          ],
        );
      },
    );
    return replace ?? false;
  }

  void _changed(String _) => setState(() {
    _error = null;
    _fieldError = null;
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final fromUrl = widget.fromUrl;
    final canImport = !_importing && _text.text.trim().isNotEmpty;
    return UpScope(
      onUp: _leave,
      child: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              t.space5,
              t.space3,
              t.space5,
              t.space6,
            ),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: t.sizeWide),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: t.space4,
                  children: [
                    Row(
                      spacing: t.space3,
                      children: [
                        RoundIconButton(
                          icon: Icons.arrow_back_rounded,
                          label: l10n.back,
                          onPressed: _leave,
                        ),
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              fromUrl ? l10n.importUrlTitle : l10n.importTitle,
                              style: t.titleL.copyWith(color: t.ink),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      fromUrl ? l10n.importUrlIntro : l10n.importIntro,
                      style: t.body.copyWith(color: t.inkMuted),
                    ),
                    if (fromUrl)
                      EditorField(
                        label: l10n.importUrlLabel,
                        controller: _text,
                        hint: l10n.importUrlHint,
                        error: _fieldError,
                        keyboardType: TextInputType.url,
                        textCapitalization: TextCapitalization.none,
                        enabled: !_importing,
                        onChanged: _changed,
                        onSubmitted: (_) {
                          if (canImport) unawaited(_import());
                        },
                        suffixIcon: _text.text.isEmpty || _importing
                            ? null
                            : IconButton(
                                tooltip: l10n.importUrlClear,
                                icon: Icon(
                                  Icons.close_rounded,
                                  color: t.inkMuted,
                                ),
                                onPressed: () {
                                  _text.clear();
                                  _changed('');
                                },
                              ),
                      )
                    else
                      EditorField(
                        label: l10n.importFieldLabel,
                        controller: _text,
                        hint: l10n.importFieldHint,
                        multiline: true,
                        textCapitalization: TextCapitalization.none,
                        enabled: !_importing,
                        onChanged: _changed,
                      ),
                    if (_error case final error?)
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          error,
                          style: t.body.copyWith(color: t.danger),
                        ),
                      ),
                    if (fromUrl && _importing && !_asking)
                      Semantics(
                        liveRegion: true,
                        child: Row(
                          spacing: t.space3,
                          children: [
                            SizedBox.square(
                              dimension: t.space5,
                              child: const CircularProgressIndicator(),
                            ),
                            Expanded(
                              child: Text(
                                l10n.importUrlLoading,
                                style: t.body.copyWith(color: t.inkMuted),
                              ),
                            ),
                          ],
                        ),
                      ),
                    OfflineDisabled(
                      builder: (context, enabled) => PillButton(
                        label: _importing
                            ? l10n.importing
                            : fromUrl && _error != null
                            ? l10n.retry
                            : l10n.importAction,
                        onPressed: enabled && canImport ? _import : null,
                      ),
                    ),
                    if (fromUrl && _importing && !_asking)
                      PillButton(
                        label: l10n.editorCancel,
                        kind: PillButtonKind.secondary,
                        onPressed: _cancel,
                      )
                    else if (fromUrl && _error != null)
                      PillButton(
                        label: l10n.newRecipeImport,
                        kind: PillButtonKind.secondary,
                        onPressed: () => _replaceWith(importRecipeLocation),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
