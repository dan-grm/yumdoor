import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/offline.dart';
import '../../app/platform_providers.dart';
import '../../app/season_settings.dart';
import '../../core/failures.dart';
import '../../design/components/buttons.dart';
import '../../design/components/filter_chips.dart';
import '../../design/design.dart';
import '../../domain/models/season_settings.dart';
import '../../domain/services/season_resolver.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/loading_indicator.dart';
import '../common/offline_disabled.dart';
import '../common/up_scope.dart';
import '../editor/picker_sheet.dart';
import '../recommendations/season_providers.dart';
import 'settings_screen.dart';

/// Where [SeasonScreen] is.
const seasonPath = '$settingsPath/season';

/// The keywords and ingredients that are in season, per month, starting with
/// the current one. Changes are saved at once, for the user's account.
class SeasonScreen extends ConsumerStatefulWidget {
  const SeasonScreen({super.key});

  @override
  ConsumerState<SeasonScreen> createState() => _SeasonScreenState();
}

class _SeasonScreenState extends ConsumerState<SeasonScreen> {
  late final int _current = ref.read(clockProvider)().month;
  late final _expanded = {_current};

  @override
  void initState() {
    super.initState();
    // Changes made on another device, and foods and keywords created since.
    // Not while building.
    unawaited(
      Future.microtask(() {
        // Offline, what is known already is all there is.
        if (!mounted || ref.read(isOfflineProvider)) return;
        ref.read(seasonResolverProvider).forget();
        ref
          ..invalidate(seasonMonthProvider)
          ..invalidate(seasonSettingsControllerProvider);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final settings = ref.watch(seasonSettingsControllerProvider);
    return UpScope(
      onUp: () => context.go(settingsPath),
      child: Scaffold(
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: t.sizeWide),
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  t.space5,
                  t.space3,
                  t.space5,
                  t.space6,
                ),
                children: [
                  Row(
                    children: [
                      RoundIconButton(
                        icon: Icons.arrow_back_rounded,
                        label: l10n.back,
                        onPressed: () => context.canPop()
                            ? context.pop()
                            : context.go(settingsPath),
                      ),
                      SizedBox(width: t.space3),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            l10n.seasonTitle,
                            style: t.titleL.copyWith(color: t.ink),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: t.space3),
                  Text(
                    l10n.seasonBody,
                    style: t.body.copyWith(color: t.inkMuted),
                  ),
                  SizedBox(height: t.space3),
                  if (settings.hasValue)
                    for (final month in [
                      for (var i = 0; i < 12; i++) (_current - 1 + i) % 12 + 1,
                    ])
                      _Month(
                        key: ValueKey(month),
                        month: month,
                        expanded: _expanded.contains(month),
                        onToggle: () => setState(
                          () => _expanded.contains(month)
                              ? _expanded.remove(month)
                              : _expanded.add(month),
                        ),
                      )
                  else if (settings.hasError && !settings.isLoading)
                    FailureView(
                      error: settings.error!,
                      onRetry: () =>
                          ref.invalidate(seasonSettingsControllerProvider),
                    )
                  else
                    const LoadingIndicator(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A month: its name with how much is in season, and below it, if
/// [expanded], what.
class _Month extends ConsumerWidget {
  const _Month({
    super.key,
    required this.month,
    required this.expanded,
    required this.onToggle,
  });

  final int month;
  final bool expanded;
  final VoidCallback onToggle;

  Future<void> _change(
    BuildContext context,
    WidgetRef ref,
    SeasonSettings Function(SeasonSettings) edit,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(seasonSettingsControllerProvider.notifier).change(edit);
    } on Failure catch (failure) {
      if (!context.mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              context.l10n.seasonSaveFailed(failureMessage(context, failure)),
            ),
          ),
        );
    }
  }

  Future<void> _add(
    BuildContext context,
    WidgetRef ref,
    SeasonItemKind kind,
    Set<int> exclude,
  ) async {
    final picked = await switch (kind) {
      SeasonItemKind.keyword => showKeywordPicker(
        context,
        exclude: exclude,
        allowCreate: false,
      ).then((k) => k == null ? null : (id: k.id, name: k.name)),
      SeasonItemKind.food => showFoodPicker(
        context,
        exclude: exclude,
        allowCreate: false,
      ).then((f) => f == null ? null : (id: f.id, name: f.name)),
    };
    if (picked == null || !context.mounted) return;
    await _change(
      context,
      ref,
      (s) => s.add(month, kind, picked.id, name: picked.name),
    );
  }

  Future<void> _reset(
    BuildContext context,
    WidgetRef ref,
    String monthName,
  ) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.seasonResetTitle(monthName)),
        content: Text(l10n.seasonResetBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.seasonResetCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.seasonResetConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await _change(context, ref, (s) => s.reset(month));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final name = DateFormat.MMMM(locale).format(DateTime(2000, month));
    final provider = seasonMonthProvider(month);
    final season = ref.watch(provider);
    final count = season.value?.items.length;

    Widget chips(SeasonMonth value, SeasonItemKind kind, bool enabled) {
      final items = switch (kind) {
        SeasonItemKind.keyword => value.keywords,
        SeasonItemKind.food => value.foods,
      };
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(switch (kind) {
            SeasonItemKind.keyword => l10n.seasonKeywords,
            SeasonItemKind.food => l10n.seasonFoods,
          }, style: t.caption.copyWith(color: t.inkMuted)),
          Wrap(
            spacing: t.space2,
            children: [
              for (final item in items)
                SelectedFilterChip(
                  label: item.name,
                  removeLabel: l10n.seasonRemove(item.name, name),
                  onRemove: enabled
                      ? () => unawaited(
                          _change(context, ref, (s) => s.remove(month, item)),
                        )
                      : null,
                ),
              AddFilterChip(
                label: switch (kind) {
                  SeasonItemKind.keyword => l10n.seasonAddKeyword,
                  SeasonItemKind.food => l10n.seasonAddFood,
                },
                tooltip: switch (kind) {
                  SeasonItemKind.keyword => l10n.seasonAddKeywordTo(name),
                  SeasonItemKind.food => l10n.seasonAddFoodTo(name),
                },
                onPressed: enabled
                    ? () => unawaited(
                        _add(context, ref, kind, {
                          for (final item in items) item.id,
                        }),
                      )
                    : null,
              ),
            ],
          ),
          SizedBox(height: t.space3),
        ],
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: t.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            button: true,
            expanded: expanded,
            child: InkWell(
              onTap: onToggle,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: t.sizeButton),
                child: Row(
                  spacing: t.space3,
                  children: [
                    Expanded(
                      child: Text(name, style: t.titleS.copyWith(color: t.ink)),
                    ),
                    if (!expanded && count != null)
                      Text(
                        l10n.seasonCount(count),
                        style: t.caption.copyWith(color: t.inkMuted),
                      ),
                    Icon(
                      expanded
                          ? Icons.expand_more_rounded
                          : Icons.chevron_right_rounded,
                      color: t.inkMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (expanded)
            switch (season) {
              AsyncValue(:final value?) => OfflineDisabled(
                builder: (context, enabled) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final kind in SeasonItemKind.values)
                      chips(value, kind, enabled),
                    if (!(ref
                            .watch(seasonSettingsControllerProvider)
                            .value
                            ?.month(month)
                            .isEmpty ??
                        true)) ...[
                      PillButton(
                        label: l10n.seasonReset,
                        kind: PillButtonKind.secondary,
                        compact: true,
                        onPressed: enabled
                            ? () => unawaited(_reset(context, ref, name))
                            : null,
                      ),
                      SizedBox(height: t.space4),
                    ],
                  ],
                ),
              ),
              AsyncError(:final error) when !season.isLoading => FailureView(
                error: error,
                onRetry: () => ref.invalidate(provider),
              ),
              _ => const LoadingIndicator(),
            },
        ],
      ),
    );
  }
}
