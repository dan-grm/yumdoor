import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../design/components/recipe_card.dart';
import '../../design/design.dart';
import '../../domain/models/cook_log.dart';
import '../../l10n/formatting.dart';
import '../../l10n/l10n.dart';
import '../common/user_avatar.dart';
import '../recipe/ingredient_lines.dart';
import '../recipe/recipe_screen.dart';
import 'cook_log_actions.dart';

/// How many lines of a comment show before "Mehr" in the detailed entry.
const _collapsedCommentLines = 3;

/// One entry of the cook log: the picture of who cooked, "Name hat Rezept
/// gekocht", stars and how long ago, and the comment. It opens the recipe.
///
/// Shared by the start screen's "Was andere kochen" and the newsfeed. The
/// comment is untrusted and always plain text, never Markdown.
///
/// With [detailed] (the newsfeed) the entry also shows the recipe's picture
/// and the servings, the exact date of the relative time on long press or
/// hover, and a long comment can be expanded. Without it (the start screen)
/// the comment is cut at two lines.
class CookLogEntryCard extends StatelessWidget {
  const CookLogEntryCard({
    super.key,
    required this.log,
    required this.now,
    this.own = false,
    this.detailed = false,
    this.ofRecipe = false,
    this.fromCache = false,
  });

  final RecentCookLog log;
  final DateTime now;

  /// It is the current user's: named "Du" instead of by name, and with a menu
  /// to edit or delete it (only for [detailed] entries, in the lists that
  /// show one's own).
  final bool own;
  final bool detailed;

  /// The entry is shown on its own recipe's screen: it has neither the
  /// recipe's picture nor a link to it, and names only who cooked.
  final bool ofRecipe;

  /// The entry is shown from the offline cache: its menu's actions are
  /// disabled even while the app doesn't count as offline.
  final bool fromCache;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final entry = log.entry;
    final user = entry.createdBy;
    final shownName = own
        ? l10n.feedYou
        : switch ((user?.name.trim(), user?.username.trim())) {
            (final name?, _) when name.isNotEmpty => name,
            (_, final username?) when username.isNotEmpty => username,
            _ => l10n.homeActivityUnknownUser,
          };
    final rating = entry.rating;
    final comment = entry.comment?.trim();
    final servings = entry.servings;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(t.radiusM),
      side: BorderSide(color: t.line),
    );
    final ago = Text(
      _ago(context, entry.createdAt, now),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: t.caption.copyWith(color: t.inkMuted),
    );
    final when = detailed
        ? Tooltip(message: _exactTime(context, entry.createdAt), child: ago)
        : ago;
    return Material(
      color: t.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: ofRecipe
            ? null
            : () => unawaited(context.push(recipeLocation(log.recipe.id))),
        customBorder: shape,
        child: Padding(
          padding: EdgeInsets.all(t.space3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              UserAvatar(
                userId: user?.id,
                // One's own entry says "Du", but has the same initials.
                name: own && user != null && user.name.trim().isNotEmpty
                    ? user.name
                    : shownName,
                size: t.sizeTouch - t.space2,
              ),
              SizedBox(width: t.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (ofRecipe)
                      Wrap(
                        spacing: t.space1,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            shownName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.label.copyWith(color: t.ink),
                          ),
                          ExcludeSemantics(
                            child: Text(
                              '·',
                              style: t.caption.copyWith(color: t.inkMuted),
                            ),
                          ),
                          when,
                        ],
                      )
                    else
                      Text(
                        own
                            ? l10n.feedCookedOwn(log.recipe.name)
                            : l10n.homeActivityCooked(
                                shownName,
                                log.recipe.name,
                              ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.label.copyWith(color: t.ink),
                      ),
                    SizedBox(height: t.space1),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: t.space2,
                      children: [
                        if (rating != null) _Stars(rating: rating),
                        if (detailed && servings != null)
                          Text(
                            servingsLabel(
                              context,
                              servings,
                              log.recipe.servingsText,
                            ),
                            style: t.caption.copyWith(color: t.inkMuted),
                          ),
                        if (!ofRecipe) when,
                      ],
                    ),
                    if (comment != null && comment.isNotEmpty) ...[
                      SizedBox(height: t.space1),
                      if (detailed)
                        _ExpandableComment(comment)
                      else
                        Text(
                          comment,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: t.body.copyWith(color: t.ink),
                        ),
                    ],
                  ],
                ),
              ),
              if (detailed && own)
                CookLogMenu(
                  entryId: entry.id,
                  recipeId: log.recipe.id,
                  fromCache: fromCache,
                ),
              if (detailed && !ofRecipe) ...[
                SizedBox(width: t.space3),
                ExcludeSemantics(
                  child: RecipeThumbnail(
                    image: log.recipe.image,
                    size: t.sizeTouch + t.space3,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Stars extends StatelessWidget {
  const _Stars({required this.rating});

  final int rating;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      label: context.l10n.cookLogRatingStar(rating),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var star = minCookLogRating; star <= maxCookLogRating; star++)
            Icon(
              star <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
              size: t.caption.fontSize! + t.space1,
              color: star <= rating ? t.sage : t.controlBorder,
            ),
        ],
      ),
    );
  }
}

/// A comment as plain text, cut at [_collapsedCommentLines] lines with a
/// button to read all of it when it is longer.
class _ExpandableComment extends StatefulWidget {
  const _ExpandableComment(this.text);

  final String text;

  @override
  State<_ExpandableComment> createState() => _ExpandableCommentState();
}

class _ExpandableCommentState extends State<_ExpandableComment> {
  var _expanded = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final style = t.body.copyWith(color: t.ink);
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(
            text: widget.text,
            style: DefaultTextStyle.of(context).style.merge(style),
          ),
          locale: Localizations.maybeLocaleOf(context),
          maxLines: _collapsedCommentLines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final long = painter.didExceedMaxLines;
        painter.dispose();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.text,
              maxLines: _expanded ? null : _collapsedCommentLines,
              overflow: _expanded
                  ? TextOverflow.visible
                  : TextOverflow.ellipsis,
              style: style,
            ),
            if (long)
              TextButton(
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size(t.sizeTouch, t.sizeTouch),
                  alignment: Alignment.centerLeft,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => setState(() => _expanded = !_expanded),
                child: Text(
                  _expanded ? l10n.feedCommentLess : l10n.feedCommentMore,
                  style: t.label.copyWith(color: t.sage),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// The date and time of [date], for the tooltip of the relative time.
String _exactTime(BuildContext context, DateTime date) {
  final format = LocaleFormat.of(context);
  final local = date.toLocal();
  return '${format.date(local)}, ${format.time(local)}';
}

/// How long before [now] [date] was, in the largest fitting unit.
String _ago(BuildContext context, DateTime date, DateTime now) {
  final l10n = context.l10n;
  final diff = now.difference(date);
  if (diff.inMinutes < 1) return l10n.homeActivityJustNow;
  if (diff.inHours < 1) return l10n.homeActivityMinutesAgo(diff.inMinutes);
  if (diff.inDays < 1) return l10n.homeActivityHoursAgo(diff.inHours);
  if (diff.inDays < 7) return l10n.homeActivityDaysAgo(diff.inDays);
  if (diff.inDays < 60) return l10n.homeActivityWeeksAgo(diff.inDays ~/ 7);
  return l10n.homeActivityMonthsAgo(diff.inDays ~/ 30);
}
