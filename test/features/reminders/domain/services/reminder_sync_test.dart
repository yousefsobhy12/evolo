import 'dart:async';
import 'dart:math';

import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/features/habits/domain/entities/completion.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/entities/habit_color.dart';
import 'package:evolo/features/habits/domain/entities/habit_schedule.dart';
import 'package:evolo/features/habits/domain/entities/reminder_time.dart';
import 'package:evolo/features/habits/domain/repositories/completion_repository.dart';
import 'package:evolo/features/habits/domain/repositories/habit_repository.dart';
import 'package:evolo/features/reminders/domain/entities/notification_status.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_plan.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_sync_status.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_texts.dart';
import 'package:evolo/features/reminders/domain/entities/schedule_report.dart';
import 'package:evolo/features/reminders/domain/services/reminder_scheduler.dart';
import 'package:evolo/features/reminders/domain/services/reminder_sync.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class _MockHabits extends Mock implements HabitRepository {}

class _MockCompletions extends Mock implements CompletionRepository {}

/// Records what it is asked to schedule. [gate] holds a call open, so a test
/// can change the data while a sync is in progress.
class _FakeScheduler implements ReminderScheduler {
  final List<ReminderPlan> plans = [];
  final List<ReminderTexts> texts = [];
  Completer<void>? gate;
  Either<Failure, ScheduleReport>? result;
  Object? throws;

  int _running = 0;
  int maxRunning = 0;

  @override
  Future<Either<Failure, ScheduleReport>> replaceAll(
    ReminderPlan plan,
    ReminderTexts words,
  ) async {
    _running++;
    maxRunning = max(maxRunning, _running);
    plans.add(plan);
    texts.add(words);
    final held = gate;
    if (held != null) await held.future;
    _running--;
    if (throws case final error?) throw error;
    return result ??
        Right(
          ScheduleReport(scheduledCount: plan.reminders.length, isExact: true),
        );
  }

  @override
  Future<Either<Failure, bool>> requestNotificationPermission() =>
      throw UnimplementedError('sync must never ask for the permission');

  @override
  Future<Either<Failure, NotificationStatus>> checkStatus() =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, Unit>> openNotificationSettings() =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, Unit>> openExactAlarmSettings() =>
      throw UnimplementedError();
}

void main() {
  const arabic = ReminderTexts(
    channelName: 'تذكير العادات',
    channelDescription: 'وصف',
    reminderBody: 'حان وقت عادتك',
    refreshTitle: 'افتح Evolo',
    refreshBody: 'عشان تذكيراتك تستمر',
  );
  const english = ReminderTexts(
    channelName: 'Habit reminders',
    channelDescription: 'Description',
    reminderBody: 'Time for your habit',
    refreshTitle: 'Open Evolo',
    refreshBody: 'So your reminders continue',
  );

  ReminderTexts textsFor(String code) => code == 'en' ? english : arabic;

  // Sunday 2026-03-01, 08:00 local time.
  final eightAm = DateTime(2026, 3, 1, 8);

  Habit habit({String id = 'h1', ReminderTime? reminderTime}) => Habit(
    id: id,
    name: 'Habit $id',
    iconKey: 'book',
    color: HabitColor.orange,
    dailyTarget: 1,
    schedule: HabitSchedule.everyDay(),
    createdAt: DateTime(2026, 2, 20, 12),
    reminderTime: reminderTime,
  );

  late _MockHabits habitRepository;
  late _MockCompletions completionRepository;
  late StreamController<Either<Failure, List<Habit>>> habitStream;
  late StreamController<Either<Failure, List<Completion>>> completionStream;
  late _FakeScheduler scheduler;
  late ReminderSync sync;

  ReminderSync build({
    Duration debounce = Duration.zero,
    String languageCode = 'ar',
  }) => ReminderSync(
    habits: habitRepository,
    completions: completionRepository,
    scheduler: scheduler,
    textsFor: textsFor,
    languageCode: languageCode,
    now: () => eightAm,
    debounce: debounce,
  );

  void emitHabits(List<Habit> habits) => habitStream.add(Right(habits));
  void emitCompletions(List<Completion> completions) =>
      completionStream.add(Right(completions));

  setUp(() {
    habitRepository = _MockHabits();
    completionRepository = _MockCompletions();
    // Broadcast: a test may start a second ReminderSync on the same streams.
    habitStream = StreamController.broadcast();
    completionStream = StreamController.broadcast();
    scheduler = _FakeScheduler();

    when(habitRepository.watchHabits).thenAnswer((_) => habitStream.stream);
    when(
      completionRepository.watchAll,
    ).thenAnswer((_) => completionStream.stream);

    sync = build()..start();
  });

  tearDown(() async {
    await sync.dispose();
    await habitStream.close();
    await completionStream.close();
  });

  group('when it syncs', () {
    test('waits until both streams have answered', () async {
      emitHabits([habit()]);
      await pumpEventQueue();
      expect(scheduler.plans, isEmpty);

      emitCompletions(const []);
      await pumpEventQueue();
      expect(scheduler.plans, hasLength(1));
    });

    test('plans the reminders of the habits it was given', () async {
      emitHabits([habit(reminderTime: ReminderTime(9, 0))]);
      emitCompletions(const []);
      await pumpEventQueue();

      final reminders = scheduler.plans.single.reminders;
      expect(reminders.first.habitId, 'h1');
      expect(reminders.first.moment.time, ReminderTime(9, 0));
      expect(reminders.first.moment.day.day, 1);
    });

    test('a habit without a reminder still goes through, to clear', () async {
      emitHabits([habit()]);
      emitCompletions(const []);
      await pumpEventQueue();

      expect(scheduler.plans.single.reminders, isEmpty);
    });

    test('a completed habit leaves today out of the plan', () async {
      emitHabits([habit(reminderTime: ReminderTime(9, 0))]);
      emitCompletions([
        Completion(
          habitId: 'h1',
          day: CalendarDay(2026, 3, 1),
          count: 1,
          target: 1,
        ),
      ]);
      await pumpEventQueue();

      expect(scheduler.plans.single.reminders.first.moment.day.day, 2);
    });

    test('every change after that syncs again', () async {
      emitHabits([habit()]);
      emitCompletions(const []);
      await pumpEventQueue();

      emitHabits([habit(), habit(id: 'h2')]);
      await pumpEventQueue();
      emitCompletions(const []);
      await pumpEventQueue();

      expect(scheduler.plans, hasLength(3));
    });

    test('coming back to the foreground syncs the same data again', () async {
      emitHabits([habit()]);
      emitCompletions(const []);
      await pumpEventQueue();

      sync.onResumed();
      await pumpEventQueue();

      expect(scheduler.plans, hasLength(2));
    });

    test('a new language syncs with its own words', () async {
      emitHabits([habit()]);
      emitCompletions(const []);
      await pumpEventQueue();

      sync.onLanguageChanged('en');
      await pumpEventQueue();

      expect(scheduler.texts, [arabic, english]);
    });

    test('the same language again does nothing', () async {
      emitHabits([habit()]);
      emitCompletions(const []);
      await pumpEventQueue();

      sync.onLanguageChanged('ar');
      await pumpEventQueue();

      expect(scheduler.plans, hasLength(1));
    });

    test('a language change before the data arrives is not lost', () async {
      sync.onLanguageChanged('en');
      emitHabits([habit()]);
      emitCompletions(const []);
      await pumpEventQueue();

      expect(scheduler.texts.single, english);
    });
  });

  group('timing', () {
    test('changes close together become one sync', () async {
      await sync.dispose();
      sync = build(debounce: const Duration(milliseconds: 40))..start();

      emitHabits([habit(reminderTime: ReminderTime(9, 0))]);
      emitCompletions(const []);
      emitHabits([habit()]);
      emitCompletions(const []);
      await Future<void>.delayed(const Duration(milliseconds: 200));

      expect(scheduler.plans, hasLength(1));
      // It used the latest habits (no reminder), not the first.
      expect(scheduler.plans.single.reminders, isEmpty);
    });

    test('never runs two syncs at once, and ends on the latest data', () async {
      final gate = scheduler.gate = Completer<void>();
      emitHabits([habit()]);
      emitCompletions(const []);
      await pumpEventQueue();
      expect(scheduler.plans, hasLength(1));

      // Arrives while the first one is still with the system.
      emitHabits([habit(reminderTime: ReminderTime(9, 0))]);
      await pumpEventQueue();
      expect(scheduler.plans, hasLength(1));

      scheduler.gate = null;
      gate.complete();
      await pumpEventQueue();

      expect(scheduler.plans, hasLength(2));
      expect(scheduler.maxRunning, 1);
      expect(scheduler.plans.last.reminders, isNotEmpty);
    });

    test('several changes during one sync cost only one more', () async {
      final gate = scheduler.gate = Completer<void>();
      emitHabits([habit()]);
      emitCompletions(const []);
      await pumpEventQueue();

      emitHabits([habit(id: 'a')]);
      await pumpEventQueue();
      emitHabits([habit(id: 'b')]);
      await pumpEventQueue();
      sync.onResumed();
      await pumpEventQueue();

      scheduler.gate = null;
      gate.complete();
      await pumpEventQueue();

      expect(scheduler.plans, hasLength(2));
    });
  });

  group('when the data fails', () {
    test('does not schedule, and says why', () async {
      habitStream.add(const Left(DatabaseFailure()));
      emitCompletions(const []);
      await pumpEventQueue();

      expect(scheduler.plans, isEmpty);
      expect(
        sync.status,
        const ReminderSyncStatus(failure: DatabaseFailure()),
      );
    });

    test('schedules by itself once the data is back', () async {
      habitStream.add(const Left(DatabaseFailure()));
      emitCompletions(const []);
      await pumpEventQueue();

      emitHabits([habit()]);
      await pumpEventQueue();

      expect(scheduler.plans, hasLength(1));
      expect(sync.status.failure, isNull);
      expect(sync.status.report, isNotNull);
    });

    test('a failing stream blocks syncs from the other one', () async {
      emitHabits([habit()]);
      emitCompletions(const []);
      await pumpEventQueue();
      expect(scheduler.plans, hasLength(1));

      habitStream.add(const Left(DatabaseFailure()));
      await pumpEventQueue();
      emitCompletions(const []);
      await pumpEventQueue();

      expect(scheduler.plans, hasLength(1));
    });

    test('a stream error is reported, not thrown', () async {
      habitStream.addError(StateError('boom'));
      emitCompletions(const []);
      await pumpEventQueue();

      expect(sync.status.failure, isA<UnexpectedFailure>());
      expect(scheduler.plans, isEmpty);
    });
  });

  group('when the system fails', () {
    test('reports the failure, and the next change tries again', () async {
      scheduler.result = const Left(NotificationFailure());
      emitHabits([habit()]);
      emitCompletions(const []);
      await pumpEventQueue();
      expect(
        sync.status,
        const ReminderSyncStatus(failure: NotificationFailure()),
      );

      scheduler.result = null;
      sync.onResumed();
      await pumpEventQueue();

      expect(sync.status.failure, isNull);
      expect(sync.status.report, isNotNull);
    });

    test('something thrown becomes a failure and the sync survives', () async {
      scheduler.throws = StateError('boom');
      emitHabits([habit()]);
      emitCompletions(const []);
      await pumpEventQueue();
      expect(sync.status.failure, isA<UnexpectedFailure>());

      scheduler.throws = null;
      sync.onResumed();
      await pumpEventQueue();

      expect(sync.status.failure, isNull);
    });
  });

  group('status', () {
    test('starts idle', () {
      expect(sync.status, ReminderSyncStatus.idle);
    });

    test('reports what the system accepted', () async {
      final seen = <ReminderSyncStatus>[];
      final subscription = sync.statuses.listen(seen.add);

      emitHabits([habit(reminderTime: ReminderTime(9, 0))]);
      emitCompletions(const []);
      await pumpEventQueue();
      await subscription.cancel();

      expect(seen, hasLength(1));
      expect(seen.single.report?.isExact, isTrue);
      expect(
        seen.single.report?.scheduledCount,
        scheduler.plans.single.reminders.length,
      );
    });

    test('an unchanged outcome is not announced twice', () async {
      final seen = <ReminderSyncStatus>[];
      final subscription = sync.statuses.listen(seen.add);

      emitHabits([habit()]);
      emitCompletions(const []);
      await pumpEventQueue();
      sync.onResumed();
      await pumpEventQueue();
      await subscription.cancel();

      expect(scheduler.plans, hasLength(2));
      expect(seen, hasLength(1));
    });
  });

  group('lifecycle', () {
    test('starting twice listens once', () async {
      sync.start();

      verify(habitRepository.watchHabits).called(1);
      verify(completionRepository.watchAll).called(1);
    });

    test('after dispose nothing is scheduled and the stream ends', () async {
      final done = expectLater(sync.statuses, emitsDone);

      await sync.dispose();
      emitHabits([habit()]);
      emitCompletions(const []);
      await pumpEventQueue();

      expect(scheduler.plans, isEmpty);
      await done;
    });

    test('disposing while a sync is running does not throw', () async {
      final gate = scheduler.gate = Completer<void>();
      emitHabits([habit()]);
      emitCompletions(const []);
      await pumpEventQueue();

      await sync.dispose();
      scheduler.gate = null;
      gate.complete();
      await pumpEventQueue();

      expect(scheduler.plans, hasLength(1));
    });
  });
}
