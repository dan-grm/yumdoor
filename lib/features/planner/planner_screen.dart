import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/offline.dart';
import '../../app/platform_providers.dart';
import '../../design/components/buttons.dart';
import '../../design/components/filter_chips.dart';
import '../../design/design.dart';
import '../../domain/models/calendar_day.dart';
import '../../domain/models/meal_plan.dart';
import '../../domain/models/recipe_query.dart';
import '../../domain/services/week_plan.dart';
import '../../l10n/formatting.dart';
import '../../l10n/l10n.dart';
import '../common/failure_view.dart';
import '../common/loading_indicator.dart';
import '../common/offline_as_of.dart';
import '../common/offline_disabled.dart';
import '../common/recipe_image.dart';
import '../common/user_avatar.dart';
import '../recipe/recipe_screen.dart';
import '../search/search_location.dart';
import '../shell/app_shell.dart';
import 'plan_actions.dart';
import 'planner_providers.dart';
import 'week_labels.dart';
import 'week_shopping.dart';

/// The week planner (mockup 10-wochenplan): the days of one week with their
/// planned meals. Swiping sideways or the buttons browse the weeks.
///
/// A meal can be dragged to another day (after a long press on touch
/// screens), and its menu edits, moves or deletes it. Offline, all of that is
/// disabled.
///
/// It shows the week of [day], the current week if `null`. Browsing changes
/// the location ([planLocation]), so going to a day always shows its week,
/// even one shown before.
class PlannerScreen extends ConsumerStatefulWidget {
  const PlannerScreen({super.key, this.day});

  /// A day whose week to show.
  final CalendarDay? day;

  @override
  ConsumerState<PlannerScreen> createState() => _PlannerScreenState();
}

/// How long the next week takes to slide in.
const _weekSlide = Duration(milliseconds: 300);

/// The weeks are pages counted from this day; earlier ones can't be shown.
final _firstDay = CalendarDay(1900, 1, 1);

class _PlannerScreenState extends ConsumerState<PlannerScreen> {
  int? _firstWeekday;
  PageController? _pages;

  /// The first day of the week shown: while sliding, of the one that takes up
  /// more of the screen. The location follows once the week is in place.
  late CalendarDay _week;

  /// The week the location last stood for: `/plan` alone follows the clock.
  late CalendarDay _located;

  late final AppLifecycleListener _lifecycle;
  Timer? _midnight;

  /// How many slides to [_week] are going on; a new one ends the one before.
  var _slides = 0;

  /// With reduced motion: how far the finger has swiped.
  var _swiped = 0.0;

  CalendarDay get _today => CalendarDay.of(ref.read(clockProvider)());

  /// The first day of the week of [day], today if `null`.
  CalendarDay _weekOf(CalendarDay? day) =>
      _weekAt(_pageOf(startOfWeek(day ?? _today, _firstWeekday!)));

  int _pageOf(CalendarDay week) => math.max(
    0,
    week.differenceInDays(startOfWeek(_firstDay, _firstWeekday!)) ~/ daysInWeek,
  );

  CalendarDay _weekAt(int page) =>
      startOfWeek(_firstDay, _firstWeekday!).addDays(page * daysInWeek);

  @override
  void initState() {
    super.initState();
    // Timers don't run while the app is in the background.
    _lifecycle = AppLifecycleListener(onResume: _newDay);
    _awaitMidnight();
  }

  void _awaitMidnight() {
    final now = ref.read(clockProvider)();
    _midnight?.cancel();
    _midnight = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      _newDay,
    );
  }

  /// Today is another day, maybe in a new week.
  void _newDay() {
    setState(_locate);
    _awaitMidnight();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final firstWeekday = firstWeekdayOf(context);
    if (firstWeekday == _firstWeekday) return;
    _firstWeekday = firstWeekday;
    _located = _week = _weekOf(widget.day);
    if (_pages == null) {
      _pages = PageController(initialPage: _pageOf(_week));
    } else {
      // Another language, whose weeks start on another day.
      _slideAfterFrame(animate: false);
    }
  }

  @override
  void didUpdateWidget(PlannerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _locate();
  }

  /// Goes to the week of the location if that is another one now.
  void _locate() {
    final week = _weekOf(widget.day);
    if (week == _located) return;
    _located = week;
    if (week == _week) return;
    final adjacent = week.differenceInDays(_week).abs() == daysInWeek;
    _week = week;
    _slideAfterFrame(animate: adjacent);
  }

  @override
  void dispose() {
    _midnight?.cancel();
    _lifecycle.dispose();
    _pages?.dispose();
    super.dispose();
  }

  /// Scrolling reports back at once, which isn't allowed while building.
  void _slideAfterFrame({required bool animate}) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_slide(animate: animate));
      });

  /// Brings the page of [_week] in place.
  Future<void> _slide({required bool animate}) async {
    final pages = _pages!;
    final page = _pageOf(_week);
    if (!pages.hasClients) return;
    if (!animate || MediaQuery.disableAnimationsOf(context)) {
      pages.jumpToPage(page);
      return;
    }
    _slides++;
    // Ends early if the user swipes meanwhile.
    await pages.animateToPage(
      page,
      duration: _weekSlide,
      curve: Curves.easeOut,
    );
    _slides--;
  }

  /// Shows [week] and puts it in the location.
  void _show(CalendarDay week) {
    if (week != _week) {
      final adjacent = week.differenceInDays(_week).abs() == daysInWeek;
      setState(() => _week = week);
      unawaited(_slide(animate: adjacent));
    }
    context.go(plannerLocation(context, week, _today));
  }

  void _pageChanged(int page) {
    // Sliding on its own passes other weeks; they aren't meant.
    if (_slides == 0) setState(() => _week = _weekAt(page));
  }

  /// A week is in place, after a swipe or sliding on its own.
  bool _settled(ScrollEndNotification notification) {
    if (notification.depth != 0) return false;
    void follow() {
      final page = _pages!.hasClients ? _pages!.page : null;
      // Between two pages, it goes on.
      if (!mounted || page == null || (page - page.round()).abs() > 0.01) {
        return;
      }
      final week = _weekAt(page.round());
      if (week != _week) setState(() => _week = week);
      if (week != _weekOf(widget.day)) {
        context.go(plannerLocation(context, week, _today));
      }
    }

    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) => follow());
    } else {
      follow();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final today = CalendarDay.of(ref.watch(clockProvider)());
    final thisWeek = _weekOf(today);
    final start = _week;
    final previous = start.addDays(-daysInWeek);
    final next = start.addDays(daysInWeek);

    // The weeks next to it load as soon as it is there, to swipe to.
    if (ref.watch(weekPlansProvider(start).select((plans) => plans.hasValue))) {
      for (final week in [previous, next]) {
        ref.watch(weekPlansProvider(week).select((_) => null));
      }
    }

    final still = MediaQuery.disableAnimationsOf(context);
    Widget pages = NotificationListener<ScrollEndNotification>(
      onNotification: _settled,
      child: PageView.builder(
        controller: _pages,
        onPageChanged: _pageChanged,
        physics: still ? const NeverScrollableScrollPhysics() : null,
        itemBuilder: (context, page) {
          final week = _weekAt(page);
          return _Week(
            key: ValueKey(week),
            start: week,
            isShown: week == start,
          );
        },
      ),
    );
    if (still) {
      // The next week is just there.
      pages = GestureDetector(
        excludeFromSemantics: true,
        onHorizontalDragStart: (_) => _swiped = 0,
        onHorizontalDragUpdate: (details) => _swiped += details.delta.dx,
        onHorizontalDragEnd: (details) {
          final velocity = details.primaryVelocity ?? 0;
          final flung =
              velocity.abs() > kMinFlingVelocity * 4 &&
              velocity.sign == _swiped.sign;
          if (!flung && _swiped.abs() < t.sizeTouch * 2) return;
          _show(_swiped < 0 ? next : previous);
        },
        child: pages,
      );
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(t.space5, t.space3, t.space5, 0),
              child: Semantics(
                header: true,
                child: Text(
                  l10n.navPlanTitle,
                  style: t.titleL.copyWith(color: t.ink),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(t.space5, t.space3, t.space5, 0),
              child: _WeekBar(
                start: start,
                today: today,
                isCurrent: start == thisWeek,
                onPrevious: () => _show(previous),
                onNext: () => _show(next),
                onCurrent: () => _show(thisWeek),
              ),
            ),
            _HouseholdBar(
              onlyMine: ref.watch(plannerOnlyMineProvider),
              onChanged: ref.read(plannerOnlyMineProvider.notifier).set,
            ),
            Expanded(
              child: Stack(
                children: [
                  pages,
                  // Swipes from the edges are the system's, to go back.
                  for (final right in [false, true])
                    Positioned(
                      top: 0,
                      bottom: 0,
                      left: right ? null : 0,
                      right: right ? 0 : null,
                      width: t.space6,
                      // Above the pages, so it takes a swipe before them.
                      // Taps and scrolling go through.
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        excludeFromSemantics: true,
                        supportedDevices: const {PointerDeviceKind.touch},
                        onHorizontalDragStart: (_) {},
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The week from [start]: its days and what they need from the shop.
class _Week extends ConsumerWidget {
  const _Week({super.key, required this.start, required this.isShown});

  final CalendarDay start;

  /// Whether it is the week shown, not one that slides in or out.
  final bool isShown;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final today = CalendarDay.of(ref.watch(clockProvider)());

    /// Loads the week again, for pull to refresh.
    Future<void> refresh() async {
      ref
        ..invalidate(weekPlansProvider(start))
        ..invalidate(userPicturesProvider);
      try {
        await ref.read(weekPlansProvider(start).future);
      } on Object {
        // The screen shows the failure.
      }
    }

    final plans = ref.watch(weekPlansProvider(start));
    final pending = ref.watch(pendingPlansProvider);
    final offline = ref.watch(isOfflineProvider);
    final onlyMine = ref.watch(plannerOnlyMineProvider);
    final people = ref.watch(plannerPeopleProvider).value;
    final me = people?.me;
    final names = people?.names ?? const <int, String>{};
    final end = start.addDays(daysInWeek - 1);

    // Kept for after awaits: the screen may be gone by then.
    final container = ProviderScope.containerOf(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);

    /// Moves [plan] to start on [day], showing it there at once. A failure
    /// puts it back and says why; with [confirm], so does success.
    Future<void> move(
      MealPlan plan,
      CalendarDay day, {
      bool confirm = false,
    }) async {
      final pending = container.read(pendingPlansProvider.notifier);
      if (pending.isPending(plan.id)) return;
      final failure = await pending.move(plan, day, shown: start);
      if (failure == null && !confirm) return;
      showPlannerMessage(
        messenger,
        (context) => switch (failure) {
          null => context.l10n.planMoved(dayLabel(context, day)),
          final failure => context.l10n.planMoveFailed(
            failureMessage(context, failure),
          ),
        },
        failed: failure != null,
      );
    }

    // A week from the offline cache is read-only too, even when a request
    // only timed out and the app doesn't count as offline.
    final actions = offline || plans.value?.cachedAt != null
        ? null
        : _PlanActions(
            move: move,
            edit: (plan) => showEditPlanSheet(context, plan, shown: start),
            pickDay: (plan) async {
              final day = await showMovePlanSheet(context, plan);
              if (day != null) await move(plan, day, confirm: true);
            },
            delete: (plan) => confirmAndDeletePlan(context, plan, shown: start),
            add: (day) =>
                context.push(pickRecipeLocation(const RecipeQuery(), day)),
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (plans case AsyncData(
          value: MealPlanList(:final cachedAt?),
          isLoading: false,
        ))
          Padding(
            padding: EdgeInsets.fromLTRB(t.space5, t.space2, t.space5, 0),
            child: OfflineAsOf(
              cachedAt: cachedAt,
              now: ref.watch(clockProvider)(),
            ),
          ),
        SizedBox(height: t.space3),
        Expanded(
          child: switch (plans) {
            AsyncData(:final value) => _Days(
              start: start,
              isShown: isShown,
              today: today,
              plans: [
                for (final loaded in value.plans)
                  if ((pending.containsKey(loaded.id)
                          ? pending[loaded.id]
                          : loaded)
                      case final plan?
                      when (!onlyMine || me == null || plan.createdBy == me) &&
                          !plan.toDay.isBefore(start) &&
                          !plan.fromDay.isAfter(end))
                    plan,
              ],
              actions: actions,
              pending: pending.keys.toSet(),
              me: me,
              names: names,
              onRefresh: refresh,
            ),
            AsyncError(:final error) => FailureView(
              error: error,
              onRetry: () => ref.invalidate(weekPlansProvider(start)),
            ),
            _ => const LoadingIndicator(),
          },
        ),
        if (plans.hasValue)
          WeekShoppingCard(key: ValueKey(start), start: start),
      ],
    );
  }
}

/// The text scale from which the planner's header stacks its parts.
const _largeText = 1.3;

/// The note that plans are shared with the household, and the choice between
/// all plans and the current user's own.
class _HouseholdBar extends StatelessWidget {
  const _HouseholdBar({required this.onlyMine, required this.onChanged});

  final bool onlyMine;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final note = Text(
      l10n.planSharedWithHousehold,
      style: t.caption.copyWith(color: t.inkMuted),
    );
    final filter = Wrap(
      spacing: t.space2,
      children: [
        ChoiceFilterChip(
          label: l10n.planFilterAll,
          selected: !onlyMine,
          onSelected: () => onChanged(false),
        ),
        ChoiceFilterChip(
          label: l10n.planFilterMine,
          selected: onlyMine,
          onSelected: () => onChanged(true),
        ),
      ],
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(t.space5, t.space2, t.space5, 0),
      // Large text leaves no room for both side by side.
      child: MediaQuery.textScalerOf(context).scale(1) > _largeText
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [note, filter],
            )
          : Row(
              children: [
                Expanded(child: note),
                filter,
              ],
            ),
    );
  }
}

/// The date range with the buttons for the weeks before and after.
class _WeekBar extends StatelessWidget {
  const _WeekBar({
    required this.start,
    required this.today,
    required this.isCurrent,
    required this.onPrevious,
    required this.onNext,
    required this.onCurrent,
  });

  final CalendarDay start;
  final CalendarDay today;
  final bool isCurrent;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onCurrent;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final range = weekRangeLabel(context, start, today);
    return Row(
      children: [
        RoundIconButton(
          icon: Icons.chevron_left_rounded,
          label: l10n.planWeekPrevious,
          onPressed: onPrevious,
        ),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                liveRegion: true,
                child: Text(
                  range,
                  textAlign: TextAlign.center,
                  style: t.titleS.copyWith(color: t.ink),
                ),
              ),
              if (isCurrent)
                Text(
                  l10n.planThisWeek,
                  style: t.caption.copyWith(color: t.inkMuted),
                )
              else
                PillButton(
                  label: l10n.planBackToThisWeek,
                  onPressed: onCurrent,
                  kind: PillButtonKind.secondary,
                  compact: true,
                ),
            ],
          ),
        ),
        RoundIconButton(
          icon: Icons.chevron_right_rounded,
          label: l10n.planWeekNext,
          onPressed: onNext,
        ),
      ],
    );
  }
}

/// The seven days from [start], with the [plans] on each.
class _Days extends StatefulWidget {
  const _Days({
    required this.start,
    required this.isShown,
    required this.today,
    required this.plans,
    required this.me,
    required this.names,
    required this.actions,
    required this.pending,
    required this.onRefresh,
  });

  final CalendarDay start;
  final bool isShown;
  final CalendarDay today;
  final List<MealPlan> plans;

  /// What can be done with the plans, `null` while offline.
  final _PlanActions? actions;

  /// The ids of plans with a change pending, which get no new ones.
  final Set<int> pending;

  /// The current user's id and the users' names, to mark the meals of others.
  final int? me;
  final Map<int, String> names;
  final Future<void> Function() onRefresh;

  @override
  State<_Days> createState() => _DaysState();
}

class _DaysState extends State<_Days> {
  /// Used if there is no [PrimaryScrollController] or the week isn't shown:
  /// the primary one takes a single list (tapping the status bar on iOS
  /// scrolls it up).
  final _ownController = ScrollController();
  final _listKey = GlobalKey();
  late final _autoScroll = _AutoScroll(_listKey);

  @override
  void dispose() {
    _autoScroll.stop();
    _ownController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final _Days(
      :start,
      :today,
      :plans,
      :me,
      :names,
      :actions,
      :pending,
      :onRefresh,
    ) = widget;
    final primary = PrimaryScrollController.maybeOf(context);
    final controller = widget.isShown && primary != null
        ? primary
        : _ownController;
    _autoScroll
      ..controller = controller
      ..edge = t.sizeTouch
      ..step = t.space2;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: t.sizeWide),
          // Follows the finger from here, not from the dragged card: the
          // list disposes rows that scroll far enough away, that one too.
          child: Listener(
            onPointerMove: _autoScroll.update,
            onPointerUp: _autoScroll.lifted,
            onPointerCancel: _autoScroll.lifted,
            child: ListView(
              key: _listKey,
              controller: controller,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(t.space5, 0, t.space5, t.space5),
              children: [
                if (plans.isEmpty)
                  Padding(
                    padding: EdgeInsets.only(bottom: t.space3),
                    child: Text(
                      l10n.planEmptyWeek,
                      style: t.body.copyWith(color: t.inkMuted),
                    ),
                  ),
                for (var i = 0; i < daysInWeek; i++)
                  Padding(
                    padding: EdgeInsets.only(bottom: t.space2),
                    child: _DayRow(
                      day: start.addDays(i),
                      isToday: start.addDays(i) == today,
                      plans: plansOnDay(plans, start.addDays(i)),
                      me: me,
                      names: names,
                      actions: actions,
                      pending: pending,
                      autoScroll: _autoScroll,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Scrolls the planner while a dragged plan is held near its top or bottom
/// edge, so that every day can be reached: a drag can't scroll by itself.
///
/// [start] it when a drag starts; the list's pointer events then [update] it
/// until the dragging pointer is [lifted]. After each scroll, the drag is
/// told the pointer moved (by nothing), so that the day under it, not the
/// one under it before scrolling, takes the plan.
class _AutoScroll {
  _AutoScroll(this._listKey);

  final GlobalKey _listKey;

  /// The list's.
  ScrollController? controller;

  /// How close to an edge scrolling starts, and how far each frame goes.
  double edge = 0;
  double step = 0;

  Timer? _timer;
  double _speed = 0;

  /// The pointer that drags, `null` while nothing is dragged.
  int? _pointer;

  /// Where [_pointer] last moved.
  PointerMoveEvent? _last;

  /// A plan is being dragged by [pointer].
  void start(int pointer) {
    stop();
    _pointer = pointer;
  }

  /// A pointer moved.
  void update(PointerMoveEvent event) {
    if (event.pointer != _pointer || event.synthesized) return;
    _last = event;
    final position = event.position;
    final box = _listKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final y = box.globalToLocal(position).dy;
    _speed = y < edge
        ? -step
        : y > box.size.height - edge
        ? step
        : 0;
    if (_speed == 0) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    _timer ??= Timer.periodic(const Duration(milliseconds: 16), (_) {
      final controller = this.controller;
      if (controller == null || !controller.hasClients) return stop();
      final scroll = controller.position;
      final to = (scroll.pixels + _speed).clamp(
        scroll.minScrollExtent,
        scroll.maxScrollExtent,
      );
      if (to == scroll.pixels) {
        // At the end; the next move starts it again.
        _timer?.cancel();
        _timer = null;
        return;
      }
      controller.jumpTo(to);
      if (_last case final last?) {
        GestureBinding.instance.handlePointerEvent(
          last.copyWith(delta: Offset.zero, synthesized: true),
        );
      }
    });
  }

  /// A pointer was lifted or cancelled; if it drags, the drag ends.
  void lifted(PointerEvent event) {
    if (event.pointer == _pointer) stop();
  }

  /// The drag ended.
  void stop() {
    _pointer = null;
    _last = null;
    _timer?.cancel();
    _timer = null;
  }
}

/// What the planner can do with a plan; see [PlannerScreen].
class _PlanActions {
  const _PlanActions({
    required this.move,
    required this.edit,
    required this.pickDay,
    required this.delete,
    required this.add,
  });

  /// Opens the search to pick a recipe for the day.
  final void Function(CalendarDay day) add;

  /// Moves the plan to start on the day.
  final Future<void> Function(MealPlan plan, CalendarDay day) move;

  /// Opens the edit sheet.
  final void Function(MealPlan plan) edit;

  /// Asks for another day and moves the plan there.
  final void Function(MealPlan plan) pickDay;

  /// Asks and deletes the plan.
  final void Function(MealPlan plan) delete;
}

/// A plan being dragged, from the [day] it was picked up on: a plan of
/// several days is on each of them.
typedef _PlanDrag = ({MealPlan plan, CalendarDay day});

/// One day of the planner. While a plan is dragged over it, it says "Hier
/// ablegen" and takes the plan: the day it was picked up on moves here, and
/// the rest of a plan of several days moves with it.
class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.day,
    required this.isToday,
    required this.plans,
    required this.me,
    required this.names,
    required this.actions,
    required this.pending,
    required this.autoScroll,
  });

  final CalendarDay day;
  final bool isToday;
  final List<MealPlan> plans;
  final int? me;
  final Map<int, String> names;
  final _PlanActions? actions;
  final Set<int> pending;
  final _AutoScroll autoScroll;

  /// The first day of the dragged plan if dropped here.
  CalendarDay _newStart(_PlanDrag drag) =>
      drag.plan.fromDay.addDays(day.differenceInDays(drag.day));

  @override
  Widget build(BuildContext context) => DragTarget<_PlanDrag>(
    onWillAcceptWithDetails: (details) =>
        actions != null && _newStart(details.data) != details.data.plan.fromDay,
    onAcceptWithDetails: (details) =>
        actions?.move(details.data.plan, _newStart(details.data)),
    builder: (context, candidates, rejected) =>
        _build(context, hovered: candidates.isNotEmpty),
  );

  Widget _build(BuildContext context, {required bool hovered}) {
    final t = context.tokens;
    final l10n = context.l10n;
    final format = LocaleFormat.of(context);
    final date = day.atLocalTime();
    final name = dayLabel(context, day);
    final label = isToday ? l10n.planToday(name) : name;
    final add = actions == null ? null : () => actions!.add(day);
    final row = Row(
      crossAxisAlignment: plans.isEmpty
          ? CrossAxisAlignment.stretch
          : CrossAxisAlignment.start,
      children: [
        SizedBox(
          // As wide as the add button's tap area, also without it, so that
          // all days line up.
          width: kMinInteractiveDimension,
          child: Column(
            children: [
              Semantics(
                label: label,
                excludeSemantics: true,
                container: true,
                child: _DayLabel(
                  weekday: format.weekdayShort(date),
                  number: format.integer(day.day),
                  isToday: isToday,
                ),
              ),
              // Days without meals have the placeholder instead. Under the
              // date, where the cards leave room.
              if (plans.isNotEmpty && add != null)
                RoundIconButton(
                  icon: Icons.add_rounded,
                  label: l10n.planAddRecipe,
                  onPressed: add,
                ),
            ],
          ),
        ),
        SizedBox(width: t.space3),
        Expanded(
          // "Hier ablegen" covers the day instead of adding to it: a day
          // that changes its height would move the others under the finger.
          // It starts at the top edge of the day's block.
          child: Padding(
            padding: EdgeInsets.only(top: _DayLabel.inset(t)),
            child: Stack(
              fit: plans.isEmpty ? StackFit.expand : StackFit.loose,
              children: [
                plans.isEmpty
                    ? _EmptyDay(onAdd: add)
                    : Column(
                        children: [
                          for (final (i, plan) in plans.indexed) ...[
                            if (i > 0) SizedBox(height: t.space2),
                            _PlanCard(
                              key: ValueKey(plan.id),
                              plan: plan,
                              day: day,
                              plannedBy: me == null || plan.createdBy == me
                                  ? null
                                  : names[plan.createdBy] ?? '',
                              actions: pending.contains(plan.id)
                                  ? null
                                  : actions,
                              autoScroll: autoScroll,
                              offline: actions == null,
                            ),
                          ],
                        ],
                      ),
                if (hovered) const Positioned.fill(child: _DropHere()),
              ],
            ),
          ),
        ),
      ],
    );
    // An empty day's button is as tall as the day's block.
    return plans.isEmpty ? IntrinsicHeight(child: row) : row;
  }
}

class _DayLabel extends StatelessWidget {
  const _DayLabel({
    required this.weekday,
    required this.number,
    required this.isToday,
  });

  final String weekday;
  final String number;
  final bool isToday;

  /// The space above the block.
  static double inset(YumdoorTokens t) => t.space1;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return SizedBox(
      width: context.tokens.sizeTouch,
      child: Padding(
        padding: EdgeInsets.only(top: inset(t)),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: isToday ? t.sage : Colors.transparent,
            borderRadius: BorderRadius.circular(t.radiusM),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: t.space1),
            child: Column(
              children: [
                Text(
                  weekday,
                  style: t.caption.copyWith(
                    color: isToday ? t.onSage : t.inkMuted,
                  ),
                ),
                Text(
                  number,
                  style: t.titleS.copyWith(color: isToday ? t.onSage : t.ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A day without meals: a button that opens the search to pick a recipe for
/// it, disabled while offline.
class _EmptyDay extends StatelessWidget {
  const _EmptyDay({required this.onAdd});

  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final label = context.l10n.planAddRecipe;
    return Semantics(
      button: true,
      enabled: onAdd != null,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onAdd,
        borderRadius: BorderRadius.circular(t.radiusM),
        child: Container(
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(horizontal: t.space2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(t.radiusM),
            border: Border.all(color: t.line),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: t.label.copyWith(color: onAdd == null ? t.inkMuted : t.ink),
          ),
        ),
      ),
    );
  }
}

/// Where a dragged plan lands: "Hier ablegen".
class _DropHere extends StatelessWidget {
  const _DropHere();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: t.sageSoft,
        borderRadius: BorderRadius.circular(t.radiusM),
        border: Border.all(color: t.sage, width: t.space1 / 2),
      ),
      child: Text(
        context.l10n.planDropHere,
        style: t.label.copyWith(color: t.sage),
      ),
    );
  }
}

/// Tells which pointer started a drag: [_PlanDraggable]'s recognizers call
/// it with the pointer before the drag starts.
typedef _DragPointerCallback = void Function(int pointer);

/// Wraps [onStart] so that [onPointer] learns the pointer of a drag first.
/// [pointers] maps where pointers went down to their ids; a drag starts at
/// the position its pointer went down.
GestureMultiDragStartCallback _reportingPointer(
  GestureMultiDragStartCallback onStart,
  Map<Offset, int> pointers,
  _DragPointerCallback onPointer,
) => (position) {
  final pointer = pointers.remove(position);
  final drag = onStart(position);
  if (drag != null && pointer != null) onPointer(pointer);
  return drag;
};

/// A [Draggable] for a mouse or trackpad: dragging starts once the pointer
/// moved as far as a finger must, so that a click with a little wobble stays
/// a click.
class _PointerDraggable<T extends Object> extends Draggable<T> {
  const _PointerDraggable({
    required super.child,
    required super.feedback,
    required this.onPointer,
    super.data,
    super.childWhenDragging,
    super.maxSimultaneousDrags,
    super.onDragEnd,
  });

  final _DragPointerCallback onPointer;

  @override
  MultiDragGestureRecognizer createRecognizer(
    GestureMultiDragStartCallback onStart,
  ) {
    final pointers = <Offset, int>{};
    return _SlopDragRecognizer(pointers)
      ..onStart = _reportingPointer(onStart, pointers, onPointer);
  }
}

class _SlopDragRecognizer extends MultiDragGestureRecognizer {
  _SlopDragRecognizer(this._pointers)
    : super(
        debugOwner: null,
        supportedDevices: const {
          PointerDeviceKind.mouse,
          PointerDeviceKind.trackpad,
        },
      );

  final Map<Offset, int> _pointers;

  @override
  MultiDragPointerState createNewPointerState(PointerDownEvent event) {
    // Taps and swipes leave theirs behind; a drag starts from the latest.
    if (_pointers.length > 8) _pointers.clear();
    _pointers[event.position] = event.pointer;
    return _SlopPointerState(event.position, event.kind, gestureSettings);
  }

  @override
  String get debugDescription => 'multidrag after touch slop';
}

class _SlopPointerState extends MultiDragPointerState {
  _SlopPointerState(super.initialPosition, super.kind, super.gestureSettings);

  @override
  void checkForResolutionAfterMove() {
    if (pendingDelta!.distance > kTouchSlop) {
      resolve(GestureDisposition.accepted);
    }
  }

  @override
  void accepted(GestureMultiDragStartCallback starter) {
    starter(initialPosition);
  }
}

/// A [Draggable] for fingers and pens: dragging starts after a long press,
/// so that swiping still scrolls. By input device, not platform: a laptop
/// can have a touch screen.
class _TouchDraggable<T extends Object> extends LongPressDraggable<T> {
  const _TouchDraggable({
    required super.child,
    required super.feedback,
    required this.onPointer,
    super.data,
    super.childWhenDragging,
    super.maxSimultaneousDrags,
    super.onDragEnd,
  });

  final _DragPointerCallback onPointer;

  @override
  DelayedMultiDragGestureRecognizer createRecognizer(
    GestureMultiDragStartCallback onStart,
  ) {
    final pointers = <Offset, int>{};
    return _ReportingDelayedRecognizer(pointers)
      ..onStart = _reportingPointer(
        (position) {
          final drag = onStart(position);
          if (drag != null) HapticFeedback.selectionClick();
          return drag;
        },
        pointers,
        onPointer,
      );
  }
}

class _ReportingDelayedRecognizer extends DelayedMultiDragGestureRecognizer {
  _ReportingDelayedRecognizer(this._pointers)
    : super(
        supportedDevices: const {
          PointerDeviceKind.touch,
          PointerDeviceKind.stylus,
          PointerDeviceKind.invertedStylus,
          PointerDeviceKind.unknown,
        },
      );

  final Map<Offset, int> _pointers;

  @override
  MultiDragPointerState createNewPointerState(PointerDownEvent event) {
    // Taps and swipes leave theirs behind; a drag starts from the latest.
    if (_pointers.length > 8) _pointers.clear();
    _pointers[event.position] = event.pointer;
    return super.createNewPointerState(event);
  }
}

/// One planned meal on [day], with its menu. Opens its recipe, for the
/// planned servings, if it has one.
/// Unless [actions] is `null` (offline, or a change of it is pending), it can
/// be dragged to another day.
class _PlanCard extends StatelessWidget {
  const _PlanCard({
    super.key,
    required this.plan,
    required this.day,
    this.plannedBy,
    required this.actions,
    required this.autoScroll,
    required this.offline,
  });

  final MealPlan plan;
  final CalendarDay day;
  final _AutoScroll autoScroll;

  /// Offline, a long press says why the plan can't be moved.
  final bool offline;

  /// The name of the household member who planned it, empty if unknown;
  /// `null` for the current user's own plans.
  final String? plannedBy;
  final _PlanActions? actions;

  @override
  Widget build(BuildContext context) {
    final card = GestureDetector(
      onLongPress: offline
          ? () => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(context.l10n.offlineWriteDisabled)),
            )
          : null,
      child: _PlanTile(plan: plan, plannedBy: plannedBy, actions: actions),
    );
    // The same widgets with and without actions, so the card keeps its state
    // (and its image) when a change of it is pending.
    final drags = actions == null ? 0 : 1;
    return LayoutBuilder(
      builder: (context, constraints) {
        final _PlanDrag data = (plan: plan, day: day);
        // In the overlay, as wide as the card.
        final feedback = SizedBox(
          width: constraints.maxWidth,
          child: _PlanTile(
            plan: plan,
            plannedBy: plannedBy,
            actions: actions,
            lifted: true,
          ),
        );
        final placeholder = Opacity(opacity: 0.4, child: card);
        return _TouchDraggable<_PlanDrag>(
          data: data,
          feedback: feedback,
          childWhenDragging: placeholder,
          maxSimultaneousDrags: drags,
          onPointer: autoScroll.start,
          onDragEnd: (_) => autoScroll.stop(),
          child: _PointerDraggable<_PlanDrag>(
            data: data,
            feedback: feedback,
            childWhenDragging: placeholder,
            maxSimultaneousDrags: drags,
            onPointer: autoScroll.start,
            onDragEnd: (_) => autoScroll.stop(),
            child: card,
          ),
        );
      },
    );
  }
}

/// What can be done with a plan, in its menu.
enum _PlanAction { edit, move, delete }

/// The look of a [_PlanCard]: [lifted] while it is dragged.
class _PlanTile extends StatelessWidget {
  const _PlanTile({
    required this.plan,
    required this.plannedBy,
    required this.actions,
    this.lifted = false,
  });

  final MealPlan plan;
  final String? plannedBy;
  final _PlanActions? actions;
  final bool lifted;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final recipe = plan.recipe;
    final meal = l10n.planMealLine(
      plan.mealType.name,
      LocaleFormat.of(context).amount(plan.servings),
    );
    final placeholder = Center(
      child: Icon(
        recipe == null ? Icons.edit_note_rounded : Icons.soup_kitchen_outlined,
        size: t.titleS.fontSize,
        color: t.sage,
      ),
    );
    final actions = this.actions;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(t.radiusM),
      side: lifted
          ? BorderSide(color: t.sage, width: t.space1 / 2)
          : BorderSide(color: t.line),
    );
    final material = Material(
      color: t.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: recipe == null
            ? null
            : () => context.push(
                recipeLocation(recipe.id, servings: plan.wholeServings),
              ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: t.sizeTouch + t.space3),
          child: Padding(
            padding: EdgeInsets.all(t.space2),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(t.radiusS),
                  child: SizedBox.square(
                    dimension: t.sizeTouch,
                    child: ColoredBox(
                      color: t.sageSoft,
                      child: RecipeImage(
                        url: recipe?.image,
                        placeholder: placeholder,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: t.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        meal,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.caption.copyWith(color: t.inkMuted),
                      ),
                      Text(
                        plan.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.label.copyWith(color: t.ink),
                      ),
                      if (plannedBy case final name?)
                        Row(
                          spacing: t.space1,
                          children: [
                            UserAvatar(
                              userId: plan.createdBy,
                              name: name,
                              size: t.space5,
                            ),
                            Expanded(
                              child: Text(
                                name.isEmpty
                                    ? l10n.planPlannedByOther
                                    : l10n.planPlannedBy(name),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.caption.copyWith(color: t.inkMuted),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                OfflineDisabled(
                  builder: (context, enabled) => PopupMenuButton<_PlanAction>(
                    enabled: enabled && actions != null,
                    tooltip: l10n.planMealMenu(plan.label),
                    icon: const Icon(Icons.more_vert_rounded),
                    iconColor: t.inkMuted,
                    onSelected: (action) => switch (action) {
                      _PlanAction.edit => actions?.edit(plan),
                      _PlanAction.move => actions?.pickDay(plan),
                      _PlanAction.delete => actions?.delete(plan),
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: _PlanAction.edit,
                        child: Text(l10n.planEdit),
                      ),
                      PopupMenuItem(
                        value: _PlanAction.move,
                        child: Text(l10n.planMove),
                      ),
                      PopupMenuItem(
                        value: _PlanAction.delete,
                        child: Text(
                          l10n.planDelete,
                          style: TextStyle(color: t.danger),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!lifted) return material;
    return DecoratedBox(
      decoration: ShapeDecoration(shape: shape, shadows: t.shadowLift),
      child: material,
    );
  }
}
