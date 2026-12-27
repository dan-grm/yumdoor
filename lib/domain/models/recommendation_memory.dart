import 'dart:convert';

import 'calendar_day.dart';

/// What this device remembers about the suggestions it made, per recipe and
/// day, so that a recipe that keeps being suggested but never opened takes a
/// break, and the user can skip suggestions. It is kept on the device only
/// and never sent anywhere.
///
/// Immutable: every change returns a new memory, or this one if nothing
/// changed.
///
/// **Fatigue:** a recipe shown on at least [fatigueShownDays] different days
/// within [fatigueWindowDays] days, and not opened in that time, is paused
/// for [fatiguePauseDays] days, starting the day after it was shown for the
/// last of those days (so a list shown today doesn't lose it). Opening or
/// cooking it ([recordOpened]) ends the pause. Days shown before an opening
/// or before the end of a pause no longer count.
class RecommendationMemory {
  /// Remembers nothing.
  const RecommendationMemory.empty() : _recipes = const {};

  const RecommendationMemory._(this._recipes);

  final Map<int, _Entry> _recipes;

  /// On how many different days a recipe has to be shown, within
  /// [fatigueWindowDays], to be paused.
  static const fatigueShownDays = 3;

  /// How many days, up to and including the day shown, count for
  /// [fatigueShownDays].
  static const fatigueWindowDays = 14;

  /// How many days a tired recipe is paused.
  static const fatiguePauseDays = 7;

  /// How many days back the memory keeps what it recorded ([prune]).
  /// "Nicht mehr vorschlagen" is kept until undone.
  static const retentionDays = 60;

  /// Whether nothing is remembered.
  bool get isEmpty => _recipes.isEmpty;

  /// Remembers that [recipeId] was shown as a suggestion on [day]. Does
  /// nothing if it was shown on [day] already.
  RecommendationMemory recordShown(int recipeId, CalendarDay day) {
    final entry = _recipes[recipeId] ?? const _Entry();
    if (entry.shown.contains(day)) return this;
    final shown = [...entry.shown, day]..sort();
    var pausedFrom = entry.pausedFrom;
    final pauseEnd = entry.pauseEnd;
    final pausePending = pausedFrom != null && day.isBefore(pausedFrom);
    if (!pausePending && !entry.isPausedOn(day)) {
      final counted = shown.where(
        (d) =>
            !d.isAfter(day) &&
            day.differenceInDays(d) < fatigueWindowDays &&
            (entry.opened == null || d.isAfter(entry.opened!)) &&
            (pauseEnd == null || !d.isBefore(pauseEnd)),
      );
      if (counted.length >= fatigueShownDays) pausedFrom = day.addDays(1);
    }
    return _with(
      recipeId,
      entry.copyWith(shown: shown, pausedFrom: pausedFrom),
    );
  }

  /// Remembers that [recipeId] was opened (from a suggestion or anywhere
  /// else) or cooked on [day]: ends its pause, and the days it was shown up
  /// to [day] no longer count for one.
  RecommendationMemory recordOpened(int recipeId, CalendarDay day) {
    final entry = _recipes[recipeId] ?? const _Entry();
    final opened = entry.opened == null || day.isAfter(entry.opened!)
        ? day
        : entry.opened;
    return _with(recipeId, entry.copyWith(opened: opened, pausedFrom: null));
  }

  /// "Heute nicht": hides [recipeId] for the rest of [day].
  RecommendationMemory skipToday(int recipeId, CalendarDay day) => _with(
    recipeId,
    (_recipes[recipeId] ?? const _Entry()).copyWith(skipped: day),
  );

  /// Takes back [skipToday].
  RecommendationMemory undoSkip(int recipeId) => switch (_recipes[recipeId]) {
    final entry? => _with(recipeId, entry.copyWith(skipped: null)),
    null => this,
  };

  /// "Nicht mehr vorschlagen": hides [recipeId] until [unblock]. [name] is
  /// kept to list the recipe in the settings without asking the server.
  RecommendationMemory block(int recipeId, {String? name}) => _with(
    recipeId,
    (_recipes[recipeId] ?? const _Entry()).copyWith(
      blocked: true,
      blockedName: name ?? _recipes[recipeId]?.blockedName,
    ),
  );

  /// Takes back [block].
  RecommendationMemory unblock(int recipeId) => switch (_recipes[recipeId]) {
    final entry? => _with(
      recipeId,
      entry.copyWith(blocked: false, blockedName: null),
    ),
    null => this,
  };

  /// Forgets everything: blocked recipes, skips, pauses and what was shown.
  RecommendationMemory clear() => const RecommendationMemory.empty();

  /// The name [block] was given for [recipeId], if any.
  String? blockedName(int recipeId) => _recipes[recipeId]?.blockedName;

  /// Whether [recipeId] is paused for fatigue on [day].
  bool isPaused(int recipeId, CalendarDay day) =>
      _recipes[recipeId]?.isPausedOn(day) ?? false;

  /// Whether [recipeId] is not to be suggested on [day]: paused, skipped
  /// for [day] or blocked.
  bool isHidden(int recipeId, CalendarDay day) =>
      _recipes[recipeId]?.isHiddenOn(day) ?? false;

  /// The recipes not to suggest on [day] ([isHidden]).
  Set<int> hiddenOn(CalendarDay day) => {
    for (final MapEntry(key: id, value: entry) in _recipes.entries)
      if (entry.isHiddenOn(day)) id,
  };

  /// The recipes the user doesn't want to see suggested on [day]: skipped for
  /// it or blocked, but not those that only take a break.
  Set<int> rejectedOn(CalendarDay day) => {
    for (final MapEntry(key: id, value: entry) in _recipes.entries)
      if (entry.blocked || entry.skipped == day) id,
  };

  /// The recipes the user doesn't want suggested any more ([block]).
  Set<int> get blocked => {
    for (final MapEntry(key: id, value: entry) in _recipes.entries)
      if (entry.blocked) id,
  };

  /// The days [recipeId] was shown on, oldest first.
  List<CalendarDay> shownDays(int recipeId) =>
      List.unmodifiable(_recipes[recipeId]?.shown ?? const <CalendarDay>[]);

  /// Forgets what is older than [retentionDays] before [today], skips of
  /// earlier days and recipes with nothing left to remember. Blocked recipes
  /// are kept.
  RecommendationMemory prune(CalendarDay today) {
    final oldest = today.addDays(-retentionDays);
    bool old(CalendarDay? day) => day != null && day.isBefore(oldest);
    final pruned = <int, _Entry>{};
    for (final MapEntry(key: id, value: entry) in _recipes.entries) {
      final kept = _Entry(
        shown: [
          for (final day in entry.shown)
            if (!old(day)) day,
        ],
        opened: old(entry.opened) ? null : entry.opened,
        pausedFrom: old(entry.pauseEnd) ? null : entry.pausedFrom,
        skipped: entry.skipped == null || entry.skipped!.isBefore(today)
            ? null
            : entry.skipped,
        blocked: entry.blocked,
        blockedName: entry.blockedName,
      );
      if (!kept.isEmpty) pruned[id] = kept;
    }
    final result = RecommendationMemory._(pruned);
    return result == this ? this : result;
  }

  RecommendationMemory _with(int recipeId, _Entry entry) {
    if (entry == _recipes[recipeId]) return this;
    return RecommendationMemory._({
      for (final MapEntry(:key, :value) in _recipes.entries)
        if (key != recipeId) key: value,
      if (!entry.isEmpty) recipeId: entry,
    });
  }

  static const _version = 1;

  /// `{"v": 1, "recipes": {"31": {"shown": ["2026-11-18"], "opened": …,
  /// "pausedFrom": …, "skipped": …, "blocked": true}}}`; fields without a
  /// value are left out.
  String toJson() => jsonEncode({
    'v': _version,
    'recipes': {
      for (final MapEntry(key: id, value: entry) in _recipes.entries)
        '$id': entry.toJson(),
    },
  });

  /// The memory written by [toJson], or `null` if [json] is not one.
  /// Recipes whose entry can't be read are left out.
  static RecommendationMemory? fromJson(String json) {
    try {
      if (jsonDecode(json) case {
        'v': _version,
        'recipes': final Map<String, Object?> recipes,
      }) {
        final entries = <int, _Entry>{};
        for (final MapEntry(:key, :value) in recipes.entries) {
          final id = int.tryParse(key);
          final entry = _Entry.fromJson(value);
          // One unreadable recipe doesn't cost the others, such as the
          // blocked ones.
          if (id == null || entry == null) continue;
          if (!entry.isEmpty) entries[id] = entry;
        }
        return RecommendationMemory._(entries);
      }
    } on FormatException {
      // Not JSON.
    }
    return null;
  }

  @override
  bool operator ==(Object other) {
    if (other is! RecommendationMemory) return false;
    if (other._recipes.length != _recipes.length) return false;
    for (final MapEntry(:key, :value) in _recipes.entries) {
      if (other._recipes[key] != value) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAllUnordered([
    for (final MapEntry(:key, :value) in _recipes.entries)
      Object.hash(key, value),
  ]);

  @override
  String toString() => 'RecommendationMemory(${toJson()})';
}

/// What is remembered about one recipe.
class _Entry {
  const _Entry({
    this.shown = const [],
    this.opened,
    this.pausedFrom,
    this.skipped,
    this.blocked = false,
    this.blockedName,
  });

  /// The days it was shown, oldest first, each once.
  final List<CalendarDay> shown;

  /// The last day it was opened or cooked.
  final CalendarDay? opened;

  /// The first day of its last pause.
  final CalendarDay? pausedFrom;

  /// The day "Heute nicht" was chosen for.
  final CalendarDay? skipped;

  /// "Nicht mehr vorschlagen".
  final bool blocked;

  /// The recipe's name when it was blocked.
  final String? blockedName;

  /// The first day after the last pause.
  CalendarDay? get pauseEnd =>
      pausedFrom?.addDays(RecommendationMemory.fatiguePauseDays);

  bool get isEmpty =>
      shown.isEmpty &&
      opened == null &&
      pausedFrom == null &&
      skipped == null &&
      !blocked;

  bool isPausedOn(CalendarDay day) =>
      pausedFrom != null &&
      !day.isBefore(pausedFrom!) &&
      day.isBefore(pauseEnd!);

  bool isHiddenOn(CalendarDay day) =>
      blocked || skipped == day || isPausedOn(day);

  static const _unset = Object();

  _Entry copyWith({
    List<CalendarDay>? shown,
    Object? opened = _unset,
    Object? pausedFrom = _unset,
    Object? skipped = _unset,
    bool? blocked,
    Object? blockedName = _unset,
  }) => _Entry(
    shown: shown ?? this.shown,
    opened: identical(opened, _unset) ? this.opened : opened as CalendarDay?,
    pausedFrom: identical(pausedFrom, _unset)
        ? this.pausedFrom
        : pausedFrom as CalendarDay?,
    skipped: identical(skipped, _unset)
        ? this.skipped
        : skipped as CalendarDay?,
    blocked: blocked ?? this.blocked,
    blockedName: identical(blockedName, _unset)
        ? this.blockedName
        : blockedName as String?,
  );

  Map<String, Object?> toJson() => {
    if (shown.isNotEmpty) 'shown': [for (final day in shown) '$day'],
    if (opened != null) 'opened': '$opened',
    if (pausedFrom != null) 'pausedFrom': '$pausedFrom',
    if (skipped != null) 'skipped': '$skipped',
    if (blocked) 'blocked': true,
    if (blocked && blockedName != null) 'blockedName': blockedName,
  };

  /// `null` if [json] is not an entry written by [toJson].
  static _Entry? fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final shown = <CalendarDay>{};
    switch (json['shown']) {
      case null:
        break;
      case final List<Object?> days:
        for (final day in days) {
          final parsed = day is String ? CalendarDay.tryParse(day) : null;
          if (parsed == null) return null;
          shown.add(parsed);
        }
      default:
        return null;
    }
    CalendarDay? day(String key) => switch (json[key]) {
      final String text => CalendarDay.tryParse(text),
      _ => null,
    };
    // A value that is there but not a day makes the entry unreadable.
    for (final key in const ['opened', 'pausedFrom', 'skipped']) {
      if (json[key] != null && day(key) == null) return null;
    }
    final blocked = json['blocked'] ?? false;
    if (blocked is! bool) return null;
    // Only for display, so a bad one doesn't cost the block.
    final name = json['blockedName'];
    return _Entry(
      shown: shown.toList()..sort(),
      opened: day('opened'),
      pausedFrom: day('pausedFrom'),
      skipped: day('skipped'),
      blocked: blocked,
      blockedName: blocked && name is String ? name : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is _Entry &&
      other.opened == opened &&
      other.pausedFrom == pausedFrom &&
      other.skipped == skipped &&
      other.blocked == blocked &&
      other.blockedName == blockedName &&
      other.shown.length == shown.length &&
      [for (var i = 0; i < shown.length; i++) other.shown[i] == shown[i]]
          .every((same) => same);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(shown),
    opened,
    pausedFrom,
    skipped,
    blocked,
    blockedName,
  );
}
