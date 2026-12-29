import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/components/buttons.dart';
import '../../design/design.dart';
import '../../l10n/l10n.dart';
import '../common/app_sheet.dart';
import '../editor/editor_field.dart';
import '../editor/editor_sheet.dart';
import 'pending_items.dart';

/// What the user did in the sheet of an item that isn't sent yet.
sealed class PendingItemChange {
  const PendingItemChange();
}

/// Its text is now [line]; the same text asks to try it again.
class PendingItemSaved extends PendingItemChange {
  const PendingItemSaved(this.line);

  final String line;
}

class PendingItemDeleted extends PendingItemChange {
  const PendingItemDeleted();
}

/// Lets the user change the text of an [item] that isn't on Tandoor's list
/// yet, or delete it. [problem] says why the server didn't take it, if it
/// didn't.
Future<PendingItemChange?> showPendingItemSheet(
  BuildContext context,
  PendingItem item, {
  required String problem,
}) => showAppSheet<PendingItemChange>(
  context,
  tall: false,
  builder: (context) => _PendingItemSheet(item: item, problem: problem),
);

class _PendingItemSheet extends ConsumerStatefulWidget {
  const _PendingItemSheet({required this.item, required this.problem});

  final PendingItem item;
  final String problem;

  @override
  ConsumerState<_PendingItemSheet> createState() => _PendingItemSheetState();
}

class _PendingItemSheetState extends ConsumerState<_PendingItemSheet> {
  late final _line = TextEditingController(text: widget.item.item.line);

  String get _text => _line.text.trim();

  @override
  void dispose() {
    _line.dispose();
    super.dispose();
  }

  void _save() {
    if (_text.isEmpty) return;
    Navigator.of(context).pop(PendingItemSaved(_text));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final retry = widget.item.problem != null && _text == widget.item.item.line;
    return EditorSheetFrame(
      title: l10n.shoppingEdit,
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: t.space2,
        children: [
          PillButton(
            label: retry ? l10n.retry : l10n.editorSave,
            onPressed: _text.isEmpty ? null : _save,
          ),
          PillButton(
            label: l10n.shoppingDelete,
            kind: PillButtonKind.secondary,
            onPressed: () =>
                Navigator.of(context).pop(const PendingItemDeleted()),
          ),
        ],
      ),
      children: [
        Text(
          widget.problem.isEmpty ? l10n.shoppingUnsentHint : widget.problem,
          style: t.body.copyWith(
            color: widget.problem.isEmpty ? t.inkMuted : t.danger,
          ),
        ),
        EditorField(
          label: l10n.shoppingEditName,
          controller: _line,
          hint: l10n.shoppingAddHint,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _save(),
        ),
      ],
    );
  }
}
