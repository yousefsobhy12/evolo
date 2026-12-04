import 'dart:async';

import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/entities/reminder_time.dart';
import 'package:evolo/features/habits/domain/repositories/habit_repository.dart';
import 'package:evolo/features/reminders/domain/entities/notification_status.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_prompt.dart';
import 'package:evolo/features/reminders/domain/repositories/reminder_prompt_repository.dart';
import 'package:evolo/features/reminders/domain/services/reminder_scheduler.dart';
import 'package:evolo/features/reminders/presentation/cubit/reminder_prompt_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/habit_fixtures.dart';

class MockHabitRepository extends Mock implements HabitRepository;

class MockReminderScheduler extends Mock implements ReminderScheduler;

class MockReminderPromptRepository extends Mock
    implements ReminderPromptRepository;

void main() {
  late MockHabitRepository habits;
  late MockReminderScheduler scheduler;
  late MockReminderPromptRepository repository;
  late StreamController<Either<Failure, List<Habit>>> stream;
  var dismissed = false;

  final plain = todayItem().habit;
  final reminding = plain.copyWith(reminderTime: () => ReminderTime(9, 0));

  void stubStatus({bool allowed = true, bool exact = true}) =>
      when(scheduler.checkStatus).thenAnswer(
        (_) async => Right<Failure, NotificationStatus>(
          NotificationStatus(
            notificationsAllowed: allowed,
            exactAlarmsAllowed: exact,
          ),
        ),
      );

  Future<void> pump() async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<ReminderPromptCubit> cubitWith(Habit habit) async {
    final cubit = ReminderPromptCubit(habits, scheduler, repository);
    addTearDown(cubit.close);
    stream.add(Right([habit]));
    await pump();
    return cubit;
  }

  setUp(() {
    habits = MockHabitRepository();
    scheduler = MockReminderScheduler();
    repository = MockReminderPromptRepository();
    stream = StreamController<Either<Failure, List<Habit>>>();
    addTearDown(stream.close);
    dismissed = false;
    when(habits.watchHabits).thenAnswer((_) => stream.stream);
    when(repository.isSetUpDismissed)
        .thenAnswer((_) async => Right<Failure, bool>(dismissed));
    when(repository.dismissSetUp).thenAnswer((_) async {
      dismissed = true;
      return const Right<Failure, Unit>(unit);
    });
    when(scheduler.openNotificationSettings)
        .thenAnswer((_) async => const Right<Failure, Unit>(unit));
    when(scheduler.openExactAlarmSettings)
        .thenAnswer((_) async => const Right<Failure, Unit>(unit));
    stubStatus();
  });

  test('follows the habits', () async {
    final cubit = await cubitWith(plain);
    expect(cubit.state, ReminderPrompt.setUp);

    stream.add(Right([reminding]));
    await pump();

    expect(cubit.state, ReminderPrompt.none);
  });

  test('a failed read of the habits hides the card', () async {
    final cubit = await cubitWith(plain);

    stream.add(const Left(DatabaseFailure()));
    await pump();

    expect(cubit.state, ReminderPrompt.none);
  });

  test('dismissing the invitation hides it', () async {
    final cubit = await cubitWith(plain);

    await cubit.dismissSetUp();

    expect(cubit.state, ReminderPrompt.none);
  });

  test('opens the page that matches the warning', () async {
    stubStatus(allowed: false);
    final cubit = await cubitWith(reminding);
    await cubit.openSettings();
    verify(scheduler.openNotificationSettings).called(1);

    stubStatus(exact: false);
    await cubit.refresh();
    expect(cubit.state, ReminderPrompt.inexact);
    await cubit.openSettings();
    verify(scheduler.openExactAlarmSettings).called(1);
  });

  test('never asks for the permission', () async {
    stubStatus(allowed: false);

    await cubitWith(reminding);

    verifyNever(scheduler.requestNotificationPermission);
  });
}
