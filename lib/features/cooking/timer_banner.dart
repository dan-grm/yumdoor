import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/platform_providers.dart';
import '../../design/components/buttons.dart';
import '../../design/design.dart';
import '../../l10n/l10n.dart';
import 'cooking_providers.dart';

/// Puts the finished timers above [child], each with a button to turn it
/// off, and says so if their sound can't be heard.
///
/// Wraps the whole app (`MaterialApp.builder`), so a ringing timer can be
/// turned off on every screen, sheets included. It also unlocks the sound on
/// every tap while there are timers ([TimerAlertService.unlock]).
class TimerBanner extends ConsumerWidget {
  const TimerBanner({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Also brings back the timers saved before a reload.
    final timers = ref.watch(allTimersProvider);
    final ringing = timers.where((t) => t.timer.isRinging).toList();
    final t = context.tokens;
    // The same structure with and without the banner, as in OfflineBanner.
    return Listener(
      onPointerUp: timers.isEmpty
          ? null
          : (_) => ref.read(timerAlertServiceProvider).unlock(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (ringing.isNotEmpty)
            Material(
              color: t.sageSoft,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: t.space5,
                    vertical: t.space2,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: t.space2,
                    children: [
                      for (final (:recipeId, :timer) in ringing)
                        _Ringing(
                          key: ValueKey(timer.id),
                          label: timer.label,
                          onTurnOff: () => ref
                              .read(
                                cookingTimersControllerProvider(recipeId)
                                    .notifier,
                              )
                              .remove(timer.id),
                        ),
                      const TimerSoundWarning(),
                    ],
                  ),
                ),
              ),
            ),
          // The banner takes the status bar area.
          Expanded(
            key: const ValueKey('app'),
            child: MediaQuery.removePadding(
              context: context,
              removeTop: ringing.isNotEmpty,
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

class _Ringing extends StatelessWidget {
  const _Ringing({super.key, required this.label, required this.onTurnOff});

  final String label;
  final VoidCallback onTurnOff;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return Row(
      spacing: t.space3,
      children: [
        Icon(Icons.alarm_rounded, size: t.space5, color: t.ink),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(
              l10n.timerChipFinished(label),
              style: t.label.copyWith(color: t.ink),
            ),
          ),
        ),
        PillButton(label: l10n.timerTurnOff, onPressed: onTurnOff),
      ],
    );
  }
}

/// Says that the timers' sound can't be heard, if the last try failed.
class TimerSoundWarning extends ConsumerWidget {
  const TimerSoundWarning({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(timerSoundProvider)) return const SizedBox.shrink();
    final t = context.tokens;
    final l10n = context.l10n;
    return Semantics(
      liveRegion: true,
      child: Text(
        ref.read(timerAlertServiceProvider).capabilities.sound
            ? l10n.timerSoundBlocked
            : l10n.timerSoundUnsupported,
        style: t.caption.copyWith(color: t.ink),
      ),
    );
  }
}
