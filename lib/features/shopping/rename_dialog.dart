import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design/design.dart';
import '../../l10n/l10n.dart';

/// The longest name Tandoor stores for a food (`Food.name`) or a
/// supermarket category (`SupermarketCategory.name`).
const nameLength = 128;

/// Asks for the new name of a shopping item, starting with [initial];
/// `null` if the dialog was closed. Returns the name trimmed, never empty.
Future<String?> askShoppingItemName(
  BuildContext context, {
  required String initial,
}) {
  final l10n = context.l10n;
  return _askName(
    context,
    initial: initial,
    title: l10n.shoppingRenameTitle,
    hint: l10n.shoppingRenameHint,
    action: l10n.shoppingRename,
  );
}

/// Asks for the name of a new supermarket category for the food shown as
/// [food]; `null` if the dialog was closed. Returns the name trimmed, never
/// empty.
Future<String?> askCategoryName(BuildContext context, {required String food}) {
  final l10n = context.l10n;
  return _askName(
    context,
    initial: '',
    title: l10n.shoppingCategoryNewTitle,
    hint: l10n.shoppingCategoryNewHint(food),
    action: l10n.shoppingCategoryCreate,
  );
}

Future<String?> _askName(
  BuildContext context, {
  required String initial,
  required String title,
  required String hint,
  required String action,
}) => showDialog<String>(
  context: context,
  builder: (context) =>
      _NameDialog(initial: initial, title: title, hint: hint, action: action),
);

/// A dialog with one field for a name of up to [nameLength] characters.
class _NameDialog extends StatefulWidget {
  const _NameDialog({
    required this.initial,
    required this.title,
    required this.hint,
    required this.action,
  });

  final String initial;
  final String title;
  final String hint;

  /// The label of the button that confirms the name.
  final String action;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _name = TextEditingController(text: widget.initial)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.initial.length,
    );

  /// Why the name can't be used, if it can't.
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    final l10n = context.l10n;
    // The field counts characters as shown; Tandoor counts code points.
    final error = name.isEmpty
        ? l10n.shoppingRenameEmpty
        : name.runes.length > nameLength
        ? l10n.shoppingRenameTooLong(nameLength)
        : null;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return AlertDialog(
      // Room for the field above the keyboard, also in landscape.
      scrollable: true,
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.hint, style: t.body.copyWith(color: t.inkMuted)),
          SizedBox(height: t.space3),
          TextField(
            controller: _name,
            autofocus: true,
            maxLength: nameLength,
            // A pasted longer name says so instead of being cut off.
            maxLengthEnforcement: MaxLengthEnforcement.none,
            // Counts what Tandoor counts: code points, as _submit checks.
            buildCounter:
                (
                  context, {
                  required currentLength,
                  required isFocused,
                  maxLength,
                }) => Text(
                  '${_name.text.runes.length}/$nameLength',
                  style: t.caption.copyWith(color: t.inkMuted),
                ),
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: l10n.shoppingRenameLabel,
              errorText: _error,
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        TextButton(onPressed: _submit, child: Text(widget.action)),
      ],
    );
  }
}
