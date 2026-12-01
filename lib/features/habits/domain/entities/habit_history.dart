import 'package:equatable/equatable.dart';
import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/features/habits/domain/entities/streak_status.dart';

/// What happened to one habit on one day.
enum HabitDayStatus {
  /// The goal was reached.
  completed,

  /// Something was done, but less than the goal. It stays partial even when a
  /// freeze covered it: see [HabitHistoryDay.isCoveredByFreeze].
  partial,

  /// A due day with nothing done that a streak freeze covered.
  frozen,

  /// A past due day with nothing done and no freeze.
  missed,

  /// Today is due and nothing is done yet. It is not missed while it is open.
  open,

  /// The habit is not due and nothing was done.
  rest,

  /// Before the habit was created.
  beforeStart,

  /// After today.
  future,
}

/// One cell of the history grid.
final class HabitHistoryDay extends Equatable {
  const new({
    required this.day,
    required this.status,
    this.count = 0,
    this.target = 0,
    this.isToday = false,
    this.isCoveredByFreeze = false,
  });

  final CalendarDay day;
  final HabitDayStatus status;

  /// What was done that day (0 when nothing counts).
  final int count;

  /// The goal the day is judged by. 0 for [HabitDayStatus.beforeStart] and
  /// [HabitDayStatus.future], which are not judged at all.
  ///
  /// A past day with nothing done has no stored goal, so this is the habit's
  /// current one: do not present it as what the goal was back then.
  final int target;

  final bool isToday;

  /// A streak freeze was spent on this day. True for every
  /// [HabitDayStatus.frozen] day, and for a [HabitDayStatus.partial] day that
  /// fell short of the goal while a freeze was in stock.
  final bool isCoveredByFreeze;

  /// Splits [HabitDayStatus.partial] days into two shades. Integer math, so
  /// exactly half is always "at least half". False when nothing is judged.
  bool get isAtLeastHalf => target > 0 && count * 2 >= target;

  @override
  List<Object> get props => [
    day,
    status,
    count,
    target,
    isToday,
    isCoveredByFreeze,
  ];
}

/// A habit's recent days, grouped by week, and its streak as of today.
final class HabitHistory extends Equatable {
  const new({required this.weeks, required this.streak});

  /// Oldest week first. Every week has seven days, in order, starting on the
  /// requested first day of the week. The last week contains today.
  final List<List<HabitHistoryDay>> weeks;

  /// Computed from the whole history, not only the days in [weeks].
  final StreakStatus streak;

  /// How many cells of the grid have [status].
  int countOf(HabitDayStatus status) =>
      weeks.expand((week) => week).where((d) => d.status == status).length;

  @override
  List<Object> get props => [weeks, streak];
}
