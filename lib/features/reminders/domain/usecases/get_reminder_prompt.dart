import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/reminders/domain/entities/notification_status.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_prompt.dart';

/// Picks the most important thing to say. Only one card is ever shown.
class GetReminderPrompt {
  const new();

  /// [status] is null when it could not be read: then nothing is claimed
  /// about the permissions.
  ReminderPrompt call({
    required List<Habit> habits,
    required NotificationStatus? status,
    required bool setUpDismissed,
  }) {
    if (habits.isEmpty) return ReminderPrompt.none;

    if (habits.every((habit) => habit.reminderTime == null)) {
      return setUpDismissed ? ReminderPrompt.none : ReminderPrompt.setUp;
    }

    if (status == null) return ReminderPrompt.none;
    if (!status.notificationsAllowed) return ReminderPrompt.notificationsOff;
    if (!status.exactAlarmsAllowed) return ReminderPrompt.inexact;
    return ReminderPrompt.none;
  }
}
