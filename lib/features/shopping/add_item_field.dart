import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/repository_providers.dart';
import '../../design/components/buttons.dart';
import '../../design/components/long_press_ink_well.dart';
import '../../design/design.dart';
import '../../domain/models/food.dart';
import '../../domain/services/food_note.dart';
import '../../l10n/l10n.dart';
import '../common/single_touch.dart';

/// How many food suggestions show under the field.
const _maxSuggestions = 4;

/// The amount (and unit) part at the start of a line, such as "2 " or
/// "1,5 ", which isn't part of the food's name.
final _leadingAmount = RegExp(r'^[\d.,/½¼¾⅓⅔\s-]+');

/// The "Artikel hinzufügen" field at the top of the shopping list: a line
/// such as "2 Zitronen", added with [onAdd] on Enter or with the button at
/// its end, and food suggestions for what is typed after the amount. Picking a
/// suggestion adds the line at once, keeping amount and unit. The field keeps
/// focus, so the keyboard stays open for the next item.
///
/// The button is always there; while the field is empty it is subdued and
/// focuses the field.
///
/// A long press on a suggestion calls [onEdit] with it instead, to change it
/// before it is added; the field is emptied once it is.
///
/// The field is emptied at once; [onAdd] answers whether the line was added,
/// if not it goes back into the field.
/// With [enabled] false (offline) the field is read-only and a tap on it
/// calls [onDisabledTap].
class AddItemField extends ConsumerStatefulWidget {
  const AddItemField({
    super.key,
    required this.onAdd,
    required this.onEdit,
    required this.enabled,
    required this.onDisabledTap,
  });

  final Future<bool> Function(String line) onAdd;

  /// Gets the food, what was typed before it ("200 g ") and the note typed
  /// after it, and answers whether it was added.
  final Future<bool> Function(Food food, String before, String note) onEdit;
  final bool enabled;
  final VoidCallback onDisabledTap;

  @override
  ConsumerState<AddItemField> createState() => _AddItemFieldState();
}

class _AddItemFieldState extends ConsumerState<AddItemField> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  /// Several fingers on the suggestions add nothing.
  final _touch = SingleTouch();
  List<Food> _suggestions = const [];
  var _queries = 0;

  /// Completes when the lines submitted so far are added (or failed).
  Future<void> _adding = Future.value();

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    _touch.dispose();
    super.dispose();
  }

  /// What to look foods up by: the text after the amount. If that finds
  /// nothing, the name before a note, then its last word (a unit may stand in
  /// between).
  String _query(String text) =>
      text.replaceFirst(_leadingAmount, '').trimLeft();

  Future<void> _changed(String text) async {
    final query = _query(text);
    final id = ++_queries;
    if (query.trim().isEmpty) {
      setState(() => _suggestions = const []);
      return;
    }
    final foods = ref.read(foodRepositoryProvider);
    try {
      var found = await foods.autocomplete(query, limit: _maxSuggestions);
      final (:name, note: _) = splitFoodNote(query);
      if (found.isEmpty && name != query) {
        found = await foods.autocomplete(name, limit: _maxSuggestions);
      }
      final words = name.split(RegExp(r'\s+'));
      if (found.isEmpty && words.length > 1) {
        found = await foods.autocomplete(words.last, limit: _maxSuggestions);
      }
      if (!mounted || id != _queries) return;
      found = await ref.read(shoppingItemsProvider).withoutNotes(found);
      if (!mounted || id != _queries) return;
      setState(() => _suggestions = found);
    } on Object {
      // Suggestions are a convenience; adding still works without them.
      if (mounted && id == _queries) setState(() => _suggestions = const []);
    }
  }

  /// What was typed before and after the part of the line that [food]
  /// replaces: all after the amount, or the last word. After it comes a note
  /// (", groß").
  ({String before, String note}) _around(Food food) {
    final text = _controller.text.trimRight();
    final query = _query(text);
    bool startsWith(String typed) =>
        food.name.toLowerCase().startsWith(typed.toLowerCase());
    final name = startsWith(query) ? query : splitFoodNote(query).name;
    final typed = startsWith(name) ? name : name.split(RegExp(r'\s+')).last;
    final before = text.length - query.length + name.length - typed.length;
    var note = query.substring(name.length);
    // What was typed of a name with a comma ("200 g Kreuzkümmel, gem").
    if (startsWith('$typed$note')) note = '';
    return (before: text.substring(0, before), note: note);
  }

  /// Puts [food] in place of what was typed of it and adds the line at once,
  /// keeping the keyboard open.
  void _pick(Food food) {
    if (_touch.isAmbiguous) return;
    final (:before, :note) = _around(food);
    unawaited(_submit('$before${food.name}$note'));
  }

  Future<void> _edit(Food food) async {
    if (_touch.isAmbiguous) return;
    final typed = _controller.text;
    final (:before, :note) = _around(food);
    final added = await widget.onEdit(
      food,
      before,
      note.replaceFirst(RegExp(r'^[\s,]+'), ''),
    );
    if (!added || !mounted || _controller.text != typed) return;
    ++_queries;
    _controller.clear();
    setState(() => _suggestions = const []);
  }

  void _pressed() {
    if (!widget.enabled) {
      widget.onDisabledTap();
      return;
    }
    unawaited(_submit(_controller.text));
  }

  /// Takes [text] out of the field and adds it once the lines before it are
  /// added, so the next one can be typed meanwhile.
  Future<void> _submit(String text) async {
    if (!widget.enabled) return;
    // At once, not after adding: iOS opens the keyboard only within a tap.
    _focus.requestFocus();
    final line = text.trim();
    if (line.isEmpty) return;
    ++_queries;
    _controller.clear();
    setState(() => _suggestions = const []);
    final before = _adding;
    final done = Completer<void>();
    _adding = done.future;
    var added = false;
    try {
      await before;
      // Closed meanwhile (another login): not for the list shown now.
      if (!mounted) return;
      added = await widget.onAdd(line);
    } finally {
      done.complete();
    }
    // Back into the field to correct or try again, unless the next one is
    // already there; the message names the line, too.
    if (!added && mounted && _controller.text.isEmpty) {
      _controller.value = TextEditingValue(
        text: line,
        selection: TextSelection.collapsed(offset: line.length),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(t.radiusFull),
      borderSide: BorderSide(color: color, width: 2),
    );
    // The same gap around the button on all sides.
    final buttonGap = (t.sizeButton - t.sizeTouch) / 2;
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            label: l10n.shoppingAddLabel,
            textField: true,
            child: TextField(
              controller: _controller,
              focusNode: _focus,
              readOnly: !widget.enabled,
              onTap: widget.enabled ? null : widget.onDisabledTap,
              onChanged: (text) => unawaited(_changed(text)),
              // Without this, "done" would close the keyboard.
              onEditingComplete: () {},
              onSubmitted: (text) => unawaited(_submit(text)),
              textInputAction: TextInputAction.done,
              style: t.bodyL.copyWith(
                color: widget.enabled ? t.ink : t.inkMuted,
              ),
              cursorColor: t.sage,
              decoration: InputDecoration(
                hintText: l10n.shoppingAddHint,
                hintStyle: t.bodyL.copyWith(color: t.inkMuted),
                filled: true,
                fillColor: t.surface,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: t.space4,
                  vertical: t.space3,
                ),
                constraints: BoxConstraints(minHeight: t.sizeButton),
                suffixIcon: Padding(
                  padding: EdgeInsets.symmetric(horizontal: buttonGap),
                  child: Center(
                    widthFactor: 1,
                    child: ValueListenableBuilder(
                      valueListenable: _controller,
                      builder: (context, value, _) => PillButton(
                        label: l10n.shoppingAddButton,
                        compact: true,
                        kind: widget.enabled && value.text.trim().isNotEmpty
                            ? PillButtonKind.accent
                            : PillButtonKind.subdued,
                        onPressed: _pressed,
                      ),
                    ),
                  ),
                ),
                suffixIconConstraints: BoxConstraints(
                  minHeight: t.sizeButton,
                  maxWidth: constraints.maxWidth / 2,
                ),
                enabledBorder: border(t.controlBorder),
                focusedBorder: border(t.sage),
              ),
            ),
          ),
          for (final food in _suggestions)
            LongPressInkWell(
              onTap: () => _pick(food),
              onLongPress: () => unawaited(_edit(food)),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: t.sizeTouch),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: t.space4),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      food.name,
                      style: t.body.copyWith(color: t.ink),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
