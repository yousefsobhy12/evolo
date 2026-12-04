import 'dart:async';

import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/repositories/habit_repository.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_prompt.dart';
import 'package:evolo/features/reminders/domain/repositories/reminder_prompt_repository.dart';
import 'package:evolo/features/reminders/domain/services/reminder_scheduler.dart';
import 'package:evolo/features/reminders/domain/usecases/get_reminder_prompt.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Decides what the reminder card on Today says. A failure anywhere hides the
/// card: it is an extra, and Today already reports its own errors.
class ReminderPromptCubit extends Cubit<ReminderPrompt> {
  new(
    HabitRepository habits,
    this._scheduler,
    this._repository, [
    this._getPrompt = const GetReminderPrompt(),
  ]) : super(ReminderPrompt.none) {
    _subscription = habits.watchHabits().listen((result) {
      _habits = result.getOrElse((_) => const []);
      unawaited(refresh());
    });
  }

  final ReminderScheduler _scheduler;
  final ReminderPromptRepository _repository;
  final GetReminderPrompt _getPrompt;

  late final StreamSubscription<Object?> _subscription;
  List<Habit> _habits = const [];

  /// Only the newest refresh may emit: an older one may finish later.
  int _latest = 0;

  /// Reads the permissions again. Never asks the user anything.
  Future<void> refresh() async {
    final run = ++_latest;
    final status = await _scheduler.checkStatus();
    final dismissed = await _repository.isSetUpDismissed();
    if (isClosed || run != _latest) return;
    emit(
      _getPrompt(
        habits: _habits,
        status: status.fold((_) => null, (value) => value),
        // Unreadable counts as dismissed: better no card than one that the
        // user has already closed.
        setUpDismissed: dismissed.getOrElse((_) => true),
      ),
    );
  }

  /// Opens the system page that fixes the current warning. The invitation to
  /// set a reminder is navigation, which belongs to the widget.
  Future<void> openSettings() async {
    switch (state) {
      case ReminderPrompt.notificationsOff:
        await _scheduler.openNotificationSettings();
      case ReminderPrompt.inexact:
        await _scheduler.openExactAlarmSettings();
      case ReminderPrompt.none || ReminderPrompt.setUp:
        break;
    }
  }

  /// If saving fails the card stays, so the user can try again.
  Future<void> dismissSetUp() async {
    final result = await _repository.dismissSetUp();
    if (result.isRight()) await refresh();
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return await super.close();
  }
}
