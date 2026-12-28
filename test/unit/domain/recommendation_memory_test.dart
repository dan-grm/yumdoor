import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/domain/models/calendar_day.dart';
import 'package:yumdoor/domain/models/recommendation_memory.dart';

void main() {
  const soup = 1;
  const stew = 2;
  final day1 = CalendarDay(2026, 12, 1);
  CalendarDay day(int n) => day1.addDays(n - 1);

  /// [soup] shown on [days] (numbers of [day]).
  RecommendationMemory shownOn(
    Iterable<int> days, [
    RecommendationMemory memory = const RecommendationMemory.empty(),
  ]) {
    for (final n in days) {
      memory = memory.recordShown(soup, day(n));
    }
    return memory;
  }

  test('uses the agreed constants', () {
    expect(RecommendationMemory.fatigueShownDays, 3);
    expect(RecommendationMemory.fatigueWindowDays, 14);
    expect(RecommendationMemory.fatiguePauseDays, 7);
    expect(RecommendationMemory.retentionDays, 60);
  });

  test('rejected are the blocked and the skipped, not the paused', () {
    final memory = shownOn([1, 5, 9]).skipToday(3, day(10)).block(4);

    expect(memory.isPaused(soup, day(10)), isTrue);
    expect(memory.rejectedOn(day(10)), {3, 4});
    expect(memory.rejectedOn(day(11)), {4});
  });

  group('fatigue', () {
    test('pauses after three days shown, from the next day', () {
      final memory = shownOn([1, 5, 9]);

      // The list shown on the third day keeps it.
      expect(memory.isPaused(soup, day(9)), isFalse);
      expect(memory.isPaused(soup, day(10)), isTrue);
      expect(memory.hiddenOn(day(10)), {soup});
      expect(memory.isHidden(stew, day(10)), isFalse);
    });

    test('is lifted after seven days', () {
      final memory = shownOn([1, 5, 9]);

      expect(memory.isPaused(soup, day(16)), isTrue);
      expect(memory.isPaused(soup, day(17)), isFalse);
      expect(memory.hiddenOn(day(17)), isEmpty);
    });

    test('after a pause, only days shown since count', () {
      var memory = shownOn([1, 5, 9]);

      memory = shownOn([17, 18], memory);
      expect(memory.isPaused(soup, day(19)), isFalse);

      memory = shownOn([19], memory);
      expect(memory.isPaused(soup, day(20)), isTrue);
    });

    test('needs the three days within fourteen', () {
      // 1 and 15 are fifteen days apart.
      expect(shownOn([1, 8, 15]).isPaused(soup, day(16)), isFalse);
      // 2 to 15 are fourteen days.
      expect(shownOn([2, 8, 15]).isPaused(soup, day(16)), isTrue);
    });

    test('counts each day once', () {
      var memory = const RecommendationMemory.empty();
      for (var i = 0; i < 5; i++) {
        memory = memory.recordShown(soup, day(1)).recordShown(soup, day(2));
      }

      expect(memory.isPaused(soup, day(3)), isFalse);
      expect(memory.shownDays(soup), [day(1), day(2)]);
    });

    test('recording the same day again changes nothing', () {
      final memory = shownOn([1]);

      expect(memory.recordShown(soup, day(1)), same(memory));
    });

    test('is per recipe', () {
      final memory = shownOn([1, 2]).recordShown(stew, day(3));

      expect(memory.isPaused(soup, day(4)), isFalse);
      expect(memory.isPaused(stew, day(4)), isFalse);
    });
  });

  group('opening', () {
    test('clears the pause', () {
      final memory = shownOn([1, 5, 9]).recordOpened(soup, day(11));

      expect(memory.isPaused(soup, day(11)), isFalse);
      expect(memory.isPaused(soup, day(12)), isFalse);
    });

    test('in the window, keeps it from being paused', () {
      var memory = shownOn([1, 2]).recordOpened(soup, day(2));

      memory = shownOn([3, 4], memory);
      expect(memory.isPaused(soup, day(5)), isFalse);

      // Three days shown since the opening.
      memory = shownOn([5], memory);
      expect(memory.isPaused(soup, day(6)), isTrue);
    });

    test('before it was suggested counts too', () {
      var memory = const RecommendationMemory.empty().recordOpened(
        soup,
        day(1),
      );

      memory = shownOn([1, 2], memory);
      expect(memory.isPaused(soup, day(3)), isFalse);
      memory = shownOn([3], memory);
      expect(memory.isPaused(soup, day(4)), isFalse);
      memory = shownOn([4], memory);
      expect(memory.isPaused(soup, day(5)), isTrue);
    });

    test('again the same day changes nothing', () {
      final memory = shownOn([1]).recordOpened(soup, day(2));

      expect(memory.recordOpened(soup, day(2)), same(memory));
      expect(memory.recordOpened(soup, day(1)), same(memory));
    });
  });

  group('"Heute nicht"', () {
    test('hides it for that day only', () {
      final memory = shownOn([1]).skipToday(soup, day(2));

      expect(memory.isHidden(soup, day(1)), isFalse);
      expect(memory.isHidden(soup, day(2)), isTrue);
      expect(memory.isHidden(soup, day(3)), isFalse);
      expect(memory.isPaused(soup, day(2)), isFalse);
    });

    test('can be undone', () {
      final memory = const RecommendationMemory.empty()
          .skipToday(soup, day(1))
          .undoSkip(soup);

      expect(memory.isHidden(soup, day(1)), isFalse);
      expect(memory.isEmpty, isTrue);
    });
  });

  group('"Nicht mehr vorschlagen"', () {
    test('hides it for good', () {
      final memory = const RecommendationMemory.empty().block(soup);

      expect(memory.isHidden(soup, day(1)), isTrue);
      expect(memory.isHidden(soup, day(1000)), isTrue);
      expect(memory.blocked, {soup});
      // Opening it doesn't undo it.
      expect(memory.recordOpened(soup, day(2)).isHidden(soup, day(3)), isTrue);
    });

    test('survives pruning', () {
      final memory = const RecommendationMemory.empty().block(soup);

      expect(memory.prune(day(1000)).blocked, {soup});
    });

    test('can be undone', () {
      final memory = const RecommendationMemory.empty()
          .block(soup)
          .unblock(soup);

      expect(memory.isHidden(soup, day(1)), isFalse);
      expect(memory.isEmpty, isTrue);
    });

    test('keeps the name to list it, until undone', () {
      final memory = const RecommendationMemory.empty().block(
        soup,
        name: 'Suppe',
      );

      expect(memory.blockedName(soup), 'Suppe');
      expect(memory.prune(day(1000)).blockedName(soup), 'Suppe');
      expect(RecommendationMemory.fromJson(memory.toJson()), memory);
      expect(memory.unblock(soup).blockedName(soup), isNull);
    });

    test('blocking again without a name keeps the name', () {
      final memory = const RecommendationMemory.empty()
          .block(soup, name: 'Suppe')
          .block(soup);

      expect(memory.blockedName(soup), 'Suppe');
    });

    test('a bad name does not cost the block', () {
      final read = RecommendationMemory.fromJson(
        '{"v": 1, "recipes": {"$soup": {"blocked": true, "blockedName": 5}}}',
      );

      expect(read?.blocked, {soup});
      expect(read?.blockedName(soup), isNull);
    });

    test('clear forgets everything', () {
      final memory = const RecommendationMemory.empty()
          .block(soup, name: 'Suppe')
          .skipToday(soup + 1, day(1))
          .recordShown(soup + 2, day(1))
          .clear();

      expect(memory.isEmpty, isTrue);
      expect(memory.blocked, isEmpty);
    });
  });

  group('pruning', () {
    test('forgets days older than sixty days', () {
      final memory = shownOn([1, 2, 30]).prune(day(62));

      expect(memory.shownDays(soup), [day(2), day(30)]);
    });

    test('drops recipes with nothing left', () {
      final memory = shownOn([1]).recordShown(stew, day(50)).prune(day(70));

      expect(memory.shownDays(soup), isEmpty);
      expect(memory.shownDays(stew), [day(50)]);
      expect(
        memory,
        const RecommendationMemory.empty().recordShown(stew, day(50)),
      );
      expect(memory.prune(day(200)).isEmpty, isTrue);
    });

    test('drops skips of earlier days', () {
      final memory = const RecommendationMemory.empty()
          .skipToday(soup, day(1))
          .prune(day(2));

      expect(memory.isEmpty, isTrue);
    });

    test('keeps a pause that is still running', () {
      final memory = shownOn([1, 5, 9]).prune(day(12));

      expect(memory.isPaused(soup, day(12)), isTrue);
    });

    test('changes nothing when there is nothing to forget', () {
      final memory = shownOn([1, 5]);

      expect(memory.prune(day(6)), same(memory));
    });
  });

  group('JSON', () {
    test('round-trips', () {
      final memory = shownOn([1, 5, 9])
          .recordShown(stew, day(3))
          .recordOpened(stew, day(4))
          .skipToday(3, day(9))
          .block(4);

      final read = RecommendationMemory.fromJson(memory.toJson());

      expect(read, memory);
      expect(read!.isPaused(soup, day(10)), isTrue);
      expect(read.hiddenOn(day(9)), {3, 4});
    });

    test('missing or corrupt data is not a memory', () {
      for (final bad in [
        '',
        'nope',
        '[]',
        '{}',
        '{"v": 2, "recipes": {}}',
        '{"v": 1, "recipes": []}',
      ]) {
        expect(RecommendationMemory.fromJson(bad), isNull, reason: bad);
      }
    });

    test('leaves out recipes that can not be read', () {
      for (final bad in [
        '"x": {}',
        '"1": []',
        '"1": {"shown": "2026-12-01"}',
        '"1": {"shown": ["2026-02-30"]}',
        '"1": {"opened": 5}',
        '"1": {"blocked": "yes"}',
      ]) {
        final read = RecommendationMemory.fromJson(
          '{"v": 1, "recipes": {$bad, "2": {"blocked": true}}}',
        );
        expect(read?.blocked, {2}, reason: bad);
        expect(read?.shownDays(1), isEmpty, reason: bad);
      }
    });

    test('an empty memory round-trips', () {
      const memory = RecommendationMemory.empty();

      expect(RecommendationMemory.fromJson(memory.toJson()), memory);
    });
  });
}
