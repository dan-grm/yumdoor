import 'package:flutter/material.dart';

import '../../design/design.dart';

/// Opens a screen with more settings.
class LinkRow extends StatelessWidget {
  const LinkRow({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(t.radiusS),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: t.sizeTouch),
          child: Row(
            children: [
              Expanded(
                child: Text(label, style: t.titleS.copyWith(color: t.ink)),
              ),
              Icon(Icons.chevron_right_rounded, color: t.inkMuted),
            ],
          ),
        ),
      ),
    );
  }
}
