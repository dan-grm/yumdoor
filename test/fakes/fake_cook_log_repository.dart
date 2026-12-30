import 'dart:async';

import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/domain/models/cook_log.dart';
import 'package:yumdoor/domain/models/recipe_summary.dart';
import 'package:yumdoor/domain/repositories/cook_log_repository.dart';

/// [CookLogRepository] for tests that keeps entries in [entries]. Set
/// [failure] to make every call throw it.
class FakeCookLogRepository implements CookLogRepository {
  FakeCookLogRepository({DateTime? now})
    : now = now ?? DateTime.utc(2026, 11, 14, 19);

  /// When new entries are created.
  DateTime now;

  /// When set, [update] and [delete] refuse entries by anyone else, as the
  /// real repository does.
  int? currentUserId;
  final entries = <CookLog>[];

  /// The recipes [recent] knows, by id; entries of others are left out.
  final recipes = <int, RecipeSummary>{};
  Failure? failure;

  /// While set, [create] waits for it before answering.
  Completer<void>? gate;

  @override
  Future<CookLog> create(NewCookLog entry) async {
    if (gate case final gate?) await gate.future;
    if (failure case final failure?) throw failure;
    final log = CookLog(
      id: entries.length + 1,
      recipeId: entry.recipeId,
      servings: entry.servings.toDouble(),
      rating: entry.rating,
      comment: entry.comment,
      createdAt: entry.cookedAt ?? now,
    );
    entries.add(log);
    return log;
  }

  @override
  Future<CookLog> update(int id, CookLogEdit edit) async {
    if (failure case final failure?) throw failure;
    final index = entries.indexWhere((e) => e.id == id);
    if (index < 0) throw const NotFoundFailure();
    _requireOwn(entries[index]);
    return entries[index] = entries[index].copyWith(
      servings: edit.servings,
      rating: edit.rating,
      comment: edit.comment,
      createdAt: edit.cookedAt,
    );
  }

  /// How many entries a [feed] page holds; `null` for everything on one page.
  int? feedPageSize;

  /// While set, [feed] pages after the first throw it.
  Failure? laterPagesFailure;

  /// The cursors [feed] was called with, in order.
  final feedCalls = <CookLogFeedCursor?>[];

  /// What an offline cache answers with when [failure] is an
  /// [OfflineFailure]: the feed's first page and recipes' histories.
  CookLogFeedPage? storedFeed;
  final storedHistories = <int, CookLogHistory>{};

  @override
  Future<CookLogFeedPage> feed({CookLogFeedCursor? cursor}) async {
    feedCalls.add(cursor);
    if (failure case final OfflineFailure failure) {
      if (cursor == null) return storedFeed ?? (throw failure);
      throw failure;
    }
    if (cursor != null && laterPagesFailure != null) throw laterPagesFailure!;
    final all = await recent(limit: entries.length);
    final size = feedPageSize;
    if (size == null) return CookLogFeedPage(items: all);
    final page = cursor?.page ?? 0;
    return CookLogFeedPage(
      items: all.skip(page * size).take(size).toList(),
      next: (page + 1) * size < all.length
          ? CookLogFeedCursor(page: page + 1)
          : null,
    );
  }

  @override
  Future<CookLogFeedPage?> storedRecent() async => storedFeed;

  @override
  Future<CookLogHistory> history(int recipeId) async {
    if (failure case final OfflineFailure failure) {
      return storedHistories[recipeId] ?? (throw failure);
    }
    if (failure case final failure?) throw failure;
    return CookLogHistory(
      entries: [
        for (final entry in entries)
          if (entry.recipeId == recipeId) entry,
      ]..sort(_newestFirst),
    );
  }

  @override
  Future<void> delete(int id) async {
    if (failure case final failure?) throw failure;
    final index = entries.indexWhere((e) => e.id == id);
    if (index < 0) throw const NotFoundFailure();
    _requireOwn(entries[index]);
    entries.removeAt(index);
  }

  void _requireOwn(CookLog entry) {
    if (currentUserId case final user?
        when entry.createdBy != null && entry.createdBy?.id != user) {
      throw const UnauthorizedFailure();
    }
  }

  @override
  Future<List<RecentCookLog>> recent({int limit = 20, DateTime? since}) async {
    if (failure case final failure?) throw failure;
    final sorted = [
      for (final entry in entries)
        if (since == null || !entry.createdAt.isBefore(since)) entry,
    ]..sort(_newestFirst);
    return [
      for (final entry in sorted)
        if (recipes[entry.recipeId] case final recipe?)
          RecentCookLog(entry: entry, recipe: recipe),
    ].take(limit).toList();
  }

  @override
  Future<DateTime?> lastCooked(int recipeId) async {
    if (failure case final failure?) throw failure;
    return entries
        .where((e) => e.recipeId == recipeId)
        .map((e) => e.createdAt)
        .fold<DateTime?>(
          null,
          (latest, date) =>
              latest == null || date.isAfter(latest) ? date : latest,
        );
  }
}

int _newestFirst(CookLog a, CookLog b) =>
    switch (b.createdAt.compareTo(a.createdAt)) {
      0 => b.id.compareTo(a.id),
      final order => order,
    };
