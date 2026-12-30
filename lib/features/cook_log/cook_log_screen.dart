import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/offline.dart';
import '../../app/platform_providers.dart';
import '../../app/repository_providers.dart';
import '../../core/failures.dart';
import '../../design/components/buttons.dart';
import '../../design/design.dart';
import '../../domain/models/calendar_day.dart';
import '../../domain/models/cook_log.dart';
import '../../domain/models/recipe.dart';
import '../../l10n/formatting.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/loading_indicator.dart';
import '../common/offline_disabled.dart';
import '../recipe/ingredient_lines.dart';
import '../recipe/cook_history_providers.dart';
import '../recipe/recipe_providers.dart';
import '../recommendations/recommendation_providers.dart';
import 'cook_log_actions.dart';

/// Outline width of the comment field (mockup 08-fertig-gekocht).
const _fieldBorderWidth = 2.0;

/// "Fertig gekocht": rate the recipe and leave a comment, saved as a cook log
/// entry (mockup `08-fertig-gekocht`, without the photo: Tandoor's cook log
/// has no image).
///
/// Reached from the last step of cooking mode and from the recipe screen.
/// Saving and skipping both return to the recipe.
///
/// With [editId] it edits one of the current user's own entries instead
/// (rating, comment, servings and date), found in the recipe's cook history.
class CookLogScreen extends ConsumerWidget {
  const CookLogScreen({
    super.key,
    required this.recipeId,
    this.servings,
    this.editId,
    this.pickDate = false,
  });

  final int recipeId;

  /// Whether a new entry offers a date, for logging an earlier day. Off for
  /// "Fertig gekocht" from cooking mode, which is cooked today.
  final bool pickDate;

  /// The entry to edit; `null` logs a new one.
  final int? editId;

  /// The servings that were cooked; `null` means the recipe's own.
  final int? servings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final recipe = ref.watch(recipeProvider(recipeId));
    final closeButton = _CloseButton(recipeId: recipeId);
    final editId = this.editId;
    final history = editId == null
        ? null
        : ref.watch(recipeCookHistoryProvider(recipeId));

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(t.space5, t.space3, t.space5, t.space6),
          child: switch (recipe) {
            AsyncData(:final value) when editId != null => switch (history!) {
              // Shown from the offline cache (a request timed out): it may be
              // stale, and offline nothing is changed. Also while it is read
              // again, and if that failed otherwise.
              AsyncValue(value: CookHistory(cachedAt: _?), :final error) =>
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    closeButton,
                    Expanded(
                      child: FailureView(
                        error: error ?? const OfflineFailure(),
                        onRetry: () =>
                            ref.invalidate(recipeCookHistoryProvider(recipeId)),
                      ),
                    ),
                  ],
                ),
              // While it reloads after saving, the entry stays.
              AsyncValue(value: final loaded?) => _editView(
                context,
                value,
                loaded,
                editId,
                closeButton,
              ),
              AsyncError(:final error) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  closeButton,
                  Expanded(
                    child: FailureView(
                      error: error,
                      onRetry: () =>
                          ref.invalidate(recipeCookHistoryProvider(recipeId)),
                    ),
                  ),
                ],
              ),
              _ => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  closeButton,
                  const Expanded(child: LoadingIndicator()),
                ],
              ),
            },
            AsyncData(:final value) => _CookLogView(
              recipe: value,
              servings: servings ?? math.max(value.servings, 1),
              pickDate: pickDate,
            ),
            AsyncError(:final error) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                closeButton,
                Expanded(
                  child: FailureView(
                    error: error,
                    notFoundMessage: context.l10n.recipeNotFound,
                    onRetry: () => ref.invalidate(recipeProvider(recipeId)),
                  ),
                ),
              ],
            ),
            _ => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                closeButton,
                const Expanded(child: LoadingIndicator()),
              ],
            ),
          },
        ),
      ),
    );
  }
}

/// Where [CookLogScreen] edits the entry [id] of [recipeId].
String cookLogEditLocation(int recipeId, int id) => Uri(
  path: '/recipe/$recipeId/cooked',
  queryParameters: {'edit': '$id'},
).toString();

/// The edit view of [editId], or why it can't be edited.
Widget _editView(
  BuildContext context,
  Recipe recipe,
  CookHistory history,
  int editId,
  Widget closeButton,
) {
  final entry = history.entries.where((e) => e.id == editId).firstOrNull;
  // Only own entries, also for admins.
  final String? problem = switch (entry) {
    null => context.l10n.cookLogEditGone,
    final e when history.userId == null || e.createdBy?.id != history.userId =>
      context.l10n.cookLogEditForbidden,
    _ => null,
  };
  if (problem != null || entry == null) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        closeButton,
        Expanded(
          child: Center(
            child: Text(
              problem ?? '',
              style: context.tokens.body.copyWith(color: context.tokens.ink),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }
  return _CookLogView(
    key: ValueKey(editId),
    recipe: recipe,
    servings: math.max(recipe.servings, 1),
    entry: entry,
  );
}

/// Where [CookLogScreen] is for [recipeId], cooked for [servings]. With
/// [pickDate] it offers a date, for an earlier day.
String cookLogLocation(int recipeId, int servings, {bool pickDate = false}) =>
    Uri(
      path: '/recipe/$recipeId/cooked',
      queryParameters: {'servings': '$servings', if (pickDate) 'pickDate': '1'},
    ).toString();

/// Back to the recipe below, or to it if this screen was opened directly.
void _leave(BuildContext context, int recipeId) =>
    context.canPop() ? context.pop() : context.go('/recipe/$recipeId');

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.recipeId, this.enabled = true});

  final int recipeId;
  final bool enabled;

  @override
  Widget build(BuildContext context) => RoundIconButton(
    icon: Icons.close_rounded,
    label: context.l10n.cookLogClose,
    onPressed: enabled ? () => _leave(context, recipeId) : null,
  );
}

class _CookLogView extends ConsumerStatefulWidget {
  const _CookLogView({
    super.key,
    required this.recipe,
    required this.servings,
    this.entry,
    this.pickDate = false,
  });

  final Recipe recipe;

  /// Whether a new entry offers a date.
  final bool pickDate;

  /// The servings to start with.
  final int servings;

  /// The entry being edited; `null` logs a new one.
  final CookLog? entry;

  @override
  ConsumerState<_CookLogView> createState() => _CookLogViewState();
}

class _CookLogViewState extends ConsumerState<_CookLogView> {
  final _comment = TextEditingController();
  int? _rating;

  /// The entry's own servings, `null` if it has none; those of a new entry
  /// are fixed.
  late double? _servings = widget.entry?.servings;
  late DateTime _cookedAt =
      widget.entry?.createdAt ?? ref.read(clockProvider)();
  var _saving = false;
  Failure? _failure;

  bool get _editing => widget.entry != null;

  @override
  void initState() {
    super.initState();
    if (widget.entry case final entry?) {
      _rating = entry.rating;
      _comment.text = entry.comment ?? '';
    }
  }

  /// The servings shown: the entry's own, or the recipe's if it has none.
  double get _shownServings => _servings ?? widget.servings.toDouble();

  void _changeServings(int by) =>
      setState(() => _servings = math.max(_shownServings + by, 1.0));

  Future<void> _pickDate() async {
    final local = _cookedAt.toLocal();
    final now = ref.read(clockProvider)();
    final picked = await showDatePicker(
      context: context,
      initialDate: local,
      firstDate: DateTime(2000),
      lastDate: now.isAfter(local) ? now : local,
    );
    if (picked == null || !mounted) return;
    if (DateUtils.isSameDay(picked, local)) return;
    setState(
      () => _cookedAt = _editing
          // Only the day changes; the time stays.
          ? DateTime(
              picked.year,
              picked.month,
              picked.day,
              local.hour,
              local.minute,
              local.second,
            )
          // A new entry: now for today, noon for an earlier day.
          : DateUtils.isSameDay(picked, now)
          ? now
          : DateTime(picked.year, picked.month, picked.day, 12),
    );
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  /// Tapping the selected star again takes the rating back.
  void _rate(int stars) =>
      setState(() => _rating = _rating == stars ? null : stars);

  Future<void> _save() async {
    final recipeId = widget.recipe.id;
    final messenger = ScaffoldMessenger.of(context);
    final saved = _editing
        ? context.l10n.cookLogEditSaved
        : context.l10n.cookLogSaved;
    setState(() {
      _saving = true;
      _failure = null;
    });
    final container = ProviderScope.containerOf(context, listen: false);
    CookLog? edited;
    CookLog? created;
    try {
      final repository = ref.read(cookLogRepositoryProvider);
      if (widget.entry case final entry?) {
        edited = await repository.update(
          entry.id,
          CookLogEdit(
            servings: _servings,
            rating: _rating,
            comment: _comment.text,
            cookedAt: _cookedAt,
          ),
        );
      } else {
        final memory = ref.read(
          recommendationMemoryControllerProvider.notifier,
        );
        final today = CalendarDay.of(ref.read(clockProvider)());
        created = await repository.create(
          NewCookLog(
            recipeId: recipeId,
            servings: widget.servings,
            rating: _rating,
            comment: _comment.text,
            // Today is left to the server's clock.
            cookedAt: DateUtils.isSameDay(_cookedAt, ref.read(clockProvider)())
                ? null
                : _cookedAt,
          ),
        );
        // Cooking it ends its pause as a suggestion.
        unawaited(memory.recordOpened(recipeId, today));
      }
    } on Failure catch (failure) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failure = failure;
        });
      }
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(saved),
        // With an action, a snackbar would stay until it is closed.
        persist: false,
        action: switch (created) {
          final entry? => SnackBarAction(
            label: messenger.context.l10n.cookLogUndo,
            onPressed: () => unawaited(
              undoCookLog(
                container,
                messenger,
                entryId: entry.id,
                recipeId: recipeId,
              ),
            ),
          ),
          null => null,
        },
      ),
    );
    // Leaving is blocked while saving, but logging out isn't.
    if (!mounted) return;
    // The recipe screen below shows the new rating and last cooked date.
    if (edited != null) {
      refreshAfterCookLogChange(container, recipeId, edited: edited);
    } else {
      ref.invalidate(recipeProvider(recipeId));
      ref.invalidate(recipeCookHistoryProvider(recipeId));
    }
    _leave(context, recipeId);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final recipe = widget.recipe;
    final offline = ref.watch(isOfflineProvider);
    final failure = _failure;

    // Leaving while saving would race with the return after it.
    return PopScope(
      canPop: !_saving,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: t.sizeButton,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _CloseButton(recipeId: recipe.id, enabled: !_saving),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(top: t.space2),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: t.sizeWide),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Heading(
                        title: _editing
                            ? l10n.cookLogEditTitle
                            : l10n.cookLogTitle,
                        recipe: recipe.name,
                        servings: servingsLabel(
                          context,
                          _shownServings,
                          recipe.servingsText,
                        ),
                      ),
                      SizedBox(height: t.space6),
                      _RatingCard(
                        rating: _rating,
                        onRate: _saving ? null : _rate,
                        comment: _comment,
                        enabled: !_saving,
                      ),
                      if (_editing || widget.pickDate) ...[
                        SizedBox(height: t.space3),
                        _EditFields(
                          showServings: _editing,
                          servings: _shownServings,
                          date: LocaleFormat.of(context)
                              .date(_cookedAt.toLocal()),
                          enabled: !_saving,
                          onServings: _changeServings,
                          onDate: _pickDate,
                        ),
                      ],
                      SizedBox(height: t.space3),
                      _Note(
                        icon: Icons.group_outlined,
                        text: l10n.cookLogVisibility,
                      ),
                      if (offline) ...[
                        SizedBox(height: t.space2),
                        _Note(
                          icon: Icons.cloud_off_outlined,
                          text: l10n.offlineWriteDisabled,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (failure != null) ...[
            SizedBox(height: t.space3),
            Semantics(
              liveRegion: true,
              child: Text(
                l10n.cookLogFailed(failureMessage(context, failure)),
                style: t.body.copyWith(color: t.danger),
                textAlign: TextAlign.center,
              ),
            ),
          ],
          SizedBox(height: t.space3),
          OfflineDisabled(
            builder: (context, enabled) => PillButton(
              label: l10n.cookLogSave,
              onPressed: enabled && !_saving ? _save : null,
            ),
          ),
          SizedBox(height: t.space1),
          SizedBox(
            height: t.sizeTouch,
            child: TextButton(
              onPressed: _saving ? null : () => _leave(context, recipe.id),
              style: TextButton.styleFrom(
                foregroundColor: t.inkMuted,
                textStyle: t.label,
              ),
              child: Text(_editing ? l10n.cookLogCancel : l10n.cookLogSkip),
            ),
          ),
        ],
      ),
    );
  }
}

/// The check mark, "Guten Appetit!" and what was cooked.
class _Heading extends StatelessWidget {
  const _Heading({
    required this.title,
    required this.recipe,
    required this.servings,
  });

  final String title;
  final String recipe;
  final String servings;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final circle = t.sizeButton + t.space8;
    return Column(
      children: [
        ExcludeSemantics(
          child: Container(
            width: circle,
            height: circle,
            decoration: BoxDecoration(
              color: t.sageSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.check_rounded, size: t.sizeTouch, color: t.sage),
          ),
        ),
        SizedBox(height: t.space4),
        Semantics(
          header: true,
          child: Text(
            title,
            style: t.titleL.copyWith(color: t.ink),
            textAlign: TextAlign.center,
          ),
        ),
        SizedBox(height: t.space1),
        Text(
          context.l10n.cookLogSubtitle(recipe, servings),
          style: t.label.copyWith(color: t.inkMuted),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// "Wie war's?" with the stars, and the comment field.
class _RatingCard extends StatelessWidget {
  const _RatingCard({
    required this.rating,
    required this.onRate,
    required this.comment,
    required this.enabled,
  });

  final int? rating;

  /// `null` while saving.
  final ValueChanged<int>? onRate;
  final TextEditingController comment;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(t.radiusM),
      borderSide: BorderSide(color: color, width: _fieldBorderWidth),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.surface,
        border: Border.all(color: t.line),
        borderRadius: BorderRadius.circular(t.radiusL),
      ),
      child: Padding(
        padding: EdgeInsets.all(t.space5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.cookLogRatingQuestion,
                style: t.titleS.copyWith(color: t.ink),
              ),
            ),
            SizedBox(height: t.space2),
            Wrap(
              spacing: t.space1,
              children: [
                for (
                  var stars = minCookLogRating;
                  stars <= maxCookLogRating;
                  stars++
                )
                  _Star(
                    filled: stars <= (rating ?? 0),
                    selected: stars == rating,
                    label: l10n.cookLogRatingStar(stars),
                    onPressed: switch (onRate) {
                      final onRate? => () => onRate(stars),
                      null => null,
                    },
                  ),
              ],
            ),
            SizedBox(height: t.space4),
            // Screen readers get the label as the field's name instead.
            ExcludeSemantics(
              child: Text(
                l10n.cookLogComment,
                style: t.caption.copyWith(
                  color: t.inkMuted,
                  fontWeight: t.label.fontWeight,
                ),
              ),
            ),
            SizedBox(height: t.space2),
            Semantics(
              label: l10n.cookLogComment,
              textField: true,
              child: TextField(
                controller: comment,
                enabled: enabled,
                minLines: 3,
                maxLines: 6,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                style: t.bodyL.copyWith(color: t.ink),
                cursorColor: t.sage,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: t.bg,
                  contentPadding: EdgeInsets.all(t.space3),
                  border: border(t.controlBorder),
                  enabledBorder: border(t.controlBorder),
                  disabledBorder: border(t.line),
                  focusedBorder: border(t.sage),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Star extends StatelessWidget {
  const _Star({
    required this.filled,
    required this.selected,
    required this.label,
    required this.onPressed,
  });

  final bool filled;
  final bool selected;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final extent = t.sizeTouch + t.space1;
    return Semantics(
      selected: selected,
      child: IconButton(
        tooltip: label,
        onPressed: onPressed,
        constraints: BoxConstraints.tightFor(width: extent, height: extent),
        padding: EdgeInsets.zero,
        iconSize: t.space8,
        color: filled ? t.sage : t.controlBorder,
        disabledColor: filled ? t.sage : t.controlBorder,
        icon: Icon(filled ? Icons.star_rounded : Icons.star_outline_rounded),
      ),
    );
  }
}

/// A line of helper text with an icon, below the card.
class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = t.caption.copyWith(
      color: t.inkMuted,
      fontWeight: t.label.fontWeight,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: style.fontSize! + t.space1, color: t.inkMuted),
        SizedBox(width: t.space2),
        Expanded(child: Text(text, style: style)),
      ],
    );
  }
}

/// Servings and date of an entry being edited.
class _EditFields extends StatelessWidget {
  const _EditFields({
    required this.showServings,
    required this.servings,
    required this.date,
    required this.enabled,
    required this.onServings,
    required this.onDate,
  });

  final bool showServings;
  final double servings;
  final String date;
  final bool enabled;
  final ValueChanged<int> onServings;
  final VoidCallback onDate;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.surface,
        border: Border.all(color: t.line),
        borderRadius: BorderRadius.circular(t.radiusL),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: t.space5, vertical: t.space2),
        child: Column(
          children: [
            if (showServings)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.cookLogServings,
                      style: t.label.copyWith(color: t.ink),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.cookLogServingsLess,
                    onPressed: enabled && servings > 1
                        ? () => onServings(-1)
                        : null,
                    icon: const Icon(Icons.remove_rounded),
                    color: t.sage,
                  ),
                  Text(
                    LocaleFormat.of(context).amount(servings),
                    style: t.titleS.copyWith(color: t.ink),
                  ),
                  IconButton(
                    tooltip: l10n.cookLogServingsMore,
                    onPressed: enabled ? () => onServings(1) : null,
                    icon: const Icon(Icons.add_rounded),
                    color: t.sage,
                  ),
                ],
              ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.cookLogDate,
                    style: t.label.copyWith(color: t.ink),
                  ),
                ),
                TextButton(
                  onPressed: enabled ? onDate : null,
                  style: TextButton.styleFrom(
                    minimumSize: Size(0, t.sizeTouch),
                    foregroundColor: t.sage,
                    textStyle: t.label,
                  ),
                  child: Text(date),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
