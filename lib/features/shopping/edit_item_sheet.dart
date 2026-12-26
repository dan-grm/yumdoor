import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/offline.dart';
import '../../design/components/buttons.dart';
import '../../design/design.dart';
import '../../domain/models/food.dart';
import '../../domain/models/shopping.dart';
import '../../domain/models/unit.dart';
import '../../domain/services/amount_input.dart';
import '../../domain/services/food_note.dart';
import '../../domain/services/shopping_list_groups.dart';
import '../../l10n/formatting.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../editor/editor_field.dart';
import '../editor/editor_sheet.dart';
import '../editor/ingredient_sheets.dart';
import '../editor/picker_sheet.dart';
import '../search/option_sheet.dart';
import 'category_dialog.dart';
import 'shopping_providers.dart';

/// Values of the category picker that aren't the id of a category.
const _noCategory = -1;
const _newCategory = -2;

/// Lets the user change food, amount, unit, note and category of the open
/// [row] and saves them; [name] is how the list shows it. Returns how that
/// ended, or `null` if the sheet was closed without saving. A failure is
/// shown in the sheet, which stays open.
Future<ShoppingItemOutcome?> showEditItemSheet(
  BuildContext context,
  ShoppingListRow row, {
  required String name,
}) => showEditorSheet(
  context,
  guarded: true,
  (context) => _EditItemSheet(row: row, name: name),
);

class _EditItemSheet extends ConsumerStatefulWidget {
  const _EditItemSheet({required this.row, required this.name});

  final ShoppingListRow row;
  final String name;

  @override
  ConsumerState<_EditItemSheet> createState() => _EditItemSheetState();
}

class _EditItemSheetState extends ConsumerState<_EditItemSheet> {
  /// The name and note as the list shows them.
  late final _initial = shownItem(widget.row.food.name, widget.row.note);

  late String _name = _initial.name;

  /// The food picked, if it is one Tandoor has.
  Food? _food;

  /// The note that came with the picked food, and the one it replaced.
  ({String note, String replaced})? _pickedNote;
  final _amount = TextEditingController();
  late final _note = TextEditingController(text: _initial.note);
  late Unit? _unit = widget.row.unit;
  late SupermarketCategory? _category = widget.row.food.category;

  /// The name of a category that is created on saving, instead of [_category].
  String? _newCategoryName;

  /// Whether the user chose the category, rather than it being the food's.
  var _categoryChosen = false;

  /// The amount as first shown; `null` until it is.
  String? _shownAmount;
  var _amountInvalid = false;
  var _saving = false;

  /// Why saving didn't work.
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Formatted in the locale, which is only known here.
    if (_shownAmount == null) {
      final amount = widget.row.amount;
      _amount.text = _shownAmount = amount > 0
          ? LocaleFormat.of(context).amountInput(amount)
          : '';
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  bool get _foodChanged =>
      _name != _initial.name || _note.text.trim() != _initial.note;
  bool get _amountChanged => _amount.text.trim() != _shownAmount;
  bool get _unitChanged => _unit?.id != widget.row.unit?.id;
  bool get _dirty =>
      _foodChanged || _amountChanged || _unitChanged || _categoryChosen;

  /// The item as it would be typed into "Artikel hinzufügen".
  String get _fullName => joinFoodNote(_name, _note.text);

  bool get _nameTooLong => _name.runes.length > nameLength;

  /// Whether the note is too long for Tandoor; one in the name of the food
  /// itself ("Kreuzkümmel, gemahlen") isn't stored as a note.
  bool get _noteTooLong =>
      _note.text.trim().runes.length > maxItemNoteLength &&
      _foodChanged &&
      _fullName != _food?.name;

  void _changed([VoidCallback? change]) => setState(() {
    change?.call();
    _error = null;
  });

  Future<void> _pickFood() async {
    final picked = await showItemFoodPicker(context, name: _name);
    if (picked == null || !mounted) return;
    final (:name, :note) = splitFoodNote(picked.name);
    _changed(() {
      _name = name;
      _food = picked.food;
      // The note of a food picked before goes with it, unless it was edited.
      if (_pickedNote case final before? when _note.text == before.note) {
        _note.text = before.replaced;
      }
      _pickedNote = null;
      // The food has its own; without one, the item's is kept.
      if (note.isNotEmpty) {
        _pickedNote = (note: note, replaced: _note.text);
        _note.text = note;
      }
      if (picked.food case final food? when !_categoryChosen) {
        _category = food.category;
      }
    });
  }

  Future<void> _pickUnit() async {
    final unit = await showUnitPicker(context, allowCreate: false);
    if (unit != null && mounted) _changed(() => _unit = unit);
  }

  Future<void> _pickCategory() async {
    final l10n = context.l10n;
    // As loaded for the sheet, to find the one picked.
    var categories = const <SupermarketCategory>[];
    final current = _newCategoryName != null
        ? _newCategory
        : _category?.id ?? _noCategory;
    final picked = await showLoadingOptionSheet<int>(
      context,
      title: l10n.shoppingCategoryTitle(_name),
      hint: l10n.shoppingCategoryHint,
      options: (ref) =>
          ref.watch(shoppingCategoriesProvider).whenData((loaded) {
            categories = loaded;
            return [
              (l10n.shoppingCategoryNone, _noCategory),
              for (final category in loaded) (category.name, category.id),
              (l10n.shoppingCategoryNew, _newCategory),
            ];
          }),
      retry: (ref) => ref.invalidate(shoppingCategoriesProvider),
      selected: current,
    );
    if (picked == null || !mounted) return;
    if (picked == _newCategory) {
      final name = await askCategoryName(context, food: _name);
      if (name == null || !mounted) return;
      _changed(() {
        _newCategoryName = name;
        _categoryChosen = true;
      });
    } else if (picked != current) {
      _changed(() {
        _newCategoryName = null;
        _category = categories.where((c) => c.id == picked).firstOrNull;
        _categoryChosen = true;
      });
    }
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    if (_saving) return;
    if (!_dirty) {
      navigator.pop();
      return;
    }
    final amount = _amountChanged ? parseAmount(_amount.text) : null;
    if (_amountChanged && amount == null) {
      setState(() => _amountInvalid = true);
      return;
    }
    if (ref.read(isOfflineProvider)) {
      setState(() => _error = l10n.offlineWriteDisabled);
      return;
    }
    final fullName = _fullName;
    // An older item with its note in the food's name gets it as a note, unless
    // it doesn't fit.
    final hasNoteInName =
        splitFoodNote(widget.row.food.name).note.isNotEmpty &&
        _initial.note.runes.length <= maxItemNoteLength;
    setState(() {
      _saving = true;
      _error = null;
    });
    final (:failure, :outcome) = await ref
        .read(shoppingListProvider.notifier)
        .editItem(
          ShoppingItemChange(
            row: widget.row,
            item: _foodChanged || hasNoteInName ? fullName : null,
            food: _food,
            shownCategory: _newCategoryName ?? _category?.name,
            amount: amount,
            unit: _unitChanged ? (unit: _unit) : null,
            category: _categoryChosen
                ? (
                    category: _newCategoryName == null ? _category : null,
                    newName: _newCategoryName,
                  )
                : null,
          ),
          groupText: shoppingItemsGroupText(l10n),
        );
    if (!mounted) return;
    if (failure != null) {
      setState(() {
        _saving = false;
        _error = l10n.shoppingEditFailed(failureMessage(context, failure));
      });
      return;
    }
    if (outcome == ShoppingItemOutcome.noteTooLong) {
      setState(() {
        _saving = false;
        _error = l10n.shoppingNoteTooLong(maxItemNoteLength);
      });
      return;
    }
    navigator.pop(outcome);
  }

  /// Asks before closing with unsaved changes; not while saving.
  Future<void> _closeRequested() async {
    if (_saving) return;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) {
        final l10n = context.l10n;
        return AlertDialog(
          title: Text(l10n.editorDiscardTitle),
          content: Text(l10n.shoppingEditDiscardBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.editorDiscardKeepEditing),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: context.tokens.danger,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.editorDiscard),
            ),
          ],
        );
      },
    );
    // Saved or closed meanwhile, there is nothing left to close.
    if (discard == true && mounted && !_saving) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final error = ref.watch(isOfflineProvider)
        ? l10n.offlineWriteDisabled
        : _nameTooLong
        ? l10n.shoppingNameTooLong(nameLength)
        : _error;
    final canSave =
        !_saving &&
        !ref.watch(isOfflineProvider) &&
        _name.trim().isNotEmpty &&
        !_nameTooLong &&
        !_noteTooLong;
    return PopScope<Object?>(
      canPop: !_dirty && !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_closeRequested());
      },
      child: EditorSheetFrame(
        title: l10n.shoppingEdit,
        info: l10n.shoppingEditInfo,
        footer: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: t.space2,
          children: [
            if (error != null)
              Semantics(
                liveRegion: true,
                child: Text(error, style: t.body.copyWith(color: t.danger)),
              ),
            PillButton(
              label: _saving ? l10n.editorSaving : l10n.editorSave,
              onPressed: canSave ? _save : null,
            ),
          ],
        ),
        children: [
          // Nothing changes while it is being saved.
          IgnorePointer(
            ignoring: _saving,
            child: ExcludeFocus(
              excluding: _saving,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: t.space4,
                children: [
                  EditorPickerField(
                    label: l10n.shoppingEditName,
                    value: _name,
                    placeholder: l10n.shoppingItemPickerTitle,
                    onTap: _pickFood,
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: t.space3,
                    children: [
                      Expanded(
                        child: EditorField(
                          label: l10n.ingredientAmount,
                          controller: _amount,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textCapitalization: TextCapitalization.none,
                          error: _amountInvalid
                              ? l10n.ingredientAmountInvalid
                              : null,
                          onChanged: (_) =>
                              _changed(() => _amountInvalid = false),
                        ),
                      ),
                      Expanded(
                        child: EditorPickerField(
                          label: l10n.ingredientUnit,
                          value: _unit?.name,
                          placeholder: l10n.ingredientNoUnit,
                          onTap: _pickUnit,
                          clearLabel: l10n.ingredientRemoveUnit,
                          onClear: () => _changed(() => _unit = null),
                        ),
                      ),
                    ],
                  ),
                  EditorField(
                    label: l10n.ingredientNote,
                    controller: _note,
                    textCapitalization: TextCapitalization.none,
                    error: _noteTooLong
                        ? l10n.shoppingNoteTooLong(maxItemNoteLength)
                        : null,
                    onChanged: (_) => _changed(),
                  ),
                  EditorPickerField(
                    label: l10n.shoppingCategoryLabel,
                    value:
                        _newCategoryName ??
                        _category?.name ??
                        l10n.shoppingUncategorized,
                    placeholder: l10n.shoppingUncategorized,
                    onTap: _pickCategory,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
