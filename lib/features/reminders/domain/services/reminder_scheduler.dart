import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_plan.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_texts.dart';
import 'package:evolo/features/reminders/domain/entities/schedule_report.dart';
import 'package:fpdart/fpdart.dart';

/// Hands reminders to the operating system. Not a repository: nothing is
/// stored or read back by the app.
abstract interface class ReminderScheduler {
  /// Asks the user to allow notifications. `Right(false)` means refused.
  Future<Either<Failure, bool>> requestNotificationPermission();

  /// Cancels everything still pending, then schedules [plan]. Notifications
  /// already on screen stay there. An empty plan just cancels.
  ///
  /// Calls must not overlap: wait for one before starting the next.
  Future<Either<Failure, ScheduleReport>> replaceAll(
    ReminderPlan plan,
    ReminderTexts texts,
  );
}
