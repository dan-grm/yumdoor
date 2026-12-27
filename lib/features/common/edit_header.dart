import 'package:flutter/material.dart';

import '../../design/components/buttons.dart';
import '../../design/design.dart';
import '../../l10n/l10n.dart';
import 'offline_disabled.dart';

/// Below this width "bearbeiten" doesn't fit between the buttons in the usual
/// size of a title.
const _narrowWidth = 360;

/// The top of a page that edits something: "Abbrechen", [title] with an
/// optional [caption] over it, and "Speichern".
class EditHeader extends StatelessWidget {
  const EditHeader({
    super.key,
    required this.title,
    this.caption,
    this.titleLines = 1,
    required this.saving,
    this.canSave = true,
    required this.onCancel,
    required this.onSave,
    this.action,
  });

  final String title;
  final String? caption;
  final int titleLines;
  final bool saving;

  /// Whether there is something to save: not while loading.
  final bool canSave;
  final VoidCallback? onCancel;
  final VoidCallback onSave;

  /// Shown before "Speichern".
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final caption = this.caption;
    final titleStyle = MediaQuery.sizeOf(context).width < _narrowWidth
        ? t.label
        : t.titleS;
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
                  if (caption != null)
                    Text(
                      caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.caption.copyWith(
                        color: t.inkMuted,
                        fontWeight: t.label.fontWeight,
                      ),
                    ),
                  Text(
                    title,
                    maxLines: titleLines,
                    overflow: TextOverflow.ellipsis,
                    textAlign: titleLines > 1 ? TextAlign.center : null,
                    style: titleStyle.copyWith(color: t.ink),
                  ),
                ],
              ),
            ),
          ),
          ?action,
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
