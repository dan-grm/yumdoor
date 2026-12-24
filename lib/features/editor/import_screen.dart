import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/repository_providers.dart';
import '../../core/failures.dart';
import '../../design/components/buttons.dart';
import '../../design/design.dart';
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

/// Asks how to add a recipe, by hand or from JSON-LD, and opens the screen
/// for it.
Future<void> addRecipe(BuildContext context) async {
  final l10n = context.l10n;
  final location = await showOptionSheet<String>(
    context,
    title: l10n.searchNewRecipe,
    options: [
      (l10n.newRecipeCreate, newRecipeLocation),
      (l10n.newRecipeImport, importRecipeLocation),
    ],
  );
  if (location != null && context.mounted) {
    unawaited(context.push(location));
  }
}

/// Takes the JSON-LD of a recipe and opens the editor for a new recipe
/// filled in with it, in place of this screen. Nothing is saved here. A text
/// that can't be imported stays, with the reason.
class ImportScreen extends ConsumerStatefulWidget {
  const ImportScreen({super.key});

  @override
  ConsumerState<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends ConsumerState<ImportScreen> {
  final _text = TextEditingController();
  var _importing = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _leave() => context.canPop() ? context.pop() : context.go(searchPath);

  Future<void> _import() async {
    final l10n = context.l10n;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _importing = true;
      _error = null;
    });
    String? error;
    try {
      final draft = await ref.read(recipeImporterProvider).import(_text.text);
      if (!mounted || !await _mayReplaceDraft() || !mounted) return;
      ref.read(importedDraftProvider).put(draft);
      // In place of this screen, so back leads to where it was opened from.
      if (context.canPop()) {
        context.pushReplacement(newRecipeLocation);
      } else {
        context.go(newRecipeLocation);
      }
    } on JsonLdException catch (e) {
      error = switch (e.problem) {
        JsonLdProblem.invalidJson => l10n.importInvalidJson,
        JsonLdProblem.noRecipe => l10n.importNoRecipe,
      };
    } on Object catch (e) {
      if (!mounted) return;
      final failure = e is Failure ? e : ServerFailure(cause: e);
      error = l10n.importFailed(failureMessage(context, failure));
    } finally {
      if (mounted) {
        setState(() {
          _importing = false;
          _error = error;
        });
      }
    }
  }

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

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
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
                              l10n.importTitle,
                              style: t.titleL.copyWith(color: t.ink),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      l10n.importIntro,
                      style: t.body.copyWith(color: t.inkMuted),
                    ),
                    EditorField(
                      label: l10n.importFieldLabel,
                      controller: _text,
                      hint: l10n.importFieldHint,
                      multiline: true,
                      textCapitalization: TextCapitalization.none,
                      enabled: !_importing,
                      onChanged: (_) => setState(() => _error = null),
                    ),
                    if (_error case final error?)
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          error,
                          style: t.body.copyWith(color: t.danger),
                        ),
                      ),
                    OfflineDisabled(
                      builder: (context, enabled) => PillButton(
                        label: _importing ? l10n.importing : l10n.importAction,
                        onPressed:
                            enabled &&
                                !_importing &&
                                _text.text.trim().isNotEmpty
                            ? _import
                            : null,
                      ),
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
