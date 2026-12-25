import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/failures.dart';
import '../../design/components/buttons.dart';
import '../../design/design.dart';
import '../../domain/models/recipe_draft.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/offline_disabled.dart';
import 'editor_controller.dart';
import 'editor_field.dart';
import 'editor_sheet.dart';
import 'ingredient_sheets.dart';

/// A line that is only an amount: Tandoor would create a food called "200".
final _onlyAmount = RegExp(r'^[\s\d.,/½¼¾⅓⅔⅛-]*[\d½¼¾⅓⅔⅛][\s\d.,/½¼¾⅓⅔⅛-]*$');

/// The name an ingredient row shows: its food, or for a line without food
/// its note.
String ingredientName(BuildContext context, IngredientDraft ingredient) =>
    switch (ingredient.food?.name) {
      final name? => name,
      null when ingredient.note.trim().isNotEmpty => ingredient.note.trim(),
      null => context.l10n.ingredientUnnamed,
    };

/// Fast ingredient entry: a line like "200 g Karotten, geschält" is parsed
/// on Enter (or the add button) with Tandoor's ingredient parser and added
/// to the recipe draft of [recipeId], to the step at [step] or, if `null`,
/// to the last step.
///
/// Parsing creates unknown foods and units on the server, so it is a write:
/// disabled offline. The field keeps the focus and the keyboard after a line
/// is added, for the next one.
class IngredientEntry extends ConsumerStatefulWidget {
  const IngredientEntry({
    super.key,
    required this.recipeId,
    this.step,
    this.autofocus = false,
    this.addOnClose = false,
  });

  final int? recipeId;
  final int? step;
  final bool autofocus;

  /// Closing the route this is in (a sheet) adds a line still typed here
  /// first, and keeps the route open if that fails. Closing it again then
  /// gives the line up.
  final bool addOnClose;

  @override
  ConsumerState<IngredientEntry> createState() => _IngredientEntryState();
}

class _IngredientEntryState extends ConsumerState<IngredientEntry> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  /// What happened to the last line: added, not recognized, or failed.
  String? _message;
  var _messageIsError = false;

  /// The lines being added, one after the other: completes with whether all
  /// of them were. `null` if there are none.
  Future<bool>? _adding;

  late final void Function() _removePendingLine;

  bool get _hasText => _controller.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _removePendingLine = ref
        .read(recipeEditorProvider(widget.recipeId).notifier)
        .addPendingLine(_finish, hasText: () => _hasText || _adding != null);
  }

  @override
  void dispose() {
    _removePendingLine();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Adds what is typed (or still being added), before the recipe is saved
  /// or the sheet closes. Returns `false` if it can't be added; this entry
  /// then says why.
  Future<bool> _finish() =>
      _hasText ? _submit() : _adding ?? Future.value(true);

  /// Adds the last line and closes the route this is in.
  Future<void> close() async {
    if (await _finish() && mounted) Navigator.of(context).pop();
  }

  void _pressed() {
    // At once, not after adding: iOS opens the keyboard only within a tap.
    _focus.requestFocus();
    unawaited(_submit());
  }

  /// Takes the typed line out of the field and adds it once the lines before
  /// it are, so the next one can be typed meanwhile. The field stays as it
  /// is: disabling it would close the keyboard. Completes with whether all
  /// lines were added.
  Future<bool> _submit() {
    final line = _controller.text;
    if (!_hasText) return _adding ?? Future.value(true);
    if (_onlyAmount.hasMatch(line)) {
      _say(context.l10n.ingredientEntryNoFood, isError: true);
      return Future.value(false);
    }
    _controller.clear();
    final before = _adding;
    late final Future<bool> adding;
    adding = _addAfter(before, line).whenComplete(() {
      if (!identical(_adding, adding)) return;
      _adding = null;
      if (mounted) setState(() {});
    });
    setState(() {
      _adding = adding;
      _message = null;
    });
    return adding;
  }

  Future<bool> _addAfter(Future<bool>? before, String line) async {
    final all = before == null || await before;
    return mounted && await _add(line) && all;
  }

  Future<bool> _add(String line) async {
    final l10n = context.l10n;
    try {
      final added = await ref
          .read(recipeEditorProvider(widget.recipeId).notifier)
          .addLine(line, step: widget.step);
      if (!mounted) return true;
      if (added == null) {
        // The recipe is being saved.
        _restore(line);
        return false;
      }
      _say(
        added.food == null && added.note == line.trim()
            ? l10n.ingredientEntryUnparsed(line.trim())
            : l10n.ingredientEntryAdded(ingredientName(context, added)),
      );
      return true;
    } on Object catch (error) {
      if (!mounted) return false;
      final failure = error is Failure ? error : ServerFailure(cause: error);
      final reason = failureMessage(context, failure);
      _say(
        _restore(line)
            ? l10n.ingredientEntryFailed(reason)
            : l10n.ingredientEntryLineFailed(line.trim(), reason),
        isError: true,
      );
      return false;
    }
  }

  /// Puts [line] back into the field, unless the next one is there already.
  bool _restore(String line) {
    if (_hasText) return false;
    _controller.value = TextEditingValue(
      text: line,
      selection: TextSelection.collapsed(offset: line.length),
    );
    return true;
  }

  void _say(String? message, {bool isError = false}) => setState(() {
    _message = message;
    _messageIsError = isError;
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final saving =
        ref.watch(
          recipeEditorProvider(widget.recipeId)
              .select((state) => state.value?.saving),
        ) ??
        true;
    final message = _message;

    final entry = OfflineDisabled(
      builder: (context, online) {
        final enabled = online && !saving;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The button, too: a tap outside would close the keyboard.
            TextFieldTapRegion(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: t.space2,
                children: [
                  Expanded(
                    child: Semantics(
                      label: l10n.ingredientEntryLabel,
                      textField: true,
                      child: TextField(
                        controller: _controller,
                        focusNode: _focus,
                        autofocus: widget.autofocus,
                        enabled: enabled,
                        textInputAction: TextInputAction.done,
                        inputFormatters: [
                          CodePointLimitFormatter(ingredientNoteMaxLength),
                        ],
                        onChanged: (_) {
                          // Changed, it can be added again.
                          if (_messageIsError) _say(null);
                        },
                        onSubmitted: (_) => _pressed(),
                        // Keeps the focus in the field for the next line.
                        onEditingComplete: () {},
                        style: t.bodyL.copyWith(color: t.ink),
                        cursorColor: t.sage,
                        decoration: editorInputDecoration(
                          context,
                          hint: l10n.ingredientEntryHint,
                          suffixIcon: _adding == null
                              ? null
                              : Padding(
                                  padding: EdgeInsets.all(t.space3),
                                  child: CircularProgressIndicator(
                                    color: t.sage,
                                    strokeWidth: t.space1 / 2,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                  RoundIconButton(
                    icon: Icons.add_rounded,
                    label: l10n.ingredientEntryAdd,
                    onPressed: enabled ? _pressed : null,
                  ),
                ],
              ),
            ),
            if (message != null)
              Padding(
                padding: EdgeInsets.only(top: t.space2),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    message,
                    style: t.caption.copyWith(
                      color: _messageIsError ? t.danger : t.inkMuted,
                      fontWeight: t.label.fontWeight,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
    if (!widget.addOnClose) return entry;
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, child) => PopScope(
        canPop: (!_hasText && _adding == null) || _messageIsError,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(close());
        },
        child: child!,
      ),
      child: entry,
    );
  }
}

/// A sheet with an [IngredientEntry] for the step at [step] of the recipe
/// draft of [recipeId], for the Schritte tab's "+ Zutat". Stays open for
/// more lines until "Fertig", which adds a line still in the field, too.
Future<void> showIngredientEntrySheet(
  BuildContext context, {
  required int? recipeId,
  required int step,
}) {
  final entry = GlobalKey<_IngredientEntryState>();
  return showEditorSheet<void>(
    context,
    (context) => EditorSheetFrame(
      title: context.l10n.ingredientEntryLabel,
      children: [
        IngredientEntry(
          key: entry,
          recipeId: recipeId,
          step: step,
          autofocus: true,
          addOnClose: true,
        ),
        PillButton(
          label: context.l10n.ingredientEntryDone,
          kind: PillButtonKind.secondary,
          onPressed: () => entry.currentState?.close(),
        ),
      ],
    ),
    // So that dragging it down asks the entry, too.
    guarded: true,
  );
}
