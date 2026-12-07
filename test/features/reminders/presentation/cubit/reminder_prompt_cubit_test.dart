import 'dart:async';

import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/features/habits/domain/entities/completion.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/entities/reminder_time.dart';
import 'package:evolo/features/habits/domain/repositories/completion_repository.dart';
import 'package:evolo/features/habits/domain/repositories/habit_repository.dart';
import 'package:evolo/features/reminders/domain/entities/notification_status.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_prompt.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_texts.dart';
import 'package:evolo/features/reminders/domain/repositories/reminder_prompt_repository.dart';
import 'package:evolo/features/reminders/domain/services/reminder_scheduler.dart';
import 'package:evolo/features/reminders/domain/services/reminder_sync.dart';
import 'package:evolo/features/reminders/presentation/cubit/reminder_prompt_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fake_reminder_scheduler.dart';
import '../../../../helpers/habit_fixtures.dart';

class MockHabitRepository extends Mock implements HabitRepository;

class MockCompletionRepository extends Mock implements CompletionRepository;

class MockReminderScheduler extends Mock implements ReminderScheduler;

class MockReminderPromptRepository extends Mock
    implements ReminderPromptRepository;

void main() {
  late MockHabitRepository habits;
  late MockCompletionRepository completions;
  late MockReminderScheduler scheduler;
  late MockReminderPromptRepository repository;
  late FakeReminderScheduler fakeScheduler;
  late ReminderSync sync;
  late StreamController<Either<Failure, List<Habit>>> stream;
  late StreamController<Either<Failure, List<Completion>>> completionStream;
  var dismissed = false;

  final plain = todayItem().habit;
  final reminding = plain.copyWith(reminderTime: () => ReminderTime(9, 0));

  const texts = ReminderTexts(
    channelName: 'تذكير العادات',
    channelDescription: 'وصف',
    reminderBody: 'حان وقت عادتك',
    refreshTitle: 'افتح Evolo',
    refreshBody: 'عشان تذكيراتك تستمر',
  );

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

  Future<void> emitData(List<Habit> current) async {
    stream.add(Right(current));
    completionStream.add(const Right<Failure, List<Completion>>([]));
    await pump();
  }

  Future<ReminderPromptCubit> cubitWith(Habit habit) async {
    final cubit = ReminderPromptCubit(habits, scheduler, repository, sync);
    addTearDown(cubit.close);
    await emitData([habit]);
    return cubit;
  }

  /// Makes the next sync fail, then delivers the data again.
  Future<void> failSync(List<Habit> current) async {
    fakeScheduler.result = const Left(NotificationFailure());
    await emitData(current);
  }

  setUp(() {
    habits = MockHabitRepository();
    completions = MockCompletionRepository();
    scheduler = MockReminderScheduler();
    repository = MockReminderPromptRepository();
    fakeScheduler = FakeReminderScheduler();
    // Broadcast: both the sync and the cubit listen to the habits.
    stream = StreamController<Either<Failure, List<Habit>>>.broadcast();
    completionStream = StreamController<Either<Failure, List<Completion>>>();
    addTearDown(stream.close);
    addTearDown(completionStream.close);
    dismissed = false;
    when(habits.watchHabits).thenAnswer((_) => stream.stream);
    when(completions.watchAll).thenAnswer((_) => completionStream.stream);
    sync = ReminderSync(
      habits: habits,
      completions: completions,
      scheduler: fakeScheduler,
      textsFor: (_) => texts,
      languageCode: 'ar',
      debounce: Duration.zero,
    )..start();
    addTearDown(sync.dispose);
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

  test(
    'a failed sync shows the warning instead of the permission card',
    () async {
      stubStatus(allowed: false);
      final cubit = await cubitWith(reminding);
      expect(cubit.state, ReminderPrompt.notificationsOff);

      await failSync([reminding]);

      expect(cubit.state, ReminderPrompt.syncFailed);
    },
  );

  test('a sync failure already present at start shows the warning', () async {
    fakeScheduler.result = const Left(NotificationFailure());
    await emitData([reminding]);
    expect(sync.status.failure, isNotNull);

    final cubit = ReminderPromptCubit(habits, scheduler, repository, sync);
    addTearDown(cubit.close);
    stream.add(Right([reminding]));
    await pump();

    expect(cubit.state, ReminderPrompt.syncFailed);
  });

  test('no warning when nothing reminds, even if the sync fails', () async {
    final cubit = await cubitWith(plain);
    expect(cubit.state, ReminderPrompt.setUp);

    await failSync([plain]);

    expect(cubit.state, ReminderPrompt.setUp);
  });

  test('retrying runs the sync again and clears the warning', () async {
    fakeScheduler.result = const Left(NotificationFailure());
    final cubit = await cubitWith(reminding);
    expect(cubit.state, ReminderPrompt.syncFailed);

    fakeScheduler.result = null;
    cubit.retrySync();
    await pump();

    expect(cubit.state, ReminderPrompt.none);
    expect(fakeScheduler.plans, hasLength(2));
  });

  test('a recovered sync clears the warning', () async {
    final cubit = await cubitWith(reminding);
    await failSync([reminding]);
    expect(cubit.state, ReminderPrompt.syncFailed);

    fakeScheduler.result = null;
    await emitData([reminding]);

    expect(cubit.state, ReminderPrompt.none);
  });
}
