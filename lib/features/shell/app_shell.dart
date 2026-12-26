import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design/design.dart';
import '../../domain/models/calendar_day.dart';
import '../../l10n/l10n.dart';
import '../common/layout.dart';
import '../search/search_handoff.dart';
import '../shopping/shopping_providers.dart';

/// The path of the start screen, the first tab and home of the app.
const homePath = '/';

/// The path of the week planner tab.
const planPath = '/plan';

/// The week planner at the week of [day].
String planLocation(CalendarDay day) =>
    Uri(path: planPath, queryParameters: {'day': '$day'}).toString();

/// The path of the shopping list tab.
const shoppingPath = '/shopping';

/// The path of the recipe books tab.
const booksPath = '/books';

/// The place of the search among the tabs.
const searchBranch = 1;

/// One tab of the main navigation.
typedef _Tab = ({IconData icon, IconData selectedIcon, String label});

/// The main navigation around the tabs (Start, Suchen, Planer, Einkauf,
/// Bücher): a bar at the bottom on phones, a rail at the side on wide
/// layouts.
///
/// [shell] holds one navigator per tab, so each tab keeps its own stack and
/// scroll position. Its branches are in the order of the destinations here.
/// Screens that take the whole screen (recipe, cooking mode, editor) are
/// routes above the shell, so the navigation is hidden there.
///
/// It also sends shopping check-offs left unsent by an earlier start of the
/// app, whichever tab is open ([shoppingQueueReplayProvider]).
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  /// Opens tab [index] where the user left it; tapping the open tab again
  /// goes back to its start.
  void _select(int index) =>
      shell.goBranch(index, initialLocation: index == shell.currentIndex);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(shoppingQueueReplayProvider);
    return PopScope(
      // Back (Android) on another tab returns to the start screen before
      // leaving the app.
      canPop: shell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) shell.goBranch(0);
      },
      child: SearchHandoffScope(
        current: switch (shell.currentIndex) {
          0 => SearchBarPlace.home,
          searchBranch => SearchBarPlace.search,
          _ => null,
        },
        child: Builder(builder: _navigation),
      ),
    );
  }

  Widget _navigation(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final List<_Tab> tabs = [
      (
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
        label: l10n.navHome,
      ),
      (
        icon: Icons.search_rounded,
        selectedIcon: Icons.search_rounded,
        label: l10n.navSearch,
      ),
      (
        icon: Icons.calendar_month_outlined,
        selectedIcon: Icons.calendar_month_rounded,
        label: l10n.navPlan,
      ),
      (
        icon: Icons.shopping_cart_outlined,
        selectedIcon: Icons.shopping_cart_rounded,
        label: l10n.navShopping,
      ),
      (
        icon: Icons.menu_book_outlined,
        selectedIcon: Icons.menu_book_rounded,
        label: l10n.navBooks,
      ),
    ];
    final border = BorderSide(color: t.line);

    if (isWideLayout(context)) {
      final ltr = Directionality.of(context) == TextDirection.ltr;
      return Scaffold(
        body: Row(
          children: [
            DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                border: ltr ? Border(right: border) : Border(left: border),
              ),
              child: NavigationRail(
                // In landscape the keyboard leaves too little height.
                scrollable: true,
                selectedIndex: shell.currentIndex,
                onDestinationSelected: _select,
                destinations: [
                  for (final tab in tabs)
                    NavigationRailDestination(
                      icon: Icon(tab.icon),
                      selectedIcon: Icon(tab.selectedIcon),
                      label: Text(tab.label),
                    ),
                ],
              ),
            ),
            Expanded(
              // The rail keeps the side insets (notch) clear. From the
              // body's context, which the Scaffold has taken the keyboard
              // out of.
              child: Builder(
                builder: (context) => MediaQuery.removePadding(
                  context: context,
                  removeLeft: ltr,
                  removeRight: !ltr,
                  // Next to the rail, the tabs reach the bottom edge.
                  child: SafeArea(
                    left: false,
                    top: false,
                    right: false,
                    child: shell,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final media = MediaQuery.of(context);
    final inset = media.padding.bottom;
    return Scaffold(
      body: shell,
      bottomNavigationBar: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(border: Border(top: border)),
        child: MediaQuery(
          // A little more space than the home indicator takes. The bar's
          // color goes on below its content, down to the edge.
          data: media.copyWith(
            padding: media.padding.copyWith(
              bottom: inset > 0 ? inset + t.space2 : 0,
            ),
          ),
          child: NavigationBar(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: _select,
            destinations: [
              for (final tab in tabs)
                NavigationDestination(
                  icon: Icon(tab.icon),
                  selectedIcon: Icon(tab.selectedIcon),
                  label: tab.label,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// How long a tab takes to appear.
const tabFadeDuration = Duration(milliseconds: 150);

/// The tabs' navigators, only [currentIndex] shown. The others keep their
/// state but don't animate, and can't hold the keyboard focus: typing into a
/// hidden search field would change a tab the user can't see.
///
/// A tab that is opened fades in, in its place. Not with reduced motion, nor while the search bar moves between two tabs, which
/// brings its own fade ([SearchHandoffScope]).
class TabStack extends StatefulWidget {
  const TabStack({
    super.key,
    required this.currentIndex,
    required this.children,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  State<TabStack> createState() => _TabStackState();
}

class _TabStackState extends State<TabStack>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: tabFadeDuration,
    value: 1,
  );
  late final _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );

  @override
  void didUpdateWidget(TabStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentIndex == oldWidget.currentIndex) return;
    if (MediaQuery.disableAnimationsOf(context) ||
        (SearchHandoff.maybeOf(context)?.moving ?? false)) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0).ignore();
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IndexedStack(
    index: widget.currentIndex,
    children: [
      for (final (index, child) in widget.children.indexed)
        Offstage(
          offstage: index != widget.currentIndex,
          child: TickerMode(
            enabled: index == widget.currentIndex,
            child: ExcludeFocus(
              excluding: index != widget.currentIndex,
              // Around every tab, so opening one doesn't rebuild it.
              child: FadeTransition(
                opacity: index == widget.currentIndex
                    ? _curve
                    : kAlwaysCompleteAnimation,
                child: child,
              ),
            ),
          ),
        ),
    ],
  );
}
