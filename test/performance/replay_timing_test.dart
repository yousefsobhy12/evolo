import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/features/habits/domain/entities/completion.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/entities/habit_color.dart';
import 'package:evolo/features/habits/domain/entities/habit_schedule.dart';
import 'package:evolo/features/habits/domain/usecases/get_streak_status.dart';
import 'package:evolo/features/stats/domain/entities/stats_period.dart';
import 'package:evolo/features/stats/domain/usecases/get_habit_stats.dart';
import 'package:flutter_test/flutter_test.dart';

/// How long the history replay takes on this machine, so a future change
/// that makes it slow shows up here instead of on a phone.
///
/// These are lab numbers, not phone numbers: on this VM 10 habits x 5 years
/// replays in ~150-230ms, so the bound is 500ms — generous on purpose, and
/// a failure here means "look at the algorithm", not "the phone is slow".
void main() {
  const getStreakStatus = GetStreakStatus();
  const getHabitStats = GetHabitStats();

  // 10 habits, each 5 years old, every day done: about 18,250 replayed days.
  final today = CalendarDay(2026, 11, 22);
  final firstDay = CalendarDay(2021, 11, 22);
  // 2021-11-22 .. 2026-11-22 is 5 years plus the 2024 leap day.
  final days = [for (var i = 0; i < 1826; i++) firstDay.addDays(i)];

  List<Habit> habits() => [
    for (var i = 0; i < 10; i++)
      Habit(
        id: 'h$i',
        name: 'Habit $i',
        iconKey: 'book',
        color: HabitColor.orange,
        dailyTarget: 1,
        schedule: HabitSchedule.everyDay(),
        createdAt: firstDay.toDateTime(),
      ),
  ];

  List<Completion> completionsOf(Habit habit) => [
    for (final day in days)
      Completion(habitId: habit.id, day: day, count: 1, target: 1),
  ];

  test('replaying 10 habits x 5 years of streaks is fast', () {
    final all = habits();
    final byHabit = {for (final h in all) h.id: completionsOf(h)};

    final stopwatch = Stopwatch()..start();
    for (final habit in all) {
      final status = getStreakStatus(
        habit: habit,
        completions: byHabit[habit.id]!,
        today: today,
      );
      // A habit done every day for 5 years has a 5-year streak.
      expect(status.current, days.length);
    }
    stopwatch.stop();

    expect(
      stopwatch.elapsed,
      lessThan(const Duration(milliseconds: 500)),
      reason: 'replay took ${stopwatch.elapsed}',
    );
  });

  test('building the week and month stats for the same data is fast', () {
    final all = habits();
    final completions = [for (final habit in all) ...completionsOf(habit)];

    for (final period in [StatsPeriod.week, StatsPeriod.month]) {
      final stopwatch = Stopwatch()..start();
      final report = getHabitStats(
        habits: all,
        completions: completions,
        period: period,
        today: today,
        firstDay: Weekday.saturday,
      );
      stopwatch.stop();

      expect(report.habits, hasLength(10));
      expect(
        stopwatch.elapsed,
        lessThan(const Duration(milliseconds: 500)),
        reason: '$period stats took ${stopwatch.elapsed}',
      );
    }
  });
}
