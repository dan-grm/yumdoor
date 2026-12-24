import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design/design.dart';
import '../../l10n/l10n.dart';

/// The longest name Tandoor stores for a food (`Food.name`) or a
/// supermarket category (`SupermarketCategory.name`).
const nameLength = 128;

/// Asks for the name of a new supermarket category for the food shown as
/// [food]; `null` if the dialog was closed. Returns the name trimmed, never
/// empty.
Future<String?> askCategoryName(BuildContext context, {required String food}) =>
    showDialog<String>(
      context: context,
      builder: (context) => _NameDialog(food: food),
    );

/// Asks for the name of a new category for [food], up to [nameLength]
/// characters.
class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.food});

  final String food;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final _name = TextEditingController();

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
        ? l10n.shoppingCategoryNameEmpty
        : name.runes.length > nameLength
        ? l10n.shoppingCategoryNameTooLong(nameLength)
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
      title: Text(l10n.shoppingCategoryNewTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.shoppingCategoryNewHint(widget.food),
            style: t.body.copyWith(color: t.inkMuted),
          ),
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
              labelText: l10n.shoppingCategoryNameLabel,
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
        TextButton(
          onPressed: _submit,
          child: Text(l10n.shoppingCategoryCreate),
        ),
      ],
    );
  }
}
