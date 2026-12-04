import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/platform_providers.dart';
import '../../design/components/buttons.dart';
import '../../design/design.dart';
import '../../domain/models/calendar_day.dart';
import '../../l10n/l10n.dart';
import '../recommendations/recommendation_providers.dart';

/// The content of the settings section "Ausgeblendete Vorschläge": the
/// recipes the user never wants suggested, each with a button to show it
/// again, and a button that forgets everything the device remembers about
/// suggestions, fatigue pauses included.
///
/// The memory is on the device, so this works offline too.
class HiddenSuggestionsSettings extends ConsumerWidget {
  const HiddenSuggestionsSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final memory = ref.watch(recommendationMemoryControllerProvider).value;
    final today = CalendarDay.of(ref.watch(clockProvider)());
    String nameOf(int id) =>
        memory?.blockedName(id) ?? l10n.settingsHiddenUnnamed('$id');
    final blocked = [...?memory?.blocked]
      ..sort((a, b) {
        final byName = nameOf(a)
            .toLowerCase()
            .compareTo(nameOf(b).toLowerCase());
        return byName != 0 ? byName : a.compareTo(b);
      });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.settingsHiddenBody,
          style: t.body.copyWith(color: t.inkMuted),
        ),
        SizedBox(height: t.space2),
        if (blocked.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: t.space2),
            child: Text(
              l10n.settingsHiddenEmpty,
              style: t.body.copyWith(color: t.ink),
            ),
          ),
        for (final id in blocked)
          _HiddenRow(
            name: nameOf(id),
            onShow: () => unawaited(
              ref
                  .read(recommendationMemoryControllerProvider.notifier)
                  .unblock(id, today),
            ),
          ),
        SizedBox(height: t.space3),
        PillButton(
          label: l10n.settingsHiddenReset,
          kind: PillButtonKind.secondary,
          compact: true,
          onPressed: () => unawaited(_reset(context, ref, today)),
        ),
      ],
    );
  }

  Future<void> _reset(
    BuildContext context,
    WidgetRef ref,
    CalendarDay today,
  ) async {
    final l10n = context.l10n;
    final controller = ref.read(
      recommendationMemoryControllerProvider.notifier,
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final t = context.tokens;
        return AlertDialog(
          title: Text(l10n.settingsHiddenResetTitle),
          content: Text(l10n.settingsHiddenResetBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.settingsHiddenResetCancel),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: t.danger),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.settingsHiddenResetConfirm),
            ),
          ],
        );
      },
    );
    if (confirmed != true) return;
    await controller.reset(today);
  }
}

class _HiddenRow extends StatelessWidget {
  const _HiddenRow({required this.name, required this.onShow});

  final String name;
  final VoidCallback onShow;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      children: [
        Expanded(
          child: Text(name, style: t.body.copyWith(color: t.ink)),
        ),
        SizedBox(width: t.space3),
        RoundIconButton(
          icon: Icons.visibility_outlined,
          label: context.l10n.settingsHiddenShow(name),
          onPressed: onShow,
        ),
      ],
    );
  }
}
