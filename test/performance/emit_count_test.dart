import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:evolo/core/database/app_database.dart';
import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/features/habits/data/repositories/completion_repository_impl.dart';
import 'package:evolo/features/habits/data/repositories/habit_repository_impl.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/entities/habit_color.dart';
import 'package:evolo/features/habits/domain/entities/habit_schedule.dart';
import 'package:evolo/features/habits/domain/usecases/get_today_items.dart';
import 'package:evolo/features/habits/presentation/cubit/today_cubit.dart';
import 'package:evolo/features/habits/presentation/cubit/today_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_preferences_repository.dart';

/// One tap on the check circle must move the screen once: a tap that
/// re-emits the whole list per habit, or per row, would rebuild every card
/// for every tap.
void main() {
  late AppDatabase db;
  late HabitRepositoryImpl habits;
  late CompletionRepositoryImpl completions;
  late DateTime clock;
  var idCounter = 0;

  final firstDay = CalendarDay(2025, 11, 22);

  setUp(() {
    idCounter = 0;
    clock = DateTime(2025, 11, 22, 9);
    db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    habits = HabitRepositoryImpl(
      db.habitsDao,
      generateId: () => 'h${++idCounter}',
      now: () => clock,
    );
    completions = CompletionRepositoryImpl(db.completionsDao);
  });

  tearDown(() => db.close());

  /// 10 habits, each with a year of completions behind it.
  Future<List<Habit>> seed() async {
    final created = <Habit>[];
    for (var i = 0; i < 10; i++) {
      final result = await habits.createHabit(
        name: 'Habit $i',
        iconKey: 'book',
        color: HabitColor.orange,
        dailyTarget: 1,
        schedule: HabitSchedule.everyDay(),
      );
      created.add(result.getOrElse((_) => fail('createHabit should succeed')));
    }
    final days = [for (var i = 0; i < 365; i++) firstDay.addDays(i)];
    await db.batch((batch) {
      batch.insertAll(db.completions, [
        for (final habit in created)
          for (final day in days)
            CompletionsCompanion.insert(
              habitId: habit.id,
              day: day,
              count: 1,
              target: 1,
            ),
      ]);
    });
    return created;
  }

  Future<void> pumpEvents() async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<void> waitForSuccess(TodayCubit cubit) async {
    for (var i = 0; i < 100; i++) {
      if (cubit.state.status == TodayStatus.success) return;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    fail('Today never loaded: ${cubit.state.status}');
  }

  test('one completion tap emits one state', () async {
    final created = await seed();
    // A year later: today is open on every habit.
    clock = DateTime(2026, 11, 22, 14);

    final cubit = TodayCubit(
      habits,
      completions,
      const GetTodayItems(),
      FakePreferencesRepository(),
      now: () => clock,
    );
    addTearDown(cubit.close);
    await waitForSuccess(cubit);
    expect(cubit.state.items, hasLength(10));

    final states = <TodayState>[];
    final subscription = cubit.stream.listen(states.add);
    addTearDown(subscription.cancel);

    final first = cubit.state.items.firstWhere(
      (item) => item.habit.id == created.first.id,
    );
    await cubit.tapCheck(first);
    await pumpEvents();

    expect(states, hasLength(1));
    expect(states.single.items.length, 10);
    expect(states.single.items.first.count, 1);
  });
}
