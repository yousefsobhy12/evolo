import 'package:equatable/equatable.dart';
import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/features/reminders/domain/entities/schedule_report.dart';

/// How the last attempt to keep the system's reminders in step with the
/// habits went. The UI reads it to warn the user (late reminders, a failure);
/// nothing else depends on it.
final class ReminderSyncStatus extends Equatable {
  const new({this.report, this.failure});

  /// Nothing has been synced yet.
  static const ReminderSyncStatus idle = ReminderSyncStatus();

  /// Set after a sync that worked.
  final ScheduleReport? report;

  /// Set when the last sync, or the data it needs, failed. The reminders that
  /// were already scheduled stay as they were.
  final Failure? failure;

  @override
  List<Object?> get props => [report, failure];
}
