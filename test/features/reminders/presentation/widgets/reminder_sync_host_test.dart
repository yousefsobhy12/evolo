import 'dart:async';

import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:evolo/features/habits/domain/entities/completion.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/repositories/completion_repository.dart';
import 'package:evolo/features/habits/domain/repositories/habit_repository.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_texts.dart';
import 'package:evolo/features/reminders/domain/services/reminder_sync.dart';
import 'package:evolo/features/reminders/presentation/widgets/reminder_sync_host.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fake_preferences_repository.dart';
import '../../../../helpers/fake_reminder_scheduler.dart';

class _MockHabits extends Mock implements HabitRepository;

class _MockCompletions extends Mock implements CompletionRepository;

void main() {
  const arabic = ReminderTexts(
    channelName: 'ar',
    channelDescription: 'ar',
    reminderBody: 'ar',
    refreshTitle: 'ar',
    refreshBody: 'ar',
  );
  const english = ReminderTexts(
    channelName: 'en',
    channelDescription: 'en',
    reminderBody: 'en',
    refreshTitle: 'en',
    refreshBody: 'en',
  );

  late _MockHabits habits;
  late _MockCompletions completions;
  late StreamController<Either<Failure, List<Habit>>> habitStream;
  late StreamController<Either<Failure, List<Completion>>> completionStream;
  late FakeReminderScheduler scheduler;
  late ReminderSync sync;
  late PreferencesCubit locale;

  setUp(() {
    habits = _MockHabits();
    completions = _MockCompletions();
    habitStream = StreamController.broadcast();
    completionStream = StreamController.broadcast();
    scheduler = FakeReminderScheduler();
    locale = PreferencesCubit(
      FakePreferencesRepository(),
      deviceLocale: const Locale('ar'),
    );

    when(habits.watchHabits).thenAnswer((_) => habitStream.stream);
    when(completions.watchAll).thenAnswer((_) => completionStream.stream);

    sync = ReminderSync(
      habits: habits,
      completions: completions,
      scheduler: scheduler,
      textsFor: (code) => code == 'en' ? english : arabic,
      languageCode: 'ar',
      debounce: Duration.zero,
    );
  });

  tearDown(() async {
    await sync.dispose();
    await habitStream.close();
    await completionStream.close();
    await locale.close();
  });

  Future<void> pumpHost(WidgetTester tester) => tester.pumpWidget(
    BlocProvider.value(
      value: locale,
      child: ReminderSyncHost(
        sync: sync,
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(),
        ),
      ),
    ),
  );

  /// Lets the debounce timer and the sync that follows finish.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
  }

  /// The states Android goes through, in an order the framework accepts
  /// (it asserts on a jump from paused straight to resumed).
  void sendToBackground(WidgetTester tester) {
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
  }

  void bringToForeground(WidgetTester tester) {
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  }

  /// A host that has started and finished its first sync.
  Future<void> startAndSyncOnce(WidgetTester tester) async {
    await pumpHost(tester);
    habitStream.add(const Right([]));
    completionStream.add(const Right([]));
    await settle(tester);
    expect(scheduler.plans, hasLength(1));
  }

  testWidgets('starts the sync once, when it appears', (tester) async {
    await pumpHost(tester);
    // Rebuilding the host must not start it again.
    await pumpHost(tester);

    verify(habits.watchHabits).called(1);
    verify(completions.watchAll).called(1);
  });

  testWidgets('the first sync uses the language of the app', (tester) async {
    await startAndSyncOnce(tester);

    expect(scheduler.texts.single, arabic);
  });

  testWidgets('coming back from the background syncs again', (tester) async {
    await startAndSyncOnce(tester);

    sendToBackground(tester);
    bringToForeground(tester);
    await settle(tester);

    expect(scheduler.plans, hasLength(2));
  });

  testWidgets('changing the language syncs again, in the new one', (
    tester,
  ) async {
    await startAndSyncOnce(tester);

    unawaited(locale.setLanguage(AppLanguage.english));
    await settle(tester);

    expect(scheduler.plans, hasLength(2));
    expect(scheduler.texts.last, english);
  });

  testWidgets('going back to the same language does nothing extra', (
    tester,
  ) async {
    await startAndSyncOnce(tester);

    unawaited(locale.setLanguage(AppLanguage.arabic));
    await settle(tester);

    expect(scheduler.plans, hasLength(1));
  });

  testWidgets('stops listening to the app lifecycle when removed', (
    tester,
  ) async {
    await startAndSyncOnce(tester);
    await tester.pumpWidget(const SizedBox());

    sendToBackground(tester);
    bringToForeground(tester);
    await settle(tester);

    expect(scheduler.plans, hasLength(1));
  });
}
