import 'dart:async';

import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/repositories/habit_repository.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_prompt.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_sync_status.dart';
import 'package:evolo/features/reminders/domain/repositories/reminder_prompt_repository.dart';
import 'package:evolo/features/reminders/domain/services/reminder_scheduler.dart';
import 'package:evolo/features/reminders/domain/services/reminder_sync.dart';
import 'package:evolo/features/reminders/domain/usecases/get_reminder_prompt.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Decides what the reminder card on Today says. A failure reading the
/// prompt's own inputs hides the card: it is an extra, and Today already
/// reports its own errors.
///
/// The one exception is a failed reminder sync: nothing else in the app
/// reports it, and the reminders may not fire. So the sync failure is
/// shown as a warning instead of the permission or set-up card, and only
/// while a habit actually reminds — otherwise there is nothing that could
/// fail to fire. When the sync recovers, the prompt is recomputed and the
/// card it would have shown returns.
class ReminderPromptCubit extends Cubit<ReminderPrompt> {
  new(
    HabitRepository habits,
    this._scheduler,
    this._repository,
    this._sync, [
    this._getPrompt = const GetReminderPrompt(),
  ]) : super(ReminderPrompt.none) {
    _syncFailed = _sync.status.failure != null;
    _syncSubscription = _sync.statuses.listen(_onSyncStatus);
    _subscription = habits.watchHabits().listen((result) {
      _habits = result.getOrElse((_) => const []);
      unawaited(refresh());
    });
  }

  final ReminderScheduler _scheduler;
  final ReminderPromptRepository _repository;
  final ReminderSync _sync;
  final GetReminderPrompt _getPrompt;

  late final StreamSubscription<Object?> _subscription;
  late final StreamSubscription<ReminderSyncStatus> _syncSubscription;
  List<Habit> _habits = const [];
  bool _syncFailed = false;

  /// Only the newest refresh may emit: an older one may finish later.
  int _latest = 0;

  /// Reads the permissions again. Never asks the user anything.
  Future<void> refresh() async {
    final run = ++_latest;
    final status = await _scheduler.checkStatus();
    final dismissed = await _repository.isSetUpDismissed();
    if (isClosed || run != _latest) return;
    emit(
      _effectivePrompt(
        _getPrompt(
          habits: _habits,
          status: status.fold((_) => null, (value) => value),
          // Unreadable counts as dismissed: better no card than one that the
          // user has already closed.
          setUpDismissed: dismissed.getOrElse((_) => true),
        ),
      ),
    );
  }

  /// A failed sync hides behind the prompt it replaces; a recovered one
  /// recomputes it. The status stream is a broadcast, so the state at
  /// construction (read above) covers a failure that happened before this
  /// cubit existed.
  void _onSyncStatus(ReminderSyncStatus status) {
    final failed = status.failure != null;
    if (failed == _syncFailed) return;
    _syncFailed = failed;
    if (failed) {
      emit(_effectivePrompt(state));
    } else {
      unawaited(refresh());
    }
  }

  /// The sync warning wins over the prompt it replaces, but only while a
  /// habit actually reminds.
  ReminderPrompt _effectivePrompt(ReminderPrompt prompt) {
    if (_syncFailed && _habits.any((habit) => habit.reminderTime != null)) {
      return ReminderPrompt.syncFailed;
    }
    return prompt;
  }

  /// Runs the sync again from the latest data. The warning stays until the
  /// sync reports a result: a success clears it, a failure keeps it.
  void retrySync() => _sync.retry();

  /// Opens the system page that fixes the current warning. The invitation to
  /// set a reminder is navigation, which belongs to the widget.
  Future<void> openSettings() async {
    switch (state) {
      case ReminderPrompt.notificationsOff:
        await _scheduler.openNotificationSettings();
      case ReminderPrompt.inexact:
        await _scheduler.openExactAlarmSettings();
      case ReminderPrompt.none ||
          ReminderPrompt.setUp ||
          ReminderPrompt.syncFailed:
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
    await _syncSubscription.cancel();
    await _subscription.cancel();
    return await super.close();
  }
}
