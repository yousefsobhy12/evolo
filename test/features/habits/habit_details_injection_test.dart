import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:evolo/core/database/app_database.dart';
import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/features/habits/domain/entities/habit_color.dart';
import 'package:evolo/features/habits/domain/entities/habit_history.dart';
import 'package:evolo/features/habits/domain/entities/habit_schedule.dart';
import 'package:evolo/features/habits/domain/repositories/completion_repository.dart';
import 'package:evolo/features/habits/domain/repositories/habit_repository.dart';
import 'package:evolo/features/habits/habits_injection.dart';
import 'package:evolo/features/habits/presentation/cubit/habit_details_cubit.dart';
import 'package:evolo/features/habits/presentation/cubit/habit_details_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../../helpers/register_preferences.dart';

/// The details Cubit as the Router will get it:
/// `getIt<HabitDetailsCubit>(param1: habitId)`, on a real database.
void main() {
  late GetIt getIt;

  setUp(() {
    getIt = GetIt.asNewInstance();
    addTearDown(getIt.reset);
    getIt.registerSingleton<AppDatabase>(
      AppDatabase(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      ),
      dispose: (database) => database.close(),
    );
    registerPreferences(getIt);
    registerHabitsFeature(getIt);
  });

  Future<HabitDetailsState> waitFor(
    HabitDetailsCubit cubit,
    bool Function(HabitDetailsState) test,
  ) async {
    if (test(cubit.state)) return cubit.state;
    return await cubit.stream
        .firstWhere(test)
        .timeout(const Duration(seconds: 5));
  }

  test('loads a habit, follows a completion, then sees it deleted', () async {
    final habits = getIt<HabitRepository>();
    final habit = (await habits.createHabit(
      name: 'Read',
      iconKey: 'book',
      color: HabitColor.green,
      dailyTarget: 1,
      schedule: HabitSchedule.everyDay(),
    )).getOrElse((_) => fail('createHabit should succeed'));

    final cubit = getIt<HabitDetailsCubit>(param1: habit.id);
    addTearDown(cubit.close);
    await waitFor(cubit, (s) => s.status == HabitDetailsStatus.success);

    await getIt<CompletionRepository>().setCount(
      habitId: habit.id,
      day: CalendarDay.fromDateTime(habit.createdAt),
      count: 1,
    );
    final completed = await waitFor(
      cubit,
      (s) => s.history?.streak.current == 1,
    );
    expect(completed.selectedDay?.status, HabitDayStatus.completed);

    await habits.deleteHabit(habit.id);
    await waitFor(cubit, (s) => s.status == HabitDetailsStatus.notFound);
  });

  test('every resolve is a new Cubit', () {
    final first = getIt<HabitDetailsCubit>(param1: 'a');
    final second = getIt<HabitDetailsCubit>(param1: 'a');
    addTearDown(first.close);
    addTearDown(second.close);

    expect(identical(first, second), isFalse);
  });
}
