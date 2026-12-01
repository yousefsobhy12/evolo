import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/features/habits/domain/entities/completion.dart';
import 'package:evolo/features/habits/domain/entities/day_progress.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/entities/habit_history.dart';
import 'package:evolo/features/habits/domain/entities/habit_schedule.dart';
import 'package:evolo/features/habits/domain/usecases/get_streak_status.dart';
import 'package:evolo/features/habits/domain/usecases/get_week_days.dart';
import 'package:evolo/features/habits/domain/usecases/is_habit_due.dart';

/// Builds the heatmap data of one habit from plain data.
///
/// Pure and synchronous like [GetStreakStatus].
///
/// Rules (agreed in S9):
/// - Whole weeks, ending with the week of today: from the week the habit was
///   created, but never fewer than [minWeeks] nor more than [maxWeeks].
/// - Frozen days come from [GetStreakStatus], so the grid and the streak can
///   never disagree.
/// - "Done" is decided by `DayProgress`, the same rule as everywhere else.
/// - Something done on a day that is not due still shows as done.
final class GetHabitHistory {
  const new({
    this._isHabitDue = const IsHabitDue(),
    this._getStreakStatus = const GetStreakStatus(),
    this._getWeekDays = const GetWeekDays(),
  });

  static const minWeeks = 12;
  static const maxWeeks = 53;

  final IsHabitDue _isHabitDue;
  final GetStreakStatus _getStreakStatus;
  final GetWeekDays _getWeekDays;

  HabitHistory call({
    required Habit habit,
    required List<Completion> completions,
    required CalendarDay today,
    required Weekday firstDay,
  }) {
    final streak = _getStreakStatus(
      habit: habit,
      completions: completions,
      today: today,
    );
    final frozen = streak.frozenDays.toSet();
    final byDay = {for (final c in completions) c.day: c};
    final createdOn = CalendarDay.fromDateTime(habit.createdAt);

    final currentWeek = _getWeekDays(day: today, firstDay: firstDay).first;
    final creationWeek = _getWeekDays(day: createdOn, firstDay: firstDay).first;

    // Walk back week by week. The loop is bounded by maxWeeks, and a clock
    // set before the creation date simply ends at minWeeks.
    var start = currentWeek;
    var weekCount = 1;
    while (weekCount < maxWeeks &&
        (weekCount < minWeeks || start.isAfter(creationWeek))) {
      start = start.addDays(-GetWeekDays.daysInWeek);
      weekCount++;
    }

    return HabitHistory(
      weeks: List.unmodifiable([
        for (var week = 0; week < weekCount; week++)
          List<HabitHistoryDay>.unmodifiable([
            for (var i = 0; i < GetWeekDays.daysInWeek; i++)
              _dayFor(
                habit: habit,
                day: start.addDays(week * GetWeekDays.daysInWeek + i),
                today: today,
                createdOn: createdOn,
                byDay: byDay,
                frozen: frozen,
              ),
          ]),
      ]),
      streak: streak,
    );
  }

  HabitHistoryDay _dayFor({
    required Habit habit,
    required CalendarDay day,
    required CalendarDay today,
    required CalendarDay createdOn,
    required Map<CalendarDay, Completion> byDay,
    required Set<CalendarDay> frozen,
  }) {
    if (day.isAfter(today)) {
      return HabitHistoryDay(day: day, status: HabitDayStatus.future);
    }
    final isToday = day == today;
    if (day.isBefore(createdOn)) {
      return HabitHistoryDay(
        day: day,
        status: HabitDayStatus.beforeStart,
        isToday: isToday,
      );
    }

    final progress = DayProgress.of(
      habit: habit,
      completion: byDay[day],
      day: day,
      today: today,
    );

    // A completed day never spends a freeze, so this is false for one.
    final isCoveredByFreeze = frozen.contains(day);

    // The status says what was done. Only a day with nothing done is shown as
    // frozen.
    final HabitDayStatus status;
    if (progress.isCompleted) {
      status = HabitDayStatus.completed;
    } else if (progress.count > 0) {
      status = HabitDayStatus.partial;
    } else if (isCoveredByFreeze) {
      status = HabitDayStatus.frozen;
    } else if (!_isHabitDue(habit, day)) {
      status = HabitDayStatus.rest;
    } else {
      status = isToday ? HabitDayStatus.open : HabitDayStatus.missed;
    }

    return HabitHistoryDay(
      day: day,
      status: status,
      count: progress.count,
      target: progress.target,
      isToday: isToday,
      isCoveredByFreeze: isCoveredByFreeze,
    );
  }
}
