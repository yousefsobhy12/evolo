import 'package:evolo/features/reminders/domain/services/reminder_scheduler.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Whether reminders can show at all, as far as the form knows.
enum ReminderPermission {
  /// Not read yet: nothing is claimed either way.
  unknown,

  /// A read or ask was tried and failed. The permission is still unknown,
  /// but the failure itself is shown, so the user knows the reminder may
  /// not fire — unlike [unknown], which only means "not checked yet".
  checkFailed,
  allowed,
  denied,
}

/// The notification permission behind the form's reminder switch. It is kept
/// apart from the habit's own data: the reminder time is saved whatever the
/// answer is, so it starts working as soon as the user allows notifications.
class ReminderPermissionCubit extends Cubit<ReminderPermission> {
  new(this._scheduler) : super(ReminderPermission.unknown);

  final ReminderScheduler _scheduler;

  /// The system dialog is open: a second request would only get in its way,
  /// and a check made now would read the answer before it is given.
  bool _requesting = false;

  /// Reads the permission. Never asks the user anything.
  Future<void> check() async {
    if (_requesting) return;
    final result = await _scheduler.checkStatus();
    result.fold<void>(
      (_) => _set(ReminderPermission.checkFailed),
      (status) => _set(_from(allowed: status.notificationsAllowed)),
    );
  }

  /// Asks the user, unless notifications are already allowed.
  Future<void> request() async {
    if (_requesting) return;
    _requesting = true;
    try {
      final status = await _scheduler.checkStatus();
      final alreadyAllowed = status.fold(
        (_) => false,
        (value) => value.notificationsAllowed,
      );
      if (alreadyAllowed) {
        _set(ReminderPermission.allowed);
        return;
      }
      final answer = await _scheduler.requestNotificationPermission();
      answer.fold<void>(
        (_) => _set(ReminderPermission.checkFailed),
        (allowed) => _set(_from(allowed: allowed)),
      );
    } finally {
      _requesting = false;
    }
  }

  /// For after a refusal. Coming back to the app is what reads the result.
  Future<void> openSettings() async {
    await _scheduler.openNotificationSettings();
  }

  static ReminderPermission _from({required bool allowed}) =>
      allowed ? ReminderPermission.allowed : ReminderPermission.denied;

  void _set(ReminderPermission next) {
    if (!isClosed) emit(next);
  }
}
