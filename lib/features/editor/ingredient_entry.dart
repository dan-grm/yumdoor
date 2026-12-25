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
  /// gives the line up ("Fertig" tries once more before).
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

  /// The text in the field that was tried and couldn't be added, until it is
  /// changed or tried again.
  String? _rejected;

  /// Lines that couldn't be added while the next one was typed, with the
  /// reason. They stay listed until they are added or discarded.
  final _failed = <({String line, String reason})>[];

  /// The lines being added, one after the other: completes with whether all
  /// of them were. `null` if there are none.
  Future<bool>? _adding;

  late final void Function() _removePendingLine;

  var _closing = false;

  bool get _hasText => _controller.text.trim().isNotEmpty;

  /// Whether every line was added, or tried with an error to show for it.
  bool get _canPop =>
      _adding == null && (!_hasText || _controller.text == _rejected);

  @override
  void initState() {
    super.initState();
    _removePendingLine = ref
        .read(recipeEditorProvider(widget.recipeId).notifier)
        .addPendingLine(
          _finish,
          hasText: () => _hasText || _adding != null || _failed.isNotEmpty,
        );
  }

  @override
  void dispose() {
    // Lines still being added go on (another tab was opened), and saving
    // still waits for them.
    if (_adding case final adding?) {
      unawaited(adding.whenComplete(_removePendingLine));
    } else {
      _removePendingLine();
    }
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Adds what is typed (or still being added, or failed before), before the
  /// recipe is saved or the sheet closes. Returns `false` if it can't be
  /// added; this entry then says why.
  Future<bool> _finish() {
    if (!mounted) return _adding ?? Future.value(true);
    final failed = [..._failed];
    if (failed.isNotEmpty) setState(_failed.clear);
    for (final (:line, reason: _) in failed) {
      _enqueue(line);
    }
    return _hasText ? _submit() : _adding ?? Future.value(true);
  }

  /// Adds the last line and closes the route this is in. If that fails, the
  /// route stays open, unless it had failed before.
  Future<void> close() async {
    // A second tap would close the page below, too.
    if (_closing) return;
    _closing = true;
    final givenUp = _canPop && (_hasText || _failed.isNotEmpty);
    final added = await _finish();
    if (mounted && (added || (givenUp && _canPop))) {
      Navigator.of(context).pop();
    } else {
      _closing = false;
    }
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
      _rejected = line;
      _say(context.l10n.ingredientEntryNoFood, isError: true);
      return Future.value(false);
    }
    _controller.clear();
    return _enqueue(line);
  }

  /// Adds [line] once the lines before it are.
  Future<bool> _enqueue(String line) {
    final before = _adding;
    // For when this is gone before the line is added.
    final add = _add(line);
    late final Future<bool> adding;
    adding = _addAfter(before, add).whenComplete(() {
      if (!identical(_adding, adding)) return;
      _adding = null;
      if (mounted) setState(() {});
    });
    setState(() {
      _adding = adding;
      _message = null;
      _messageIsError = false;
      _rejected = null;
    });
    return adding;
  }

  Future<bool> _addAfter(
    Future<bool>? before,
    Future<bool> Function() add,
  ) async {
    final all = before == null || await before;
    return await add() && all;
  }

  Future<bool> Function() _add(String line) {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final editor = ref.read(recipeEditorProvider(widget.recipeId).notifier);
    void failed(Failure failure) {
      if (!mounted) {
        if (messenger == null || !messenger.mounted) return;
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              l10n.ingredientEntryLineFailed(
                line.trim(),
                failureMessage(messenger.context, failure),
              ),
            ),
          ),
        );
        return;
      }
      final reason = failureMessage(context, failure);
      if (_restore(line)) {
        _say(l10n.ingredientEntryFailed(reason), isError: true);
      } else {
        setState(() => _failed.add((line: line, reason: reason)));
      }
    }

    return () async {
      try {
        final added = await editor.addLine(line, step: widget.step);
        if (added == null) {
          // The recipe is being saved, or the editor is gone.
          if (mounted) failed(const ServerFailure());
          return false;
        }
        if (mounted) {
          _say(
            added.food == null && added.note == line.trim()
                ? l10n.ingredientEntryUnparsed(line.trim())
                : l10n.ingredientEntryAdded(ingredientName(context, added)),
          );
        }
        return true;
      } on Object catch (error) {
        failed(error is Failure ? error : ServerFailure(cause: error));
        return false;
      }
    };
  }

  /// Puts [line] back into the field, unless the next one is there already.
  bool _restore(String line) {
    if (_hasText) return false;
    _controller.value = TextEditingValue(
      text: line,
      selection: TextSelection.collapsed(offset: line.length),
    );
    _rejected = line;
    return true;
  }

  /// Tries the failed line at [index] again.
  void _retry(int index) {
    late final String line;
    setState(() => line = _failed.removeAt(index).line);
    unawaited(_enqueue(line));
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
                          _rejected = null;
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
            for (final (index, (:line, :reason)) in _failed.indexed)
              Padding(
                padding: EdgeInsets.only(top: t.space2),
                child: Row(
                  spacing: t.space1,
                  children: [
                    Expanded(
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          l10n.ingredientEntryLineFailed(line.trim(), reason),
                          style: t.caption.copyWith(
                            color: t.danger,
                            fontWeight: t.label.fontWeight,
                          ),
                        ),
                      ),
                    ),
                    RoundIconButton(
                      icon: Icons.refresh_rounded,
                      label: l10n.ingredientEntryRetry(line.trim()),
                      onPressed: enabled ? () => _retry(index) : null,
                    ),
                    RoundIconButton(
                      icon: Icons.close_rounded,
                      label: l10n.ingredientEntryDiscard(line.trim()),
                      onPressed: () => setState(() => _failed.removeAt(index)),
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
        canPop: _canPop,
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
