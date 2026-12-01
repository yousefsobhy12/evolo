import 'package:equatable/equatable.dart';
import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/entities/habit_history.dart';

enum HabitDetailsStatus { loading, success, notFound, failure }

/// Everything the habit details screen draws.
final class HabitDetailsState extends Equatable {
  const new({
    this.status = HabitDetailsStatus.loading,
    this.habit,
    this.history,
    this.pickedDay,
    this.failure,
  });

  final HabitDetailsStatus status;

  /// Set only when [status] is success.
  final Habit? habit;

  /// Set only when [status] is success.
  final HabitHistory? history;

  /// The day the user pressed in the grid. Null means "follow today".
  final CalendarDay? pickedDay;

  /// Why loading failed. Set only when [status] is failure.
  final Failure? failure;

  /// The day to describe under the grid: the picked one, or today when
  /// nothing is picked or the picked day left the grid. Null without a
  /// [history].
  HabitHistoryDay? get selectedDay {
    final days = history?.weeks.expand((week) => week);
    if (days == null) return null;
    return days.where((d) => d.day == pickedDay).firstOrNull ??
        days.where((d) => d.isToday).firstOrNull;
  }

  @override
  List<Object?> get props => [status, habit, history, pickedDay, failure];
}
