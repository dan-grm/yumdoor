import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';

/// The title of a section of the start screen, with [actions] at its end. As
/// tall without them, so nothing moves when they appear.
class HomeSectionHeader extends StatelessWidget {
  const HomeSectionHeader({
    super.key,
    required this.title,
    this.actions = const [],
  });

  final String title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: t.titleS.copyWith(color: t.ink)),
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

/// Cards in a row that scrolls sideways, to the edges of the screen: [side]
/// is the space before the first and after the last. All are as tall as the
/// tallest.
class HomeCarousel extends StatelessWidget {
  const HomeCarousel({super.key, required this.side, required this.children});

  final double side;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Part of the next card shows, so it is clear that the row scrolls.
        final width = (constraints.maxWidth - 2 * side) * 0.62;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: side),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: t.space3,
              children: [
                for (final child in children)
                  SizedBox(key: child.key, width: width, child: child),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// A section that could not be loaded; the start screen goes on without.
class HomeSectionFailure extends StatelessWidget {
  const HomeSectionFailure({
    super.key,
    required this.message,
    required this.error,
    required this.onRetry,
  });

  final String message;
  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      children: [
        Expanded(
          child: Text(
            '$message ${failureMessage(context, error)}',
            style: t.caption.copyWith(color: t.inkMuted),
          ),
        ),
        TextButton(
          onPressed: onRetry,
          child: Text(
            context.l10n.retry,
            style: t.label.copyWith(color: t.sage),
          ),
        ),
      ],
    );
  }
}
