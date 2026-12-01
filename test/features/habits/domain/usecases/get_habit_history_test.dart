import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/features/habits/domain/entities/completion.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/entities/habit_color.dart';
import 'package:evolo/features/habits/domain/entities/habit_history.dart';
import 'package:evolo/features/habits/domain/entities/habit_schedule.dart';
import 'package:evolo/features/habits/domain/usecases/get_habit_history.dart';
import 'package:evolo/features/habits/domain/usecases/get_streak_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const getHabitHistory = GetHabitHistory();

  // Day 1 is Sunday 2026-03-01, so day 6 is a Friday, day 14 a Saturday and
  // day 18 a Wednesday.
  final march1 = CalendarDay(2026, 3, 1);
  CalendarDay day(int n) => march1.addDays(n - 1);

  Iterable<int> span(int from, int to) => [for (var n = from; n <= to; n++) n];

  Habit habit({
    HabitSchedule? schedule,
    int dailyTarget = 1,
    int createdOnDay = 1,
  }) => Habit(
    id: 'h1',
    name: 'Read',
    iconKey: 'book',
    color: HabitColor.orange,
    dailyTarget: dailyTarget,
    schedule: schedule ?? HabitSchedule.everyDay(),
    createdAt: day(createdOnDay).toDateTime(),
  );

  List<Completion> done(Iterable<int> days, {int count = 1, int target = 1}) =>
      [
        for (final n in days)
          Completion(habitId: 'h1', day: day(n), count: count, target: target),
      ];

  HabitHistory history({
    required int today,
    List<Completion> completions = const [],
    Habit? forHabit,
    Weekday firstDay = Weekday.saturday,
  }) => getHabitHistory(
    habit: forHabit ?? habit(),
    completions: completions,
    today: day(today),
    firstDay: firstDay,
  );

  HabitHistoryDay cell(HabitHistory result, int n) =>
      result.weeks.expand((week) => week).singleWhere((d) => d.day == day(n));

  group('grid shape', () {
    test('a new habit still gets the minimum number of weeks', () {
      final result = history(today: 1);

      expect(result.weeks, hasLength(GetHabitHistory.minWeeks));
    });

    test('every week has seven consecutive days', () {
      final days = history(today: 18).weeks.expand((week) => week).toList();

      for (final week in history(today: 18).weeks) {
        expect(week, hasLength(7));
      }
      for (var i = 1; i < days.length; i++) {
        expect(days[i].day, days[i - 1].day.addDays(1));
      }
    });

    test('the last week starts on Saturday and contains today', () {
      final last = history(today: 18).weeks.last;

      expect(last.first.day, day(14));
      expect(last.last.day, day(20));
    });

    test('the first day of the week can be changed', () {
      final last = history(today: 18, firstDay: Weekday.monday).weeks.last;

      expect(last.first.day, day(16));
    });

    test('grows back to the week the habit was created', () {
      // 20 weeks after the week of day 18.
      final result = history(today: 18 + 20 * 7, forHabit: habit());

      final creationWeek = result.weeks.first;
      expect(creationWeek.map((d) => d.day), contains(day(1)));
      expect(result.weeks.length, greaterThan(GetHabitHistory.minWeeks));
    });

    test('never shows more than the maximum number of weeks', () {
      final result = history(today: 800);

      expect(result.weeks, hasLength(GetHabitHistory.maxWeeks));
      expect(result.weeks.last.map((d) => d.day), contains(day(800)));
    });
  });

  group('day status', () {
    test('days after today are future and are not judged', () {
      final result = history(today: 18);

      expect(cell(result, 19).status, HabitDayStatus.future);
      expect(cell(result, 19).target, 0);
    });

    test('days before creation are beforeStart, even with a stored row', () {
      final result = history(
        today: 18,
        forHabit: habit(createdOnDay: 10),
        completions: done([9]),
      );

      expect(cell(result, 9).status, HabitDayStatus.beforeStart);
      expect(cell(result, 9).count, 0);
      expect(cell(result, 10).status, HabitDayStatus.missed);
    });

    test('today with nothing done is open, not missed', () {
      final today = cell(history(today: 3), 3);

      expect(today.status, HabitDayStatus.open);
      expect(today.isToday, isTrue);
    });

    test('only today is flagged as today', () {
      final flagged = history(today: 18).weeks
          .expand((week) => week)
          .where((d) => d.isToday);

      expect(flagged.map((d) => d.day), [day(18)]);
    });

    test('a completed day and a missed day', () {
      final result = history(today: 3, completions: done([1]));

      expect(cell(result, 1).status, HabitDayStatus.completed);
      expect(cell(result, 2).status, HabitDayStatus.missed);
    });

    test('a day under the goal is partial, today included', () {
      final result = history(
        today: 2,
        forHabit: habit(dailyTarget: 8),
        completions: done([1, 2], count: 3, target: 8),
      );

      for (final n in [1, 2]) {
        expect(cell(result, n).status, HabitDayStatus.partial);
        expect(cell(result, n).count, 3);
        expect(cell(result, n).target, 8);
      }
    });

    test('a day that is not due is rest', () {
      final weekdays = HabitSchedule(
        Weekday.values.toSet()..remove(Weekday.friday),
      );
      final result = history(today: 8, forHabit: habit(schedule: weekdays));

      expect(cell(result, 6).status, HabitDayStatus.rest);
    });

    test('something done on a day that is not due still shows', () {
      final noFriday = HabitSchedule(
        Weekday.values.toSet()..remove(Weekday.friday),
      );
      final result = history(
        today: 8,
        forHabit: habit(schedule: noFriday),
        completions: done([6]),
      );

      expect(cell(result, 6).status, HabitDayStatus.completed);
    });

    test('a past day is judged by its stored goal, today by the new one', () {
      final result = history(
        today: 2,
        forHabit: habit(dailyTarget: 8),
        completions: done([1, 2], count: 4, target: 4),
      );

      expect(cell(result, 1).status, HabitDayStatus.completed);
      expect(cell(result, 2).status, HabitDayStatus.partial);
    });
  });

  group('freezes', () {
    test('a missed day covered by a freeze is frozen', () {
      // Seven days earn a freeze, day 8 spends it.
      final result = history(today: 10, completions: done([...span(1, 7), 9]));

      expect(cell(result, 8).status, HabitDayStatus.frozen);
      expect(cell(result, 8).isCoveredByFreeze, isTrue);
      expect(result.streak.frozenDays, [day(8)]);
    });

    test('a covered day with something done stays partial', () {
      final result = history(
        today: 9,
        forHabit: habit(dailyTarget: 8),
        completions: [
          ...done(span(1, 7), count: 8, target: 8),
          ...done([8], count: 3, target: 8),
        ],
      );

      expect(cell(result, 8).status, HabitDayStatus.partial);
      expect(cell(result, 8).count, 3);
      expect(cell(result, 8).isCoveredByFreeze, isTrue);
      // The freeze is still spent on it.
      expect(result.streak.frozenDays, [day(8)]);
    });

    test('a partial day with no freeze in stock is not covered', () {
      final result = history(
        today: 3,
        forHabit: habit(dailyTarget: 8),
        completions: [
          ...done([1], count: 8, target: 8),
          ...done([2], count: 3, target: 8),
        ],
      );

      expect(cell(result, 2).status, HabitDayStatus.partial);
      expect(cell(result, 2).isCoveredByFreeze, isFalse);
    });

    test('the freeze goes to the partial day, so the next miss shows', () {
      // One freeze in stock, then 6 of 8, then nothing.
      final result = history(
        today: 10,
        forHabit: habit(dailyTarget: 8),
        completions: [
          ...done(span(1, 7), count: 8, target: 8),
          ...done([8], count: 6, target: 8),
        ],
      );

      expect(cell(result, 8).isCoveredByFreeze, isTrue);
      expect(cell(result, 9).status, HabitDayStatus.missed);
      expect(cell(result, 9).isCoveredByFreeze, isFalse);
      expect(result.streak.current, 0);
    });

    test('two freezes in stock cover two empty days in a row', () {
      // Fourteen days earn two freezes.
      final result = history(today: 18, completions: done(span(1, 14)));

      expect(cell(result, 15).status, HabitDayStatus.frozen);
      expect(cell(result, 16).status, HabitDayStatus.frozen);
      expect(cell(result, 17).status, HabitDayStatus.missed);
    });
  });

  group('half way', () {
    HabitHistoryDay partial(int count, int target) => HabitHistoryDay(
      day: march1,
      status: HabitDayStatus.partial,
      count: count,
      target: target,
    );

    test('splits around exactly half', () {
      expect(partial(3, 8).isAtLeastHalf, isFalse);
      expect(partial(4, 8).isAtLeastHalf, isTrue);
      expect(partial(1, 3).isAtLeastHalf, isFalse);
      expect(partial(2, 3).isAtLeastHalf, isTrue);
    });

    test('is false for a day that is not judged', () {
      expect(partial(0, 0).isAtLeastHalf, isFalse);
    });
  });

  group('streak', () {
    test('is the same one GetStreakStatus returns', () {
      final completions = done([...span(1, 7), 9, 10]);

      expect(
        history(today: 12, completions: completions).streak,
        const GetStreakStatus()(
          habit: habit(),
          completions: completions,
          today: day(12),
        ),
      );
    });

    test('counts days that are older than the grid', () {
      final result = history(today: 500, completions: done(span(1, 10)));

      expect(result.streak.longest, 10);
    });
  });

  test('the same input gives equal results', () {
    expect(
      history(today: 18, completions: done(span(1, 5))),
      history(today: 18, completions: done(span(1, 5))),
    );
  });
}
