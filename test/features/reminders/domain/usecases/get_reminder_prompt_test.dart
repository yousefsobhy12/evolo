import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/entities/habit_color.dart';
import 'package:evolo/features/habits/domain/entities/habit_schedule.dart';
import 'package:evolo/features/habits/domain/entities/reminder_time.dart';
import 'package:evolo/features/reminders/domain/entities/notification_status.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_prompt.dart';
import 'package:evolo/features/reminders/domain/usecases/get_reminder_prompt.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Habit habit({ReminderTime? time}) => Habit(
    id: 'h',
    name: 'Read',
    iconKey: 'book',
    color: HabitColor.green,
    dailyTarget: 1,
    schedule: HabitSchedule.everyDay(),
    createdAt: DateTime(2026, 11),
    reminderTime: time,
  );

  NotificationStatus status({bool allowed = true, bool exact = true}) =>
      NotificationStatus(
        notificationsAllowed: allowed,
        exactAlarmsAllowed: exact,
      );

  ReminderPrompt prompt(
    List<Habit> habits, {
    NotificationStatus? current,
    bool dismissed = false,
  }) => const GetReminderPrompt()(
    habits: habits,
    status: current,
    setUpDismissed: dismissed,
  );

  final reminding = habit(time: ReminderTime(9, 0));

  test('nothing without habits', () {
    expect(prompt([], current: status(allowed: false)), ReminderPrompt.none);
  });

  test('invites when no habit reminds, until dismissed', () {
    expect(prompt([habit()], current: status()), ReminderPrompt.setUp);
    expect(
      prompt([habit()], current: status(), dismissed: true),
      ReminderPrompt.none,
    );
  });

  test('does not warn about permissions nobody needs', () {
    expect(
      prompt([habit()], current: status(allowed: false), dismissed: true),
      ReminderPrompt.none,
    );
  });

  test('notifications off comes before late reminders', () {
    expect(
      prompt([reminding], current: status(allowed: false, exact: false)),
      ReminderPrompt.notificationsOff,
    );
    expect(
      prompt([reminding], current: status(exact: false)),
      ReminderPrompt.inexact,
    );
  });

  test('warnings ignore the dismissal', () {
    expect(
      prompt([reminding], current: status(allowed: false), dismissed: true),
      ReminderPrompt.notificationsOff,
    );
  });

  test('nothing when all is well or the status is unknown', () {
    expect(prompt([reminding], current: status()), ReminderPrompt.none);
    expect(prompt([reminding]), ReminderPrompt.none);
  });
}
