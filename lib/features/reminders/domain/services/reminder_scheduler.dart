import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/features/reminders/domain/entities/notification_status.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_plan.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_texts.dart';
import 'package:evolo/features/reminders/domain/entities/schedule_report.dart';
import 'package:fpdart/fpdart.dart';

/// Hands reminders to the operating system. Not a repository: nothing is
/// stored or read back by the app.
abstract interface class ReminderScheduler {
  /// Asks the user to allow notifications. `Right(false)` means refused.
  Future<Either<Failure, bool>> requestNotificationPermission();

  /// What is allowed right now. Never asks the user anything.
  Future<Either<Failure, NotificationStatus>> checkStatus();

  /// Opens the system page where the user can turn notifications back on.
  /// Used after a refusal, when asking again would do nothing.
  Future<Either<Failure, Unit>> openNotificationSettings();

  /// Opens the system page for the "alarms & reminders" permission, which
  /// decides whether reminders arrive on time.
  Future<Either<Failure, Unit>> openExactAlarmSettings();

  /// Makes the system's pending notifications match [plan] exactly: the ones
  /// not in the plan are cancelled, the missing or different ones are
  /// scheduled, and the ones already right are left alone. Notifications
  /// already on screen stay there. An empty plan cancels everything.
  ///
  /// Calls must not overlap: wait for one before starting the next.
  Future<Either<Failure, ScheduleReport>> replaceAll(
    ReminderPlan plan,
    ReminderTexts texts,
  );
}
