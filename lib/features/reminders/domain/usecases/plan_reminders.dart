import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/features/habits/domain/entities/completion.dart';
import 'package:evolo/features/habits/domain/entities/day_progress.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/entities/reminder_time.dart';
import 'package:evolo/features/habits/domain/usecases/is_habit_due.dart';
import 'package:evolo/features/reminders/domain/entities/planned_reminder.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_moment.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_plan.dart';

/// Decides which notifications should be scheduled, from plain data.
///
/// Pure and synchronous: `now` is passed in, so every rule can be tested
/// without a device, a plugin or a real clock.
///
/// Rules (agreed in S10):
/// - Only habits with a reminder time, and only on their due days.
/// - The plan covers [windowDays] days, today included.
/// - Today is left out when the reminder's time has arrived, or when the
///   habit is already completed.
/// - At most [maxReminders], the nearest ones first.
/// - The first reminder left out becomes [ReminderPlan.refreshAt].
final class PlanReminders {
  const new({this._isHabitDue = const IsHabitDue()});

  static const int windowDays = 14;

  /// Android limits how many alarms one app may have pending, so the plan
  /// stays well below that.
  static const int maxReminders = 200;

  /// Every habit is due at least once in any 7 days, so looking this far is
  /// enough to find the first reminder after the window.
  static const int _daysToSearch = windowDays + DateTime.daysPerWeek;

  final IsHabitDue _isHabitDue;

  ReminderPlan call({
    required List<Habit> habits,
    required List<Completion> completions,
    required DateTime now,
  }) {
    final localNow = now.toLocal();
    final today = CalendarDay.fromDateTime(localNow);
    final minutesNow = localNow.hour * 60 + localNow.minute;

    final todayCompletions = {
      for (final completion in completions)
        if (completion.day == today) completion.habitId: completion,
    };

    // Sorted by time once, so walking the days in order yields the reminders
    // in the order they fire.
    final reminded = [
      for (final habit in habits)
        if (habit.reminderTime case final time?) (habit: habit, time: time),
    ]..sort(_byFiringOrder);

    final planned = <PlannedReminder>[];

    for (var offset = 0; offset < _daysToSearch; offset++) {
      final day = today.addDays(offset);

      for (final (:habit, :time) in reminded) {
        if (!_isHabitDue(habit, day)) continue;

        if (day == today) {
          if (time.minutesAfterMidnight <= minutesNow) continue;
          final progress = DayProgress.of(
            habit: habit,
            completion: todayCompletions[habit.id],
            day: day,
            today: today,
          );
          if (progress.isCompleted) continue;
        }

        final moment = ReminderMoment(day: day, time: time);
        if (offset >= windowDays || planned.length == maxReminders) {
          return ReminderPlan(reminders: planned, refreshAt: moment);
        }
        planned.add(
          PlannedReminder(
            habitId: habit.id,
            habitName: habit.name,
            moment: moment,
          ),
        );
      }
    }

    return ReminderPlan(reminders: planned);
  }

  /// Time of day, then the older habit. The id settles exact ties, so the
  /// same data always gives the same plan.
  static int _byFiringOrder(
    ({Habit habit, ReminderTime time}) a,
    ({Habit habit, ReminderTime time}) b,
  ) {
    final byTime = a.time.minutesAfterMidnight.compareTo(
      b.time.minutesAfterMidnight,
    );
    if (byTime != 0) return byTime;
    final byAge = a.habit.createdAt.compareTo(b.habit.createdAt);
    if (byAge != 0) return byAge;
    return a.habit.id.compareTo(b.habit.id);
  }
}
