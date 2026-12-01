import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/features/habits/domain/entities/completion.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/entities/habit_color.dart';
import 'package:evolo/features/habits/domain/entities/habit_schedule.dart';
import 'package:evolo/features/habits/domain/entities/reminder_time.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_moment.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_plan.dart';
import 'package:evolo/features/reminders/domain/usecases/plan_reminders.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const planReminders = PlanReminders();

  // Day 0 is today: Sunday 2026-03-01.
  final today = CalendarDay(2026, 3, 1);
  CalendarDay day(int offset) => today.addDays(offset);

  final nine = ReminderTime(9, 0);
  final eightPm = ReminderTime(20, 0);
  final eightAm = DateTime(2026, 3, 1, 8);

  Habit habit({
    String id = 'h1',
    String? name,
    ReminderTime? reminderTime,
    HabitSchedule? schedule,
    int dailyTarget = 1,
    DateTime? createdAt,
  }) => Habit(
    id: id,
    name: name ?? 'Habit $id',
    iconKey: 'book',
    color: HabitColor.orange,
    dailyTarget: dailyTarget,
    schedule: schedule ?? HabitSchedule.everyDay(),
    createdAt: createdAt ?? DateTime(2026, 2, 20, 12),
    reminderTime: reminderTime,
  );

  Completion completion({
    String habitId = 'h1',
    int offset = 0,
    int count = 1,
    int target = 1,
  }) => Completion(
    habitId: habitId,
    day: day(offset),
    count: count,
    target: target,
  );

  ReminderPlan plan(
    List<Habit> habits, {
    List<Completion> completions = const [],
    DateTime? now,
  }) => planReminders(
    habits: habits,
    completions: completions,
    now: now ?? eightAm,
  );

  ReminderMoment moment(int offset, ReminderTime time) =>
      ReminderMoment(day: day(offset), time: time);

  List<ReminderMoment> moments(ReminderPlan result) => [
    for (final reminder in result.reminders) reminder.moment,
  ];

  group('nothing to remind', () {
    test('no habits gives an empty plan without a refresh moment', () {
      expect(plan([]), ReminderPlan(reminders: const []));
    });

    test('habits without a reminder time are ignored', () {
      expect(plan([habit()]), ReminderPlan(reminders: const []));
    });
  });

  group('the window', () {
    test('covers 14 days from today, then asks for a refresh', () {
      final result = plan([habit(reminderTime: nine)]);

      expect(moments(result), [
        for (var offset = 0; offset < 14; offset++) moment(offset, nine),
      ]);
      expect(result.refreshAt, moment(14, nine));
    });

    test('lists only the due days of the schedule', () {
      final mondays = habit(
        reminderTime: nine,
        schedule: HabitSchedule(const {Weekday.monday}),
      );

      final result = plan([mondays]);

      expect(moments(result), [moment(1, nine), moment(8, nine)]);
      expect(result.refreshAt, moment(15, nine));
    });

    test('finds a refresh moment almost a week after the window', () {
      final saturdays = habit(
        reminderTime: nine,
        schedule: HabitSchedule(const {Weekday.saturday}),
      );

      final result = plan([saturdays]);

      expect(moments(result), [moment(6, nine), moment(13, nine)]);
      expect(result.refreshAt, moment(20, nine));
    });

    test('never reminds before the habit existed', () {
      final createdLater = habit(
        reminderTime: nine,
        createdAt: day(3).toDateTime(),
      );

      expect(moments(plan([createdLater])).first, moment(3, nine));
    });
  });

  group('today', () {
    test('is kept while the time is still ahead', () {
      final result = plan([
        habit(reminderTime: nine),
      ], now: DateTime(2026, 3, 1, 8, 59, 59));

      expect(moments(result).first, moment(0, nine));
    });

    test('is left out from the exact minute of the reminder', () {
      final result = plan([
        habit(reminderTime: nine),
      ], now: DateTime(2026, 3, 1, 9));

      expect(moments(result).first, moment(1, nine));
      expect(result.reminders, hasLength(13));
      expect(result.refreshAt, moment(14, nine));
    });

    test('is left out once the habit is completed', () {
      final result = plan(
        [habit(reminderTime: nine)],
        completions: [completion()],
      );

      expect(moments(result).first, moment(1, nine));
    });

    test('is kept while a counter habit is only partly done', () {
      final result = plan(
        [habit(reminderTime: nine, dailyTarget: 3)],
        completions: [completion(count: 2, target: 3)],
      );

      expect(moments(result).first, moment(0, nine));
    });

    test('is judged by the current target, not the stored one', () {
      // Done 2 of 2, then the goal was raised to 3.
      final result = plan(
        [habit(reminderTime: nine, dailyTarget: 3)],
        completions: [completion(count: 2, target: 2)],
      );

      expect(moments(result).first, moment(0, nine));
    });

    test('is not affected by a completion on another day', () {
      final result = plan(
        [habit(reminderTime: nine)],
        completions: [completion(offset: -1)],
      );

      expect(moments(result).first, moment(0, nine));
    });

    test('completing one habit keeps the others', () {
      final result = plan(
        [habit(reminderTime: nine), habit(id: 'h2', reminderTime: eightPm)],
        completions: [completion()],
      );

      expect(result.reminders.first.habitId, 'h2');
      expect(result.reminders.first.moment, moment(0, eightPm));
    });

    test('is read from the local time when now is in UTC', () {
      final habits = [habit(reminderTime: nine)];

      expect(plan(habits, now: eightAm.toUtc()), plan(habits));
    });
  });

  group('order', () {
    test('reminders come in the order they fire', () {
      final result = plan([
        habit(id: 'evening', reminderTime: eightPm),
        habit(id: 'morning', reminderTime: nine),
      ]);

      expect(
        [for (final r in result.reminders.take(4)) (r.habitId, r.moment)],
        [
          ('morning', moment(0, nine)),
          ('evening', moment(0, eightPm)),
          ('morning', moment(1, nine)),
          ('evening', moment(1, eightPm)),
        ],
      );
    });

    test('at the same time the older habit comes first, then the id', () {
      final older = habit(
        id: 'z',
        reminderTime: nine,
        createdAt: DateTime(2026, 2, 10, 12),
      );
      final b = habit(id: 'b', reminderTime: nine);
      final a = habit(id: 'a', reminderTime: nine);

      final result = plan([b, a, older]);

      expect(
        [for (final r in result.reminders.take(3)) r.habitId],
        ['z', 'a', 'b'],
      );
    });
  });

  group('the cap', () {
    List<Habit> manyHabits(int count) => [
      for (var i = 0; i < count; i++)
        habit(id: 'h${i.toString().padLeft(2, '0')}', reminderTime: nine),
    ];

    test('keeps the nearest 200 and refreshes at the first one dropped', () {
      // 20 habits fill exactly 10 days.
      final result = plan(manyHabits(20));

      expect(result.reminders, hasLength(PlanReminders.maxReminders));
      expect(result.reminders.last.moment, moment(9, nine));
      expect(result.refreshAt, moment(10, nine));
    });

    test('can cut in the middle of one moment', () {
      // 15 habits: 13 days are 195, so only 5 fit on the 14th.
      final result = plan(manyHabits(15));

      expect(result.reminders, hasLength(PlanReminders.maxReminders));
      expect(result.reminders.last.habitId, 'h04');
      expect(result.refreshAt, result.reminders.last.moment);
    });
  });

  group('the plan', () {
    test('carries the habit name exactly as typed', () {
      final result = plan([
        habit(name: 'قراءة 10 صفحات 📚', reminderTime: nine),
      ]);

      expect(result.reminders.first.habitName, 'قراءة 10 صفحات 📚');
    });

    test('cannot be changed after it is built', () {
      final result = plan([habit(reminderTime: nine)]);

      expect(result.reminders.clear, throwsUnsupportedError);
    });
  });
}
