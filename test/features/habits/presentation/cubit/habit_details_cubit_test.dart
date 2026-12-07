import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/dev/debug_flags.dart';
import 'package:evolo/features/habits/domain/entities/completion.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/entities/habit_color.dart';
import 'package:evolo/features/habits/domain/entities/habit_history.dart';
import 'package:evolo/features/habits/domain/entities/habit_schedule.dart';
import 'package:evolo/features/habits/domain/repositories/completion_repository.dart';
import 'package:evolo/features/habits/domain/repositories/habit_repository.dart';
import 'package:evolo/features/habits/domain/usecases/get_habit_history.dart';
import 'package:evolo/features/habits/presentation/cubit/habit_details_cubit.dart';
import 'package:evolo/features/habits/presentation/cubit/habit_details_state.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fake_preferences_repository.dart';

class MockHabitRepository extends Mock implements HabitRepository;

class MockCompletionRepository extends Mock implements CompletionRepository;

void main() {
  // 2026-03-18 is a Wednesday.
  CalendarDay march(int day) => CalendarDay(2026, 3, day);

  Habit habitWith({String id = 'h1', String name = 'Read'}) => Habit(
    id: id,
    name: name,
    iconKey: 'book',
    color: HabitColor.orange,
    dailyTarget: 1,
    schedule: HabitSchedule.everyDay(),
    createdAt: DateTime(2026, 3, 10, 9),
  );

  final habit = habitWith();
  final other = habitWith(id: 'h2', name: 'Walk');

  List<Completion> doneOn(List<int> days) => [
    for (final day in days)
      Completion(habitId: 'h1', day: march(day), count: 1, target: 1),
  ];

  // March 15 to 17 done, today still open.
  final threeDays = doneOn([15, 16, 17]);

  late MockHabitRepository habitRepository;
  late MockCompletionRepository completionRepository;
  late StreamController<Either<Failure, List<Habit>>> habitsStream;
  late StreamController<Either<Failure, List<Completion>>> completionsStream;
  late DateTime currentTime;
  late FakePreferencesRepository preferences;

  setUp(() {
    preferences = FakePreferencesRepository();
    currentTime = DateTime(2026, 3, 18, 14);
    habitRepository = MockHabitRepository();
    completionRepository = MockCompletionRepository();
    // Broadcast so `retry()` can listen again after cancelling.
    habitsStream = StreamController<Either<Failure, List<Habit>>>.broadcast();
    completionsStream =
        StreamController<Either<Failure, List<Completion>>>.broadcast();

    when(habitRepository.watchHabits).thenAnswer((_) => habitsStream.stream);
    when(() => completionRepository.watchForHabit('h1'))
        .thenAnswer((_) => completionsStream.stream);
  });

  tearDown(() async {
    await habitsStream.close();
    await completionsStream.close();
  });

  HabitDetailsCubit buildCubit() => HabitDetailsCubit(
    habitRepository,
    completionRepository,
    const GetHabitHistory(),
    preferences,
    habitId: 'h1',
    now: () => currentTime,
  );

  /// Lets queued stream events reach the Cubit.
  Future<void> pump() => Future<void>.delayed(Duration.zero);

  Future<HabitDetailsCubit> loaded() async {
    final cubit = buildCubit();
    addTearDown(cubit.close);
    habitsStream.add(Right([other, habit]));
    completionsStream.add(Right(threeDays));
    await pump();
    return cubit;
  }

  const dbFailure = DatabaseFailure();

  group('loading', () {
    test('starts loading, with nothing selected', () {
      final cubit = buildCubit();
      addTearDown(cubit.close);

      expect(cubit.state, const HabitDetailsState());
      expect(cubit.state.selectedDay, isNull);
    });

    blocTest<HabitDetailsCubit, HabitDetailsState>(
      'emits nothing while the completions are pending',
      build: buildCubit,
      act: (_) => habitsStream.add(Right([habit])),
      expect: () => const <HabitDetailsState>[],
    );

    blocTest<HabitDetailsCubit, HabitDetailsState>(
      'emits nothing while the habits are pending',
      build: buildCubit,
      act: (_) => completionsStream.add(Right(threeDays)),
      expect: () => const <HabitDetailsState>[],
    );

    test('shows the requested habit with its history', () async {
      final cubit = await loaded();

      expect(cubit.state.status, HabitDetailsStatus.success);
      expect(cubit.state.habit, habit);
      expect(cubit.state.history?.streak.current, 3);
      expect(cubit.state.selectedDay?.day, march(18));
      expect(cubit.state.selectedDay?.status, HabitDayStatus.open);
    });

    test('listens to the completions of this habit only', () async {
      await loaded();

      verify(() => completionRepository.watchForHabit('h1')).called(1);
      verifyNever(completionRepository.watchAll);
    });
  });

  group('live updates', () {
    test('a new completion shows by itself', () async {
      final cubit = await loaded();

      completionsStream.add(Right(doneOn([15, 16, 17, 18])));
      await pump();

      expect(cubit.state.history?.streak.current, 4);
      expect(cubit.state.selectedDay?.status, HabitDayStatus.completed);
    });

    test('an edit of the habit shows by itself', () async {
      final cubit = await loaded();

      habitsStream.add(Right([habit.copyWith(name: 'Read more')]));
      await pump();

      expect(cubit.state.habit?.name, 'Read more');
    });

    test('a change to another habit emits nothing', () async {
      final cubit = await loaded();
      final before = cubit.state;

      habitsStream.add(Right([other.copyWith(name: 'Run'), habit]));
      await pump();

      expect(cubit.state, same(before));
    });
  });

  group('not found', () {
    test('an unknown habit, without waiting for completions', () async {
      final cubit = buildCubit();
      addTearDown(cubit.close);

      habitsStream.add(Right([other]));
      await pump();

      expect(cubit.state.status, HabitDetailsStatus.notFound);
      expect(cubit.state.habit, isNull);
    });

    test('a habit deleted while on screen', () async {
      final cubit = await loaded();

      habitsStream.add(Right([other]));
      await pump();

      expect(cubit.state.status, HabitDetailsStatus.notFound);
      expect(cubit.state.history, isNull);
    });
  });

  group('selecting a day', () {
    test('describes the picked day', () async {
      final cubit = await loaded();

      cubit.selectDay(march(14));

      expect(cubit.state.pickedDay, march(14));
      expect(cubit.state.selectedDay?.status, HabitDayStatus.missed);
    });

    test('picking today goes back to following it', () async {
      final cubit = await loaded();
      cubit
        ..selectDay(march(14))
        ..selectDay(march(18));

      expect(cubit.state.pickedDay, isNull);
      expect(cubit.state.selectedDay?.day, march(18));
    });

    test(
      'ignores future days, days before the habit and unknown days',
      () async {
        final cubit = await loaded();
        final before = cubit.state;

        cubit
          ..selectDay(march(19))
          ..selectDay(march(9))
          ..selectDay(CalendarDay(2020, 1, 1));

        expect(cubit.state, same(before));
      },
    );

    test('does nothing while loading', () {
      final cubit = buildCubit();
      addTearDown(cubit.close);

      cubit.selectDay(march(14));

      expect(cubit.state, const HabitDetailsState());
    });

    test('the pick survives new data and a retry', () async {
      final cubit = await loaded();
      cubit.selectDay(march(14));

      completionsStream.add(Right(doneOn([14, 15, 16, 17])));
      await pump();
      expect(cubit.state.selectedDay?.status, HabitDayStatus.completed);

      completionsStream.add(const Left(dbFailure));
      await pump();
      await cubit.retry();
      habitsStream.add(Right([habit]));
      completionsStream.add(Right(threeDays));
      await pump();

      expect(cubit.state.selectedDay?.day, march(14));
    });
  });

  group('a new day', () {
    test('an unpicked selection follows today', () async {
      final cubit = await loaded();

      currentTime = DateTime(2026, 3, 19, 8);
      cubit.refreshToday();

      expect(cubit.state.selectedDay?.day, march(19));
    });

    test('a picked day stays put', () async {
      final cubit = await loaded();
      cubit.selectDay(march(14));

      currentTime = DateTime(2026, 3, 19, 8);
      cubit.refreshToday();

      expect(cubit.state.selectedDay?.day, march(14));
    });

    test('refreshToday does nothing on the same day', () async {
      final cubit = await loaded();
      final before = cubit.state;

      currentTime = DateTime(2026, 3, 18, 23);
      cubit.refreshToday();

      expect(cubit.state, same(before));
    });
  });

  group('failure and retry', () {
    test('a failure of the habits stream', () async {
      final cubit = await loaded();

      habitsStream.add(const Left(dbFailure));
      await pump();

      expect(cubit.state.status, HabitDetailsStatus.failure);
      expect(cubit.state.failure, dbFailure);
    });

    test('a failure of the completions stream', () async {
      final cubit = await loaded();

      completionsStream.add(const Left(dbFailure));
      await pump();

      expect(cubit.state.status, HabitDetailsStatus.failure);
    });

    test('retry shows loading, then the data again', () async {
      final cubit = await loaded();
      habitsStream.add(const Left(dbFailure));
      await pump();

      await cubit.retry();
      expect(cubit.state.status, HabitDetailsStatus.loading);

      habitsStream.add(Right([habit]));
      completionsStream.add(Right(threeDays));
      await pump();
      expect(cubit.state.status, HabitDetailsStatus.success);
    });

    test('a double retry subscribes only once more', () async {
      final cubit = await loaded();

      await Future.wait([cubit.retry(), cubit.retry()]);

      // Once at the start and once for the two retries.
      verify(habitRepository.watchHabits).called(2);
    });
  });

  group('close', () {
    test('cancels both subscriptions', () async {
      final cubit = buildCubit();

      await cubit.close();

      expect(habitsStream.hasListener, isFalse);
      expect(completionsStream.hasListener, isFalse);
    });

    test('during a retry leaves no subscription behind', () async {
      final cubit = buildCubit();

      final retrying = cubit.retry();
      await cubit.close();
      await retrying;

      expect(habitsStream.hasListener, isFalse);
      expect(completionsStream.hasListener, isFalse);
    });
  });

  group('slow loading', () {
    tearDown(() {
      // A static flag leaks between tests: always leave it off.
      DebugFlags.simulateSlowLoading = false;
    });

    test('subscribes at once when slow loading is off', () {
      final cubit = buildCubit();
      addTearDown(cubit.close);

      verify(() => habitRepository.watchHabits()).called(1);
      verify(() => completionRepository.watchForHabit('h1')).called(1);
    });

    test('waits two seconds before subscribing when slow loading is on', () {
      fakeAsync((async) {
        DebugFlags.simulateSlowLoading = true;
        final cubit = buildCubit();
        addTearDown(cubit.close);

        expect(cubit.state.status, HabitDetailsStatus.loading);
        verifyNever(() => habitRepository.watchHabits());
        verifyNever(() => completionRepository.watchForHabit('h1'));
        async.elapse(const Duration(seconds: 1));
        verifyNever(() => habitRepository.watchHabits());
        async.elapse(const Duration(seconds: 1));
        verify(() => habitRepository.watchHabits()).called(1);
        verify(() => completionRepository.watchForHabit('h1')).called(1);

        habitsStream.add(Right([other, habit]));
        completionsStream.add(Right(threeDays));
        async.flushMicrotasks();
        expect(cubit.state.status, HabitDetailsStatus.success);
      });
    });
  });
}
