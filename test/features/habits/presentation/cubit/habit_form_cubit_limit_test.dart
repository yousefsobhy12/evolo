import 'package:evolo/core/entitlements/entitlements.dart';
import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/entities/habit_color.dart';
import 'package:evolo/features/habits/domain/entities/habit_schedule.dart';
import 'package:evolo/features/habits/domain/repositories/habit_repository.dart';
import 'package:evolo/features/habits/presentation/cubit/habit_form_cubit.dart';
import 'package:evolo/features/habits/presentation/cubit/habit_form_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockHabitRepository extends Mock implements HabitRepository {}

class _Limited implements Entitlements {
  const _Limited(this.maxHabits);

  @override
  final int? maxHabits;
}

/// The habit limit of a plan, as the add form applies it.
void main() {
  Habit habit(String id) => Habit(
    id: id,
    name: 'Habit $id',
    iconKey: 'book',
    color: HabitColor.green,
    dailyTarget: 1,
    schedule: HabitSchedule.everyDay(),
    createdAt: DateTime(2026, 11, 1, 9),
  );

  late MockHabitRepository repository;

  // `any()` calls have to run inside when() / verify(), hence the closure.
  Future<Either<Failure, Habit>> anyCreate() => repository.createHabit(
    name: any(named: 'name'),
    iconKey: any(named: 'iconKey'),
    color: any(named: 'color'),
    dailyTarget: any(named: 'dailyTarget'),
    schedule: any(named: 'schedule'),
  );

  setUpAll(() {
    registerFallbackValue(HabitColor.orange);
    registerFallbackValue(HabitSchedule.everyDay());
    registerFallbackValue(habit('x'));
  });

  setUp(() {
    repository = MockHabitRepository();
    when(anyCreate).thenAnswer((_) async => Right(habit('new')));
    when(() => repository.updateHabit(any()))
        .thenAnswer((_) async => const Right(unit));
    when(() => repository.getHabit('h1'))
        .thenAnswer((_) async => Right(habit('h1')));
  });

  void storedHabits(int count) {
    when(() => repository.watchHabits()).thenAnswer(
      (_) => Stream<Either<Failure, List<Habit>>>.value(
        Right([for (var i = 0; i < count; i++) habit('h$i')]),
      ),
    );
  }

  HabitFormCubit adding({int? limit}) {
    final cubit = HabitFormCubit(
      repository,
      defaultIconKey: 'water',
      entitlements: _Limited(limit),
    )..nameChanged('Read');
    addTearDown(cubit.close);
    return cubit;
  }

  test('at the limit: nothing is created and the user is told', () async {
    storedHabits(2);
    final cubit = adding(limit: 2);

    await cubit.submit();

    expect(cubit.state.status, HabitFormStatus.ready);
    expect(
      cubit.state.actionFailure,
      const ValidationFailure(ValidationReason.habitLimitReached),
    );
    verifyNever(anyCreate);
  });

  test('the message is shown once, then it is gone', () async {
    storedHabits(2);
    final cubit = adding(limit: 2);
    await cubit.submit();

    cubit.dismissActionFailure();

    expect(cubit.state.actionFailure, isNull);
  });

  test('the typed fields are kept when the limit says no', () async {
    storedHabits(2);
    final cubit = adding(limit: 2);

    await cubit.submit();

    expect(cubit.state.name, 'Read');
  });

  test('one below the limit: the habit is created', () async {
    storedHabits(1);
    final cubit = adding(limit: 2);

    await cubit.submit();

    expect(cubit.state.status, HabitFormStatus.saved);
    verify(anyCreate).called(1);
  });

  test('the form is locked while the limit is being checked', () async {
    storedHabits(5);
    final cubit = adding(limit: 2);
    final statuses = <HabitFormStatus>[];
    final subscription = cubit.stream.listen(
      (state) => statuses.add(state.status),
    );
    addTearDown(subscription.cancel);

    await cubit.submit();
    await Future<void>.delayed(Duration.zero);

    expect(statuses, [HabitFormStatus.saving, HabitFormStatus.ready]);
  });

  test('with no limit the habits are not even read', () async {
    final cubit = adding();

    await cubit.submit();

    expect(cubit.state.status, HabitFormStatus.saved);
    verifyNever(() => repository.watchHabits());
  });

  test('habits that cannot be read do not block the save', () async {
    when(() => repository.watchHabits()).thenAnswer(
      (_) => Stream<Either<Failure, List<Habit>>>.value(
        const Left(DatabaseFailure()),
      ),
    );
    final cubit = adding(limit: 1);

    await cubit.submit();

    expect(cubit.state.status, HabitFormStatus.saved);
    verify(anyCreate).called(1);
  });

  test('editing is never blocked, even over the limit', () async {
    storedHabits(5);
    final cubit = HabitFormCubit(
      repository,
      defaultIconKey: 'water',
      habitId: 'h1',
      entitlements: const _Limited(2),
    );
    addTearDown(cubit.close);
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    cubit.nameChanged('Read more');

    await cubit.submit();

    expect(cubit.state.status, HabitFormStatus.saved);
    verifyNever(() => repository.watchHabits());
  });
}
